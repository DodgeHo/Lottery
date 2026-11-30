import 'package:flutter/material.dart';

import '../models/saved_ticket_record.dart';
import 'color_ball_row.dart';
import 'lottery_mode_badge.dart';

class SavedRecordCard extends StatelessWidget {
  const SavedRecordCard({
    super.key,
    required this.record,
    required this.onLoad,
    required this.onCheckLatest,
    required this.onCheckIssue,
    required this.onDelete,
    required this.issue,
  });

  final SavedTicketRecord record;
  final VoidCallback onLoad;
  final VoidCallback onCheckLatest;
  final VoidCallback onCheckIssue;
  final VoidCallback onDelete;
  final String issue;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(record.name, style: Theme.of(context).textTheme.titleMedium),
                ),
                Text(record.createdAt.toLocal().toString().substring(0, 16)),
              ],
            ),
            const SizedBox(height: 8),
            ...List<Widget>.generate(record.groups.length, (index) {
              final group = record.groups[index];
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(child: Text('第${index + 1}组  ${group.displayText}')),
                        const SizedBox(width: 8),
                        LotteryModeBadge(isCompound: group.isCompound),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ColorBallRow(
                      type: record.type,
                      mainNumbers: group.mainNumbers,
                      specialNumbers: group.specialNumbers,
                    ),
                  ],
                ),
              );
            }),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.tonalIcon(
                  onPressed: onLoad,
                  icon: const Icon(Icons.upload_file_outlined),
                  label: const Text('载入编辑区'),
                ),
                FilledButton.icon(
                  onPressed: onCheckLatest,
                  icon: const Icon(Icons.history_toggle_off),
                  label: const Text('查最新'),
                ),
                OutlinedButton.icon(
                  onPressed: issue.trim().isEmpty ? null : onCheckIssue,
                  icon: const Icon(Icons.pin_outlined),
                  label: const Text('查指定期'),
                ),
                OutlinedButton.icon(
                  onPressed: onDelete,
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('删除'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
