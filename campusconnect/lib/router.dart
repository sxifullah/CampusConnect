import 'package:campusconnect/features/notifications/notification_screen.dart';
import 'package:campusconnect/features/notifications/day_notifications_screen.dart';

import 'package:go_router/go_router.dart';

import 'features/home/home_screen.dart';
import 'features/chat/chat_screen.dart';
import 'features/auth/auth_gate.dart';
import 'features/profile/profile_screen.dart';

GoRouter buildRouter() => GoRouter(
  routes: [
    GoRoute(
      path: '/',
      builder: (_, __) => const AuthGate(),
    ),

    GoRoute(
      path: '/home',
      builder: (_, __) => const HomeScreen(),
    ),

    GoRoute(
      path: '/chat',
      builder: (_, __) => const ChatScreen(),
    ),

    // 🔔 all notifications (list screen)
    GoRoute(
      path: '/notifications',
      builder: (_, __) => const NotificationsScreen(),
    ),

    // 📅 notifications for a specific day (from calendar)
    GoRoute(
      path: '/notifications/day',
      builder: (context, state) {
        final date = state.extra as DateTime;
        return DayNotificationsScreen(date: date);
      },
    ),

    GoRoute(
      path: '/profile',
      builder: (_, __) => const ProfileScreen(),
    ),
  ],
);
