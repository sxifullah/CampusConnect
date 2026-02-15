import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import 'campus_notice.dart';

class NotificationsScreen extends StatelessWidget {
  /// If set, show only notifications for this specific calendar day.
  final DateTime? dateFilter;

  const NotificationsScreen({
    super.key,
    this.dateFilter,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    // --- build the query ---
    Query<Map<String, dynamic>> notificationsQuery;

    String titleText = 'Campus notifications';
    String emptyText = 'No notifications at the moment.';

    if (dateFilter != null) {
      // normalise to start of that day
      final start =
      DateTime(dateFilter!.year, dateFilter!.month, dateFilter!.day);
      final end = start.add(const Duration(days: 1));

      notificationsQuery = FirebaseFirestore.instance
          .collection('notifications')
          .where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
          .where('date', isLessThan: Timestamp.fromDate(end))
          .orderBy('date', descending: true);

      titleText =
      'Notifications for ${start.day.toString().padLeft(2, '0')}/'
          '${start.month.toString().padLeft(2, '0')}/${start.year}';
      emptyText = 'No notifications for this day.';
    } else {
      notificationsQuery = FirebaseFirestore.instance
          .collection('notifications')
          .orderBy('date', descending: true);
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(titleText),
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: notificationsQuery.snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Text(
                'Could not load notifications.',
                style: theme.textTheme.bodyMedium,
              ),
            );
          }

          final docs = snapshot.data?.docs ?? [];
          final notices = docs.map(CampusNotice.fromDoc).toList();

          if (notices.isEmpty) {
            return Center(
              child: Text(
                emptyText,
                style: theme.textTheme.bodyMedium,
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            itemCount: notices.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final n = notices[index];
              final dateStr =
                  '${n.date.day.toString().padLeft(2, '0')}/'
                  '${n.date.month.toString().padLeft(2, '0')}/${n.date.year}';

              return Card(
                elevation: 3,
                shadowColor: Colors.black12,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // date + tag row
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFF128060).withOpacity(0.10),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              dateStr,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: const Color(0xFF128060),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          if (n.tag != null)
                            Text(
                              n.tag!,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: const Color(0xFF6B7280),
                              ),
                            ),
                        ],
                      ),

                      const SizedBox(height: 8),

                      // title
                      Text(
                        n.title,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF111827),
                        ),
                      ),

                      const SizedBox(height: 6),

                      // summary text
                      Text(
                        n.summary,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: const Color(0xFF4B5563),
                        ),
                      ),

                      // optional action link
                      if (n.linkUrl != null && n.linkLabel != null) ...[
                        const SizedBox(height: 8),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton.icon(
                            onPressed: () {
                              // TODO: use url_launcher to open n.linkUrl
                            },
                            icon: const Icon(
                              Icons.open_in_new_rounded,
                              size: 18,
                            ),
                            label: Text(n.linkLabel!),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
