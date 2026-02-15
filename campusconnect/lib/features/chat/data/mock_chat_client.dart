import 'dart:async';
import '../models/message.dart';

/// Replace this later with your real backend or Dialogflow proxy.
/// Keep the same function signature so the UI doesn't change.
class MockChatClient {
  Future<Message> send(String text) async {
    await Future.delayed(const Duration(milliseconds: 500));
    final reply = _route(text);
    return Message(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      from: Sender.bot,
      text: reply,
      ts: DateTime.now(),
    );
  }

  String _route(String text) {
    final t = text.toLowerCase();
    if (t.contains('add') || t.contains('drop')) {
      return 'Add/Drop is in Week 1–2. Check the portal → Academics > Registration.';
    }
    if (t.contains('exam') || t.contains('timetable')) {
      return 'Exam timetables publish 3 weeks before finals. See Exams > Timetables.';
    }
    if (t.contains('fees') || t.contains('payment')) {
      return 'Fees are payable via the Student Portal > Finance. Late fee after due date.';
    }
    return 'I’m a demo bot. Try asking about add/drop, exams, or fees.';
  }
}
