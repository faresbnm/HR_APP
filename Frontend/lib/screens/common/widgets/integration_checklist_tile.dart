import 'package:flutter/material.dart';

import '../../../models/integration.dart';

class IntegrationChecklistTile extends StatelessWidget {
  final IntegrationTask task;
  final ValueChanged<bool>? onChanged;

  const IntegrationChecklistTile({
    super.key,
    required this.task,
    this.onChanged,
  });

  String _formatDate(DateTime d) {
    final day = d.day.toString().padLeft(2, '0');
    final month = d.month.toString().padLeft(2, '0');
    final year = d.year.toString();
    return '$day/$month/$year';
  }

  Color _tagBg(String tag) {
    switch (tag.toUpperCase()) {
      case 'IT':
        return const Color(0x332E8BFF);
      case 'MANAGER':
        return const Color(0x334D5D78);
      case 'RH':
      default:
        return const Color(0x334C8BFF);
    }
  }

  Color _tagFg(String tag) {
    switch (tag.toUpperCase()) {
      case 'IT':
        return const Color(0xFF2E8BFF);
      case 'MANAGER':
        return const Color(0xFFB7C4D9);
      case 'RH':
      default:
        return const Color(0xFFD6E4FF);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDone = task.isDone;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF101C31),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDone ? const Color(0xFF1A2A45) : const Color(0xFF1F5CA8),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Checkbox(
            value: isDone,
            onChanged: onChanged == null ? null : (v) => onChanged!(v ?? false),
            shape: const CircleBorder(),
            side: const BorderSide(color: Color(0xFF5F7596)),
            activeColor: const Color(0xFF2E8BFF),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  task.title,
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                    decoration: isDone
                        ? TextDecoration.none
                        : TextDecoration.none,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: _tagBg(task.tag),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        task.tag.toUpperCase(),
                        style: TextStyle(
                          color: _tagFg(task.tag),
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        isDone && task.completedAt != null
                            ? 'Fait le ${_formatDate(task.completedAt!)}'
                            : (task.dueDate != null
                                  ? 'Date limite : ${_formatDate(task.dueDate!)}'
                                  : 'En attente'),
                        style: TextStyle(
                          color: isDone
                              ? const Color(0xFF7F91AD)
                              : const Color(0xFF2E8BFF),
                          fontSize: 12,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
