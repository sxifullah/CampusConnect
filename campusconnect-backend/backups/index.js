require("dotenv").config();

const express = require("express");
const cors = require("cors");
const path = require("path");
const dialogflow = require("@google-cloud/dialogflow").v2beta1;
const admin = require("firebase-admin");

const app = express();
app.use(cors({ origin: true }));
app.use(express.json({ limit: "1mb" }));

// -------------------- CONFIG --------------------
const PROJECT_ID = "campusconnect-f35a4";
const KB_ID = "MTE2NTcxMTg3NTk4MjY0ODkzNDU";
const PORT = Number(process.env.PORT || 8080);

// If you want to print your LAN IP in logs
const os = require("os");
function getLanIPv4() {
  const nets = os.networkInterfaces();
  for (const name of Object.keys(nets)) {
    for (const net of nets[name] || []) {
      if (net.family === "IPv4" && !net.internal) return net.address;
    }
  }
  return "127.0.0.1";
}

// ---- Dialogflow client (service account) ----
const keyPath = path.join(__dirname, "campusconnect-f35a4-60803d759f8b.json");
const dialogflowClient = new dialogflow.SessionsClient({
  keyFilename: keyPath,
});

// ---- Firebase Admin (same service account) ----
const serviceAccount = require(keyPath);

if (!admin.apps.length) {
  admin.initializeApp({
    credential: admin.credential.cert(serviceAccount),
  });
}
const db = admin.firestore();

// ---- Gemini config (REST v1beta) ----
// Node 22 has global fetch available
const GEMINI_API_KEY = process.env.GEMINI_API_KEY || "";
const GEMINI_MODEL = "models/gemini-flash-lite-latest";

console.log("Gemini key ok:", !!GEMINI_API_KEY);
console.log("Gemini model:", GEMINI_MODEL);

// -------------------- GEMINI REWRITE --------------------
async function rewriteWithGemini(question, rawAnswer) {
  if (!GEMINI_API_KEY) return rawAnswer;
  if (!rawAnswer || rawAnswer.trim().length < 20) return rawAnswer;

  const prompt = `
You are CampusConnect university assistant.

Rewrite the following answer in 1–3 clear, student-friendly sentences.
Rules:
- Do NOT add new info.
- Do NOT change numbers, dates, venues, names, or course codes.
- If the answer says data is missing, keep that meaning.
- Keep it natural and concise.

User question:
${question}

Answer to rewrite (facts are correct):
${rawAnswer}
`.trim();

  try {
    const url = `https://generativelanguage.googleapis.com/v1beta/${GEMINI_MODEL}:generateContent?key=${GEMINI_API_KEY}`;

    const resp = await fetch(url, {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({
        contents: [{ role: "user", parts: [{ text: prompt }] }],
        generationConfig: { temperature: 0.2, maxOutputTokens: 256 },
      }),
    });

    if (!resp.ok) {
      const errText = await resp.text();
      console.error("Gemini HTTP error:", resp.status, resp.statusText, errText);
      return rawAnswer;
    }

    const data = await resp.json();
    const text =
      data?.candidates?.[0]?.content?.parts?.[0]?.text?.trim() || "";

    return text || rawAnswer;
  } catch (err) {
    console.error("Gemini rewrite error:", err);
    return rawAnswer;
  }
}

// -------------------- HELPERS --------------------
function extractCourseCode(result, originalText) {
  const params = result?.parameters || {};
  let code = params.course_code || params.courseCode || null;

  if (!code && originalText) {
    const match = originalText.toUpperCase().match(/([A-Z]{3}\d{4})/);
    if (match) code = match[1];
  }

  return code ? code.toString().toUpperCase() : null;
}

// -------------------- HEALTH --------------------
app.get("/", (req, res) => {
  res.json({ ok: true, service: "campusconnect-backend" });
});

// -------------------- MAIN ENDPOINT --------------------
app.post("/ask-bot", async (req, res) => {
  try {
    const text = (req.body.text || "").trim();
    const userId = (req.body.userId || "anonymous").toString();

    console.log("➡️ /ask-bot", { text, userId });

    if (!text) return res.status(400).json({ answer: "Empty question." });

    // 1) Dialogflow detectIntent
    const sessionPath = dialogflowClient.projectAgentSessionPath(
      PROJECT_ID,
      userId
    );

    const dfRequest = {
      session: sessionPath,
      queryInput: {
        text: { text, languageCode: "en" },
      },
      queryParams: {
        knowledgeBaseNames: [`projects/${PROJECT_ID}/knowledgeBases/${KB_ID}`],
      },
    };

    const [dfResponse] = await dialogflowClient.detectIntent(dfRequest);
    const result = dfResponse.queryResult || {};
    const intentName = result.intent?.displayName || "";

    const kbAnswers = result.knowledgeAnswers?.answers || [];
    const topKb = kbAnswers[0];

    console.log("✅ Intent:", intentName);
    if (kbAnswers.length) {
      console.log(
        "📚 KB top:",
        JSON.stringify(
          { score: topKb?.score, source: topKb?.source, answer: topKb?.answer },
          null,
          2
        )
      );
    }

    // 2) Route based on your current intents list
    let answer = "";

    switch (intentName) {
      case "GetCreditsIntent":
        answer = await handleGetCredits(userId);
        break;

      case "ListMyCoursesIntent":
        answer = await handleListMyCourses(userId);
        break;

      case "GetMyNameIntent":
        answer = await handleGetMyName(userId);
        break;

      case "GetCGPAIntent":
        answer = await handleGetCGPA(userId);
        break;

      case "CurrentSemesterIntent":
        answer = await handleCurrentSemester(userId);
        break;

      case "GetGraduationYearIntent":
        answer = await handleGraduationYear(userId);
        break;

      case "GetAdvisorIntent":
        answer = await handleAdvisor(userId);
        break;

      case "GetCourseVenueIntent":
        answer = await handleCourseQuery(userId, result, text, "venue");
        break;

      case "GetCourseScheduleIntent":
        answer = await handleCourseQuery(userId, result, text, "schedule");
        break;

      case "CourseCodeFallbackIntent":
        // If DF only detects a course code but not which attribute, infer from wording
        answer = await handleCourseQuery(userId, result, text, "auto");
        break;

      default:
        // 3) Fallback to KB or fulfillment
        answer =
          (topKb && topKb.answer) ||
          result.fulfillmentText ||
          "I couldn't find an answer for that question in my knowledge base.";
        break;
    }

    // 4) Optional: Gemini polish
    const finalAnswer = await rewriteWithGemini(text, answer);

    return res.json({
      answer: finalAnswer,
      intent: intentName || null,
      source: topKb?.source || null,
      score: topKb?.score || null,
    });
  } catch (err) {
    console.error("❌ /ask-bot error", err);
    return res.status(500).json({ answer: "Server error talking to bot." });
  }
});

// -------------------- PERSONAL DATA HANDLERS --------------------
async function getUserDoc(userId) {
  if (!userId || userId === "anonymous") return null;
  const snap = await db.collection("users").doc(userId).get();
  if (!snap.exists) return null;
  return snap.data() || {};
}

async function handleGetMyName(userId) {
  const data = await getUserDoc(userId);

  if (!data) {
    return "I couldn’t identify your account. Please log in again so I can check your profile.";
  }

  // Try multiple field names (so your Firestore can evolve without breaking)
  const name =
    data.displayName ??
    data.fullName ??
    data.name ??
    data.studentName ??
    null;

  if (!name || String(name).trim().length === 0) {
    return "I don’t have your name recorded in the system yet.";
  }

  return `Your name in the system is ${String(name).trim()}.`;
}


async function handleGetCredits(userId) {
  const data = await getUserDoc(userId);
  if (!data)
    return "I couldn’t identify your account. Please log in again so I can check your credits.";

  const credits = data.currentCredits ?? data.credits ?? null;
  if (credits == null) return "I couldn't find your current registered credits.";

  return `You are currently registered for ${credits} credits this semester.`;
}

async function handleListMyCourses(userId) {
  const data = await getUserDoc(userId);
  if (!data) return "I couldn’t identify your account. Please log in again.";

  const enrolled = Array.isArray(data.enrolledCourses) ? data.enrolledCourses : [];
  if (!enrolled.length) return "You don't have any registered courses in my records.";

  const lines = [];

  for (const rawEntry of enrolled) {
    const entry = rawEntry || {};
    const code = (entry.courseCode || "").toString().toUpperCase();
    if (!code) continue;

    const groupId = entry.groupId ? entry.groupId.toString() : null;

    const courseRef = db.collection("courses").doc(code);
    const courseSnap = await courseRef.get();
    if (!courseSnap.exists) continue;

    const course = courseSnap.data() || {};
    const courseName = course.courseName || "Unknown course name";
    const courseCredits = course.credits != null ? course.credits : "unknown credits";

    let groupInfo = "";
    if (groupId) {
      const groupSnap = await courseRef.collection("groups").doc(groupId).get();
      if (groupSnap.exists) {
        const g = groupSnap.data() || {};
        const lecturer = g.lecturer || "unknown lecturer";
        const venue = g.venue || "unknown venue";
        const schedule = g.schedule || "time not recorded";
        groupInfo = `, group ${groupId} with ${lecturer} at ${venue} (${schedule})`;
      }
    }

    lines.push(`${code} — ${courseName} (${courseCredits}${groupInfo ? " " + groupInfo : ""})`);
  }

  if (!lines.length) return "I couldn't find details for your registered courses.";
  return "You’re currently registered for:\n" + lines.map((l) => "• " + l).join("\n");
}

async function handleGetCGPA(userId) {
  const data = await getUserDoc(userId);
  if (!data) return "I couldn’t identify your account. Please log in again so I can check your CGPA.";

  const cgpa = data.cgpa ?? data.CGPA ?? null;
  if (cgpa == null) return "I don't have your CGPA recorded in the system.";
  return `Your current CGPA in the system is ${cgpa}.`;
}

async function handleCurrentSemester(userId) {
  const data = await getUserDoc(userId);
  if (!data) return "I couldn’t identify your account. Please log in again so I can check your semester.";

  const sem = data.currentSemester ?? data.semester ?? null;
  if (sem == null) return "I don't have your current semester recorded in the system.";
  return `You are currently in semester ${sem}.`;
}

async function handleGraduationYear(userId) {
  const data = await getUserDoc(userId);
  if (!data) return "I couldn’t identify your account. Please log in again so I can check your graduation record.";

  const year = data.expectedGraduationYear ?? data.graduationYear ?? null;
  if (!year) return "I don't have your expected graduation year recorded in the system.";
  return `Your expected graduation year in the system is ${year}.`;
}

async function handleAdvisor(userId) {
  const data = await getUserDoc(userId);
  if (!data) return "I couldn’t identify your account. Please log in again so I can check your advisor.";

  const advisor = data.advisorName ?? data.advisor ?? null;
  if (!advisor) return "I don't have your academic advisor recorded in the system.";
  return `Your recorded academic advisor is ${advisor}.`;
}

// -------------------- COURSE QUERY (VENUE/SCHEDULE/AUTO) --------------------
async function handleCourseQuery(userId, result, originalText, mode = "auto") {
  const courseCode = extractCourseCode(result, originalText);

  if (!courseCode) {
    return "Which course are you asking about? Please include the course code, for example CSC4505.";
  }

  // Determine what the user wants
  const lower = (originalText || "").toLowerCase();

  const wantsVenue =
    mode === "venue" ||
    (mode === "auto" && (lower.includes("where") || lower.includes("venue") || lower.includes("room")));

  const wantsSchedule =
    mode === "schedule" ||
    (mode === "auto" && (lower.includes("when") || lower.includes("time") || lower.includes("schedule")));

  const wantsLecturer =
    mode === "auto" &&
    lower.includes("who") &&
    (lower.includes("teach") || lower.includes("lecturer"));

  const courseRef = db.collection("courses").doc(courseCode);
  const courseSnap = await courseRef.get();
  if (!courseSnap.exists) return `I couldn't find course ${courseCode} in my records.`;

  const course = courseSnap.data() || {};

  // Try to use user's group info (personalized)
  let groupData = null;
  const userData = await getUserDoc(userId);

  if (userData) {
    const enrolled = Array.isArray(userData.enrolledCourses) ? userData.enrolledCourses : [];
    const enrollment = enrolled.find(
      (e) => e && e.courseCode && e.courseCode.toString().toUpperCase() === courseCode
    );

    if (enrollment && enrollment.groupId) {
      const groupId = enrollment.groupId.toString();
      const groupSnap = await courseRef.collection("groups").doc(groupId).get();
      if (groupSnap.exists) groupData = groupSnap.data() || {};
    }
  }

  const venue = groupData?.venue ?? course.venue ?? null;
  const schedule = groupData?.schedule ?? course.schedule ?? null;
  const lecturer = groupData?.lecturer ?? course.lecturer ?? null;

  if (wantsVenue) {
    if (!venue && !schedule) return `I don't have venue details recorded for ${courseCode}.`;
    if (!venue && schedule) return `I don't have the venue for ${courseCode}, but the schedule is: ${schedule}.`;
    return `Your ${courseCode} class is at ${venue}.`;
  }

  if (wantsSchedule) {
    if (!schedule) return `I don't have the schedule recorded for ${courseCode}.`;
    return `The schedule for ${courseCode} is: ${schedule}.`;
  }

  if (wantsLecturer) {
    if (!lecturer) return `I don't have the lecturer recorded for ${courseCode}.`;
    return `${courseCode} is taught by ${lecturer}.`;
  }

  // Default summary
  const bits = [];
  if (lecturer) bits.push(`lecturer: ${lecturer}`);
  if (venue) bits.push(`venue: ${venue}`);
  if (schedule) bits.push(`schedule: ${schedule}`);

  if (!bits.length) return `I found ${courseCode}, but I don't have detailed info recorded yet.`;
  return `Here is what I have for ${courseCode}: ${bits.join(", ")}.`;
}

// -------------------- LISTEN --------------------
app.listen(PORT, "0.0.0.0", () => {
  const lan = getLanIPv4();
  console.log(`✅ CampusConnect backend running:`);
  console.log(`   - Local: http://localhost:${PORT}`);
  console.log(`   - LAN  : http://${lan}:${PORT}  (use this on your phone)`);
});
