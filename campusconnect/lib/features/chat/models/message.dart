enum Sender { user, bot }

class Message {
  final String id;
  final Sender from;
  final String text;
  final DateTime ts;

  Message({required this.id, required this.from, required this.text, required this.ts});
}
