import 'package:flutter/material.dart';

import '../../../models/integration.dart';

class IntegrationCard extends StatelessWidget {
  final Integration integration;
  final VoidCallback? onTap;

  const IntegrationCard({super.key, required this.integration, this.onTap});

  Color _progressColor(IntegrationStatus status) {
    switch (status) {
      case IntegrationStatus.enRetard:
        return const Color(0xFFFF4D67);
      case IntegrationStatus.enCours:
        return const Color(0xFF2E8BFF);
      case IntegrationStatus.termine:
        return const Color(0xFF12D68A);
      case IntegrationStatus.archivee:
        return const Color(0xFF7F91AD);
    }
  }

  Color _statusBg(IntegrationStatus status) {
    switch (status) {
      case IntegrationStatus.enRetard:
        return const Color(0x33FF4D67);
      case IntegrationStatus.enCours:
        return const Color(0x33FFB020);
      case IntegrationStatus.termine:
        return const Color(0x3312D68A);
      case IntegrationStatus.archivee:
        return const Color(0x337F91AD);
    }
  }

  Color _statusFg(IntegrationStatus status) {
    switch (status) {
      case IntegrationStatus.enRetard:
        return const Color(0xFFFF4D67);
      case IntegrationStatus.enCours:
        return const Color(0xFFFFB020);
      case IntegrationStatus.termine:
        return const Color(0xFF12D68A);
      case IntegrationStatus.archivee:
        return const Color(0xFFB8C6DB);
    }
  }

  String _formatDate(DateTime d) {
    final day = d.day.toString().padLeft(2, '0');
    final monthNames = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final month = monthNames[d.month - 1];
    return '$day $month, ${d.year}';
  }

  Widget _buildStatusChip() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: _statusBg(integration.status),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: _statusFg(integration.status).withValues(alpha: 0.35),
        ),
      ),
      child: Text(
        integration.status.label,
        style: TextStyle(
          color: _statusFg(integration.status),
          fontWeight: FontWeight.w700,
          fontSize: 10,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final progressValue = integration.progress.clamp(0.0, 1.0);
    final progressColor = _progressColor(integration.status);
    final isArchived = integration.status == IntegrationStatus.archivee;

    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFF111E35),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFF1A2A45)),
        ),
        child: Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: _AvatarBox(path: integration.avatarPath),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Opacity(
                    opacity: isArchived ? 0.9 : 1,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          integration.employeeName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Poste: ${integration.jobTitle}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFFD5DEEF),
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Département: ${integration.department}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFFD5DEEF),
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Date de début: ${_formatDate(integration.startDate)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFF7F91AD),
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                _buildStatusChip(),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                const Text(
                  'Progression',
                  style: TextStyle(color: Color(0xFFB9C7DA), fontSize: 12),
                ),
                const Spacer(),
                Text(
                  '${integration.progressPercent}%',
                  style: TextStyle(
                    color: progressColor,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                minHeight: 6,
                value: progressValue,
                backgroundColor: const Color(0xFF1B2A44),
                valueColor: AlwaysStoppedAnimation<Color>(progressColor),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AvatarBox extends StatelessWidget {
  final String? path;

  const _AvatarBox({this.path});

  @override
  Widget build(BuildContext context) {
    final imagePath = (path != null && path!.isNotEmpty)
        ? path!
        : 'assets/images/default_avatar.png';

    return SizedBox(
      width: 56,
      height: 56,
      child: Image.asset(
        imagePath,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) {
          return Container(
            color: const Color(0xFF22324A),
            child: const Icon(Icons.person, color: Colors.white70),
          );
        },
      ),
    );
  }
}
