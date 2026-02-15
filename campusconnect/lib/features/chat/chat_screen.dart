import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'models/message.dart';
import 'widgets/chat_bubble.dart';
import 'widgets/message_input.dart';
import 'data/dialogflow_client.dart';

final messagesProvider =
StateNotifierProvider<ChatController, List<Message>>(
      (ref) => ChatController()..loadHistory(),
);

class ChatScreen extends ConsumerWidget {
  const ChatScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final messages = ref.watch(messagesProvider);
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        titleSpacing: 16,
        title: Row(
          children: [
            // Bot avatar using your logo
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black12.withOpacity(0.08),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              padding: const EdgeInsets.all(4),
              child: Image.asset(
                'assets/campus_bot.png', // <- your logo asset
                fit: BoxFit.contain,
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'CampusConnect',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF128060),
                  ),
                ),
                Text(
                  'Ask anything about campus',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: const Color(0xFF6B7280),
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Clear chat',
            icon: const Icon(Icons.delete_outline_rounded),
            onPressed: () async {
              final confirm = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Clear chat history?'),
                  content: const Text(
                    'This will permanently delete your conversation for this account.',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.of(ctx).pop(false),
                      child: const Text('Cancel'),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.of(ctx).pop(true),
                      child: const Text('Clear'),
                    ),
                  ],
                ),
              );

              if (confirm == true) {
                await ref.read(messagesProvider.notifier).clearChat();

                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Chat history cleared.'),
                    duration: Duration(seconds: 1),
                  ),
                );
              }
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Divider(
            height: 1,
            color: Colors.black12.withOpacity(0.05),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              itemCount: messages.length,
              itemBuilder: (_, i) => ChatBubble(msg: messages[i]),
            ),
          ),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black12.withOpacity(0.04),
                  blurRadius: 10,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
            child: SafeArea(
              top: false,
              child: MessageInput(
                onSend: (text) =>
                    ref.read(messagesProvider.notifier).send(text),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class ChatController extends StateNotifier<List<Message>> {
  ChatController() : super([]);

  final _client = DialogflowClient();
  final _db = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;

  Future<void> loadHistory() async {
    final user = _auth.currentUser;
    if (user == null) return;

    final snap = await _db
        .collection('users')
        .doc(user.uid)
        .collection('messages')
        .orderBy('ts')
        .get();

    final msgs = snap.docs.map((doc) {
      final data = doc.data();
      final fromField = (data['from'] as String?) ?? 'bot';

      return Message(
        id: doc.id,
        from: fromField == 'user' ? Sender.user : Sender.bot,
        text: data['text'] as String? ?? '',
        ts: (data['ts'] as Timestamp).toDate(),
      );
    }).toList();

    state = msgs;
  }

  Future<void> send(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;

    final user = _auth.currentUser;
    if (user == null) return;

    final uid = user.uid;
    final now = DateTime.now();

    final userMsg = Message(
      id: now.microsecondsSinceEpoch.toString(),
      from: Sender.user,
      text: trimmed,
      ts: now,
    );

    state = [...state, userMsg];

    await _db
        .collection('users')
        .doc(uid)
        .collection('messages')
        .doc(userMsg.id)
        .set({
      'from': 'user',
      'text': userMsg.text,
      'ts': now,
    });

    final answerText = await _client.send(trimmed, userId: uid);

    final botMsg = Message(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      from: Sender.bot,
      text: answerText,
      ts: DateTime.now(),
    );

    state = [...state, botMsg];

    await _db
        .collection('users')
        .doc(uid)
        .collection('messages')
        .doc(botMsg.id)
        .set({
      'from': 'bot',
      'text': botMsg.text,
      'ts': botMsg.ts,
    });
  }

  Future<void> clearChat() async {
    final user = _auth.currentUser;
    if (user == null) return;

    final uid = user.uid;

    final query = await _db
        .collection('users')
        .doc(uid)
        .collection('messages')
        .get();

    final batch = _db.batch();
    for (final doc in query.docs) {
      batch.delete(doc.reference);
    }
    await batch.commit();

    // Clear UI as well
    state = [];
  }
}
