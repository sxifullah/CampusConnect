import 'package:flutter/material.dart';

class MessageInput extends StatefulWidget {
  final void Function(String) onSend;
  const MessageInput({super.key, required this.onSend});

  @override
  State<MessageInput> createState() => _MessageInputState();
}

class _MessageInputState extends State<MessageInput> {
  final _ctrl = TextEditingController();
  bool _canSend = false;

  @override
  void initState() {
    super.initState();
    _ctrl.addListener(_watch);
  }

  void _watch() {
    setState(() => _canSend = _ctrl.text.trim().isNotEmpty);
  }

  @override
  void dispose() {
    _ctrl.removeListener(_watch);
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Row(
          children: [
            Expanded(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(26),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: TextField(
                  controller: _ctrl,
                  maxLines: 4,
                  minLines: 1,
                  textInputAction: TextInputAction.send,
                  onSubmitted: _handleSend,
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    hintText: 'Type your question here…',
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: _canSend
                      ? const [
                    Color(0xFF1AA77A),
                    Color(0xFFFFC93C),
                  ]
                      : const [
                    Color(0xFFBDBDBD),
                    Color(0xFF9E9E9E),
                  ],
                ),
              ),
              child: IconButton(
                icon: const Icon(Icons.send_rounded,
                    color: Colors.white, size: 20),
                onPressed: _canSend ? () => _handleSend(_ctrl.text) : null,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _handleSend(String value) {
    final text = value.trim();
    if (text.isEmpty) return;

    widget.onSend(text);
    _ctrl.clear();
  }
}
