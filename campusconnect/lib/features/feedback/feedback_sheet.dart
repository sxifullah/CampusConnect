import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FeedbackSheet extends StatefulWidget {
  const FeedbackSheet({super.key});

  @override
  State<FeedbackSheet> createState() => _FeedbackSheetState();
}

class _FeedbackSheetState extends State<FeedbackSheet> {
  int _rating = 4;
  final _ctrl = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('Rate your experience', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          DropdownButton<int>(
            value: _rating,
            items: List.generate(5, (i) => i + 1)
                .map((v) => DropdownMenuItem(value: v, child: Text(v.toString())))
                .toList(),
            onChanged: (v) => setState(() => _rating = v ?? 4),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _ctrl,
            maxLines: 3,
            decoration: const InputDecoration(hintText: 'Optional comment'),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _save,
              child: const Text('Submit'),
            ),
          )
        ],
      ),
    );
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    final entry = '$_rating|${_ctrl.text}|${DateTime.now().toIso8601String()}';
    final list = prefs.getStringList('feedback') ?? <String>[];
    list.add(entry);
    await prefs.setStringList('feedback', list);
    if (mounted) Navigator.pop(context);
  }
}
