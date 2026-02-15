const { onCall } = require("firebase-functions/v2/https");
const logger = require("firebase-functions/logger");
const { SessionsClient } = require("@google-cloud/dialogflow");

// 👇 change this to your real project id
const PROJECT_ID = "campusconnect-f35a4";
// 👇 change this to your real Knowledge Base ID
const KB_ID = "MTE2NTcxMTg3NTk4MjY0ODkzNDU";

// Uses the JSON key you put in functions/service-account.json
const dialogflowClient = new SessionsClient({
  keyFilename: "service-account.json",
});

exports.askBot = onCall(async (request) => {
  try {
    const text = (request.data?.text || "").trim();
    const userId = request.auth?.uid || "anonymous";

    if (!text) {
      return { answer: "Please type a question first." };
    }

    const sessionPath = dialogflowClient.projectAgentSessionPath(
      PROJECT_ID,
      userId,
    );

    const dfRequest = {
      session: sessionPath,
      queryInput: {
        text: {
          text,
          languageCode: "en",
        },
      },
      queryParams: {
        knowledgeBaseNames: [
          `projects/${PROJECT_ID}/knowledgeBases/${KB_ID}`,
        ],
      },
    };

    const [dfResponse] = await dialogflowClient.detectIntent(dfRequest);
    const result = dfResponse.queryResult || {};

    const kbAnswers = result.knowledgeAnswers?.answers || [];
    const topKb = kbAnswers[0];

    const answer =
      (topKb && topKb.answer) ||
      result.fulfillmentText ||
      "Sorry, I couldn't find an answer for that.";

    logger.info("Dialogflow response", {
      question: text,
      answer,
      source: topKb?.source,
      score: topKb?.score,
    });

    return {
      answer,
      source: topKb?.source || null,
      score: topKb?.score || null,
    };
  } catch (err) {
    logger.error("Error in askBot", err);
    return { answer: "Something went wrong talking to the bot." };
  }
});
