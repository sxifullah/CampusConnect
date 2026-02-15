import 'package:cloud_firestore/cloud_firestore.dart';

class CampusNotice {
  final String id;
  final DateTime date;
  final String title;
  final String summary;
  final String? tag;
  final String? linkLabel;
  final String? linkUrl;

  CampusNotice({
    required this.id,
    required this.date,
    required this.title,
    required this.summary,
    this.tag,
    this.linkLabel,
    this.linkUrl,
  });

  factory CampusNotice.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};

    final Timestamp? tsDate = data['date'] as Timestamp?;
    final Timestamp? tsCreated = data['createdAt'] as Timestamp?;

    return CampusNotice(
      id: doc.id,
      date: (tsDate ?? tsCreated ?? Timestamp.now()).toDate(),
      title: (data['title'] as String?) ?? 'Untitled notice',
      summary: (data['summary'] as String?) ?? '',
      tag: data['tag'] as String?,
      linkLabel: data['linkLabel'] as String?,
      linkUrl: data['linkUrl'] as String?,
    );
  }
}

