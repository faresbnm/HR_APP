import 'package:flutter/material.dart';

import '../../../models/integration.dart';

class IntegrationStatusChip extends StatelessWidget {
  final IntegrationStatus status;
  final bool compact;

  const IntegrationStatusChip({
    super.key,
    required this.status,
    this.compact = false,
  });

  Color _bg() {
    switch (status) {
      case IntegrationStatus.enCours:
        return const Color(0x33FFB800);
      case IntegrationStatus.enRetard:
        return const Color(0x33FF3B5C);
      case IntegrationStatus.termine:
        return const Color(0x3318D38A);
      case IntegrationStatus.archivee:
        return const Color(0x337F91AD);
    }
  }

  Color _fg() {
    switch (status) {
      case IntegrationStatus.enCours:
        return const Color(0xFFFFB800);
      case IntegrationStatus.enRetard:
        return const Color(0xFFFF4D67);
      case IntegrationStatus.termine:
        return const Color(0xFF18D38A);
      case IntegrationStatus.archivee:
        return const Color(0xFFB8C6DB);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 10,
        vertical: compact ? 4 : 5,
      ),
      decoration: BoxDecoration(
        color: _bg(),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: _fg().withValues(alpha: 0.35)),
      ),
      child: Text(
        status.label,
        style: TextStyle(
          color: _fg(),
          fontWeight: FontWeight.w700,
          fontSize: compact ? 10 : 11,
        ),
      ),
    );
  }
}
