import 'package:flutter/material.dart';

import '../../../core/time_ago.dart';
import '../../../models/candidature.dart';
import '../../../models/offre.dart';
import '../../../models/utilisateur.dart';

class AdminCandidateCard extends StatelessWidget {
  final Candidature candidature;
  final Utilisateur? candidate;
  final Offre? offer;

  final VoidCallback onOpenDetails;
  final VoidCallback onOpenStatus;

  // NOUVEAU
  final VoidCallback? onOpenContract;

  const AdminCandidateCard({
    super.key,
    required this.candidature,
    required this.candidate,
    required this.offer,
    required this.onOpenDetails,
    required this.onOpenStatus,
    this.onOpenContract,
  });

  static const _bgCard = Color(0xFF101F2A);
  static const _muted = Color(0xFF7D8A97);

  bool get _canSeeContract {
    final st = candidature.normalizedStage();
    return st == CandidatureStatut.CONTRACT_PROPOSAL ||
        st == CandidatureStatut.CONTRACT_SIGNED;
  }

  @override
  Widget build(BuildContext context) {
    final backendName = (candidature.userFullName ?? '').trim();
    final name = backendName.isNotEmpty
        ? backendName
        : '${candidate?.prenom ?? 'Candidat'} ${candidate?.nom ?? ''}'.trim();
    final job = offer?.titre ?? 'Offre';
    final when = timeAgo(candidature.appliedAt);

    final badge = _badgeLabel(candidature.normalizedStage());

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _bgCard,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 22,
                child: Text(
                  _initials(name),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: const TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 2),
                    Text(job, style: const TextStyle(color: _muted)),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(when, style: const TextStyle(color: _muted, fontSize: 12)),
                  const SizedBox(height: 6),
                  _pill(badge),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),

          Row(
            children: [
              TextButton.icon(
                onPressed: onOpenDetails,
                icon: const Icon(Icons.visibility),
                label: const Text('Détails'),
              ),
              const SizedBox(width: 8),
              TextButton.icon(
                onPressed: onOpenStatus,
                icon: const Icon(Icons.sync_alt),
                label: const Text('Statut'),
              ),

              // NOUVEAU: bouton contrat si autorisé + callback fourni
              if (_canSeeContract && onOpenContract != null) ...[
                const SizedBox(width: 8),
                TextButton.icon(
                  onPressed: onOpenContract,
                  icon: const Icon(Icons.description_outlined),
                  label: const Text('Contrat'),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _pill(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white12),
      ),
      child: Text(text, style: const TextStyle(fontSize: 12)),
    );
  }

  String _badgeLabel(CandidatureStatut s) {
    switch (s) {
      case CandidatureStatut.ENVOYEE:
        return 'Candidature envoyée';
      case CandidatureStatut.QUALIFICATION_INTERNE:
        return 'Qualification';
      case CandidatureStatut.FIRST_INTERVIEW:
        return 'First Interview';
      case CandidatureStatut.SECOND_INTERVIEW:
        return 'Second Interview';
      case CandidatureStatut.CONTRACT_PROPOSAL:
        return 'Offre envoyée';
      case CandidatureStatut.CONTRACT_SIGNED:
        return 'Signé';
      case CandidatureStatut.REFUSEE:
        return 'Refusé';
      default:
        return 'En cours';
    }
  }

  String _initials(String name) {
    final parts = name.split(' ').where((e) => e.trim().isNotEmpty).toList();
    if (parts.isEmpty) return 'U';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts[0].substring(0, 1) + parts[1].substring(0, 1)).toUpperCase();
  }
}
