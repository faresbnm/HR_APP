import 'package:flutter/material.dart';
import 'status_chip.dart';

class CandidatureListTile extends StatelessWidget {
  final String title;
  final String company;
  final SimpleCandidatureStatus status;
  final String dateLabel;

  final bool checked;
  final VoidCallback onToggleChecked;
  final VoidCallback onDetails;

  final IconData leadingIcon;
  final bool showCheckmark;

  const CandidatureListTile({
    super.key,
    required this.title,
    required this.company,
    required this.status,
    required this.dateLabel,
    required this.checked,
    required this.onToggleChecked,
    required this.onDetails,
    this.leadingIcon = Icons.work_outline,
    this.showCheckmark = true,
  });

  static const _bgCard = Color(0xFF101F2A); // même couleur que tes cartes Offres
  static const _actionBlue = Color(0xFF1FB6FF);

  @override
  Widget build(BuildContext context) {
    final border = Colors.white.withOpacity(0.08);
    final iconBg = Colors.white.withOpacity(0.06);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _bgCard,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(leadingIcon, size: 22, color: Colors.white.withOpacity(0.90)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                          height: 1.15,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    StatusChip(status: status),
                  ],
                ),
                const SizedBox(height: 5),
                Text(
                  company,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: Colors.white.withOpacity(0.72),
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    if (showCheckmark) ...[
                      InkWell(
                        onTap: onToggleChecked,
                        borderRadius: BorderRadius.circular(8),
                        child: Padding(
                          padding: const EdgeInsets.all(2),
                          child: Icon(
                            checked ? Icons.check_box : Icons.check_box_outline_blank,
                            size: 18,
                            color: checked ? _actionBlue : Colors.white.withOpacity(0.55),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],
                    Expanded(
                      child: Text(
                        dateLabel,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.white.withOpacity(0.62),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: onDetails,
                      style: TextButton.styleFrom(
                        foregroundColor: _actionBlue,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('Détails'),
                          SizedBox(width: 4),
                          Icon(Icons.chevron_right, size: 18),
                        ],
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
