import 'package:flutter/material.dart';

enum SimpleCandidatureStatus { enCours, acceptee, refusee }

class StatusChip extends StatelessWidget {
  final SimpleCandidatureStatus status;

  const StatusChip({super.key, required this.status});

  String get label {
    switch (status) {
      case SimpleCandidatureStatus.enCours:
        return 'EN COURS';
      case SimpleCandidatureStatus.acceptee:
        return 'ACCEPTÉE';
      case SimpleCandidatureStatus.refusee:
        return 'REFUSÉE';
    }
  }

  Color _bg(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    switch (status) {
      case SimpleCandidatureStatus.enCours:
        return cs.primaryContainer.withOpacity(0.30);
      case SimpleCandidatureStatus.acceptee:
        return Colors.green.withOpacity(0.18);
      case SimpleCandidatureStatus.refusee:
        return Colors.red.withOpacity(0.18);
    }
  }

  Color _fg(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    switch (status) {
      case SimpleCandidatureStatus.enCours:
        return cs.primary;
      case SimpleCandidatureStatus.acceptee:
        return Colors.green.shade300;
      case SimpleCandidatureStatus.refusee:
        return Colors.red.shade300;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: _bg(context),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: _fg(context),
          fontSize: 11,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.4,
        ),
      ),
    );
  }
}
