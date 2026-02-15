import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:table_calendar/table_calendar.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String? _firestoreName;

  // 📅 calendar state
  DateTime _focusedDay = DateTime.now();
  DateTime _selectedDay = DateTime.now();
  final Map<DateTime, List<NotificationEvent>> _events = {};

  @override
  void initState() {
    super.initState();
    _loadUserProfile();
    _loadCalendarEvents();
  }

  // ---------- PROFILE ----------

  Future<void> _loadUserProfile() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();

      final data = doc.data();
      final name = data?['displayName'] as String?;

      if (name != null && name.trim().isNotEmpty) {
        setState(() {
          _firestoreName = name.trim();
        });
      }
    } catch (_) {
      // silent fail – fall back to auth/displayName
    }
  }

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning,';
    if (hour < 18) return 'Good afternoon,';
    return 'Good evening,';
  }

  // ---------- CALENDAR / NOTIFICATIONS ----------

  // Normalize to date-only so keys match
  DateTime _dayKey(DateTime d) => DateTime(d.year, d.month, d.day);

  Future<void> _loadCalendarEvents() async {
    final snap = await FirebaseFirestore.instance
        .collection('notifications')
        .orderBy('date')
        .get();

    final map = <DateTime, List<NotificationEvent>>{};

    for (final doc in snap.docs) {
      final data = doc.data();
      final ts = data['date'] as Timestamp?;
      if (ts == null) continue;

      final date = ts.toDate();

      final event = NotificationEvent(
        id: doc.id,
        title: data['title'] as String? ?? 'Notification',
        body: data['body'] as String? ?? '',
        date: date,
      );

      final key = _dayKey(date);
      map.putIfAbsent(key, () => []).add(event);
    }

    setState(() {
      _events
        ..clear()
        ..addAll(map);
    });
  }

  List<NotificationEvent> _getEventsForDay(DateTime day) {
    return _events[_dayKey(day)] ?? [];
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final user = FirebaseAuth.instance.currentUser;

    final email = user?.email ?? 'student@upm.edu.my';
    final matric = email.split('@').first;

    final name = _firestoreName ??
        (user?.displayName != null && user!.displayName!.trim().isNotEmpty
            ? user.displayName!.trim()
            : 'UPM student');

    final greeting = _greeting();

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        titleSpacing: 16,
        title: Text(
          'CampusConnect',
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
            color: const Color(0xFF128060),
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout_rounded),
            tooltip: 'Logout',
            onPressed: () async {
              await FirebaseAuth.instance.signOut();
              if (context.mounted) context.go('/');
            },
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _HeaderCard(
                greeting: greeting,
                name: name,
                email: email,
                matric: matric,
              ),

              const SizedBox(height: 20),

              // 🤖 Bot image + hint pill underneath
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    InkWell(
                      borderRadius: BorderRadius.circular(24),
                      splashColor:
                      const Color(0xFF10B981).withOpacity(0.15),
                      highlightColor: Colors.transparent,
                      hoverColor: Colors.transparent,
                      onTap: () => context.push('/chat'),
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(24),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.06),
                              blurRadius: 16,
                              spreadRadius: 2,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(24),
                          child: Image.asset(
                            'assets/campus_bot_animation.gif',
                            height: 300,
                            fit: BoxFit.contain,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    InkWell(
                      borderRadius: BorderRadius.circular(999),
                      onTap: () => context.push('/chat'),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF10B981).withOpacity(0.10),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: const Color(0xFF10B981),
                            width: 1.2,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.chat_bubble_outline_rounded,
                              size: 16,
                              color: Color(0xFF10B981),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'Tap the bot to chat',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: const Color(0xFF047857),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // 📅 Embedded calendar – tap a date to open notifications for that day
              Card(
                elevation: 3,
                shadowColor: Colors.black12,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Calendar',
                        style: theme.textTheme.bodyLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF111827),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Tap a date to see campus notifications for that day.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: const Color(0xFF6B7280),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TableCalendar<NotificationEvent>(
                        firstDay: DateTime.utc(2024, 1, 1),
                        lastDay: DateTime.utc(2030, 12, 31),
                        focusedDay: _focusedDay,
                        selectedDayPredicate: (day) =>
                            isSameDay(day, _selectedDay),
                        calendarFormat: CalendarFormat.month,
                        startingDayOfWeek: StartingDayOfWeek.monday,
                        eventLoader: _getEventsForDay,
                        headerStyle: const HeaderStyle(
                          formatButtonVisible: false,
                          titleCentered: true,
                        ),
                        calendarStyle: const CalendarStyle(
                          outsideDaysVisible: false,
                          markersMaxCount: 3,
                          markerDecoration: BoxDecoration(
                            color: Color(0xFF10B981), // green dot
                            shape: BoxShape.circle,
                          ),
                        ),
                        onDaySelected: (selectedDay, focusedDay) {
                          final normalized = _dayKey(selectedDay);

                          setState(() {
                            _selectedDay = normalized;
                            _focusedDay = normalized;
                          });

                          // go to "notifications for this date" page
                          context.push(
                            '/notifications',
                            extra: normalized,
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 16),

              Text(
                'Powered by UPM knowledge base, documents and demo database.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: const Color(0xFF6B7280),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeaderCard extends StatelessWidget {
  final String greeting;
  final String name;
  final String email;
  final String matric;

  const _HeaderCard({
    required this.greeting,
    required this.name,
    required this.email,
    required this.matric,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      elevation: 6,
      shadowColor: Colors.black12,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(26),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    greeting,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: const Color(0xFF6B7280),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    name,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF065F46), // darker green
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '$matric@student.upm.edu.my',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: const Color(0xFF9CA3AF),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'How can I help you today?',
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: const Color(0xFF111827),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 16),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [
                    Color(0xFF10B981), // green
                    Color(0xFFFFD43B), // yellow
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: const Icon(
                Icons.school_rounded,
                color: Colors.white,
                size: 28,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Simple model for calendar notifications
class NotificationEvent {
  final String id;
  final String title;
  final String body;
  final DateTime date;

  NotificationEvent({
    required this.id,
    required this.title,
    required this.body,
    required this.date,
  });
}
