import 'package:flutter/material.dart';

import '../../../core/time_ago.dart';
import '../../../models/candidature.dart';
import '../../../models/offre.dart';
import '../../../models/utilisateur.dart';

class AdminKanbanCard extends StatelessWidget {
  final Candidature candidature;
  final Utilisateur? candidate;
  final Offre? offer;

  final VoidCallback onOpenDetails;
  final VoidCallback onOpenStatus;
  final VoidCallback onOpenContract;

  const AdminKanbanCard({
    super.key,
    required this.candidature,
    required this.candidate,
    required this.offer,
    required this.onOpenDetails,
    required this.onOpenStatus,
    required this.onOpenContract,
  });

  static const _card = Color(0xFF0F1C26);
  static const _muted = Color(0xFF7D8A97);

  bool get _canSeeContract {
    final st = candidature.normalizedStage();
    return st == CandidatureStatut.CONTRACT_PROPOSAL ||
        st == CandidatureStatut.CONTRACT_SIGNED;
  }

  @override
  Widget build(BuildContext context) {
    final name = '${candidate?.prenom ?? 'Candidat'} ${candidate?.nom ?? ''}'.trim();
    final job = offer?.titre ?? 'Offre';
    final company = offer?.entreprise ?? '';
    final location = offer?.lieu ?? '';
    final when = timeAgo(candidature.appliedAt);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: Colors.white10,
                child: Text(
                  _initials(name),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  name,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              PopupMenuButton<_CardAction>(
                icon: const Icon(Icons.more_horiz, color: Colors.white70),
                color: const Color(0xFF101F2A),
                onSelected: (a) {
                  switch (a) {
                    case _CardAction.details:
                      onOpenDetails();
                      break;
                    case _CardAction.status:
                      onOpenStatus();
                      break;
                    case _CardAction.contract:
                      onOpenContract();
                      break;
                  }
                },
                itemBuilder: (_) => [
                  const PopupMenuItem(
                    value: _CardAction.details,
                    child: _MenuRow(icon: Icons.visibility, text: 'Détails'),
                  ),
                  const PopupMenuItem(
                    value: _CardAction.status,
                    child: _MenuRow(icon: Icons.sync_alt, text: 'Changer statut'),
                  ),
                  if (_canSeeContract)
                    const PopupMenuItem(
                      value: _CardAction.contract,
                      child: _MenuRow(icon: Icons.description_outlined, text: 'Contrat'),
                    ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(job, style: const TextStyle(fontWeight: FontWeight.w900)),
          const SizedBox(height: 4),
          Text(
            [company, location].where((e) => e.trim().isNotEmpty).join(' — '),
            style: const TextStyle(color: _muted),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 10),
          Text(when, style: const TextStyle(color: _muted, fontSize: 12)),
        ],
      ),
    );
  }

  String _initials(String name) {
    final parts = name.split(' ').where((e) => e.trim().isNotEmpty).toList();
    if (parts.isEmpty) return 'U';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts[0].substring(0, 1) + parts[1].substring(0, 1)).toUpperCase();
  }
}

enum _CardAction { details, status, contract }

class _MenuRow extends StatelessWidget {
  final IconData icon;
  final String text;
  const _MenuRow({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: Colors.white70),
        const SizedBox(width: 10),
        Text(text),
      ],
    );
  }
}
