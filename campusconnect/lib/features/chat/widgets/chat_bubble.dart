import 'package:flutter/material.dart';
import '../models/message.dart';

class ChatBubble extends StatelessWidget {
  final Message msg;
  const ChatBubble({super.key, required this.msg});

  @override
  Widget build(BuildContext context) {
    final isUser = msg.from == Sender.user;
    final theme = Theme.of(context);

    final align =
    isUser ? MainAxisAlignment.end : MainAxisAlignment.start;

    final bgGradient = isUser
        ? const LinearGradient(
      colors: [
        Color(0xFFFFF07A), // soft yellow
        Color(0xFFFFE066),
      ],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    )
        : const LinearGradient(
      colors: [
        Color(0xFF1AA77A), // teal
        Color(0xFF128060),
      ],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    );

    final fg = isUser ? Colors.black87 : Colors.white;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisAlignment: align,
        children: [
          // BOT AVATAR
          if (!isUser) ...[
            Container(
              padding: const EdgeInsets.all(6),
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [
                    Color(0xFF1AA77A),
                    Color(0xFFFFC93C),
                  ],
                ),
              ),
              child: const Icon(
                Icons.room_rounded,
                size: 18,
                color: Colors.white,
              ),
            ),
            const SizedBox(width: 8),
          ],

          // MESSAGE
          Flexible(
            child: Container(
              constraints: const BoxConstraints(maxWidth: 280),
              padding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                gradient: bgGradient,
                borderRadius: BorderRadius.circular(22),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black12.withOpacity(0.05),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  )
                ],
              ),
              child: Text(
                msg.text,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: fg,
                  height: 1.35,
                ),
              ),
            ),
          ),

          // USER AVATAR
          if (isUser) ...[
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.all(6),
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: Color(0xFFFFC93C),
              ),
              child: const Icon(
                Icons.person_rounded,
                size: 18,
                color: Color(0xFF2D1348),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
