import 'package:flutter/material.dart';

import '../../../core/api_client.dart';
import '../../../models/entretien.dart';

class InterviewCard extends StatelessWidget {
  final Entretien interview;
  final VoidCallback? onTap;
  final String? candidateName;
  final String? offerTitle;
  final String? offerCompany;
  final Widget? trailingAction;

  // Optionnel
  final bool showDetailsButton;
  final VoidCallback? onDetails;

  const InterviewCard({
    super.key,
    required this.interview,
    this.onTap,
    this.candidateName,
    this.offerTitle,
    this.offerCompany,
    this.trailingAction,
    this.showDetailsButton = false,
    this.onDetails,
  });

  static const _bg = Color(0xFF0B141B);
  static const _card = Color(0xFF0E1B24);

  @override
  Widget build(BuildContext context) {
    final c = ApiClient.getCandidatureById(interview.candidatureId);
    final u = (c == null) ? null : ApiClient.getUserById(c.candidatId);
    final o = (c == null) ? null : ApiClient.getOfferById(c.offreId);

    final fallbackName = (u == null)
        ? ((c?.userFullName ?? '').trim().isEmpty
              ? 'Candidat inconnu'
              : c!.userFullName!.trim())
        : '${u.prenom} ${u.nom}'.trim();
    final name = (candidateName ?? '').trim().isEmpty
        ? fallbackName
        : candidateName!.trim();

    final fallbackRole = (o?.titre ?? c?.offer?.titre ?? '').toString().trim();
    final fallbackCompany = (o?.entreprise ?? c?.offer?.entreprise ?? '')
        .toString()
        .trim();
    final role = ((offerTitle ?? '').trim().isNotEmpty)
        ? offerTitle!.trim()
        : fallbackRole;
    final company = ((offerCompany ?? '').trim().isNotEmpty)
        ? offerCompany!.trim()
        : fallbackCompany;

    final subtitleParts = <String>[];
    if (role.isNotEmpty) subtitleParts.add(role);
    if (company.isNotEmpty) subtitleParts.add(company);
    final subtitle = subtitleParts.join(' • ');

    final whenLabel = _friendlyDay(interview.debut);
    final timeLabel = _hm(interview.debut);
    final modeLabel = _modeLabel(interview.mode);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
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
                  backgroundColor: Colors.white12,
                  child: Text(
                    _initials(name),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: 12,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                          fontSize: 15,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (subtitle.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ],
                  ),
                ),
                _badge(interview.statut),
                if (trailingAction != null) ...[
                  const SizedBox(width: 8),
                  trailingAction!,
                ],
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              children: [
                _chip(Icons.calendar_today_outlined, '$whenLabel, $timeLabel'),
                _chip(_modeIcon(interview.mode), modeLabel),
                if (interview.lienOuLieu.trim().isNotEmpty)
                  _chip(Icons.link, _shortLinkOrPlace(interview.lienOuLieu)),
              ],
            ),
            if (showDetailsButton) ...[
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerRight,
                child: OutlinedButton(
                  onPressed: onDetails ?? onTap,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: Colors.white24),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'Détails',
                    style: TextStyle(fontWeight: FontWeight.w900),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _badge(EntretienStatut s) {
    late final String t;
    late final Color c;

    switch (s) {
      case EntretienStatut.A_PLANIFIER:
        t = 'À planifier';
        c = Colors.orangeAccent;
        break;
      case EntretienStatut.PLANIFIE:
        t = 'Planifié';
        c = Colors.lightBlueAccent;
        break;
      case EntretienStatut.TERMINE:
        t = 'Terminé';
        c = Colors.lightGreenAccent;
        break;
      case EntretienStatut.ANNULE:
        t = 'Annulé';
        c = Colors.redAccent;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: _bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white12),
      ),
      child: Text(
        t.toUpperCase(),
        style: TextStyle(color: c, fontWeight: FontWeight.w900, fontSize: 11),
      ),
    );
  }

  Widget _chip(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: _bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: Colors.white70),
          const SizedBox(width: 6),
          Text(
            text,
            style: const TextStyle(
              color: Colors.white70,
              fontWeight: FontWeight.w900,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  IconData _modeIcon(EntretienMode m) {
    switch (m) {
      case EntretienMode.VISIO:
        return Icons.videocam_rounded;
      case EntretienMode.PRESENTIEL:
        return Icons.place_rounded;
      case EntretienMode.TELEPHONE:
        return Icons.call;
    }
  }

  String _modeLabel(EntretienMode m) {
    switch (m) {
      case EntretienMode.VISIO:
        return 'Visio';
      case EntretienMode.PRESENTIEL:
        return 'Sur site';
      case EntretienMode.TELEPHONE:
        return 'Téléphone';
    }
  }

  String _hm(DateTime d) {
    final hh = d.hour.toString().padLeft(2, '0');
    final mm = d.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }

  String _friendlyDay(DateTime d) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final date = DateTime(d.year, d.month, d.day);

    final diff = date.difference(today).inDays;
    if (diff == 0) return "Aujourd'hui";
    if (diff == 1) return 'Demain';

    final dd = d.day.toString().padLeft(2, '0');
    final mm = d.month.toString().padLeft(2, '0');
    return '$dd/$mm/${d.year}';
  }

  String _shortLinkOrPlace(String s) {
    final v = s.trim();
    if (v.startsWith('http')) return 'Lien visio';
    if (v.startsWith('+')) return 'Téléphone';
    return v.length > 18 ? '${v.substring(0, 18)}…' : v;
  }

  String _initials(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((e) => e.isNotEmpty)
        .toList();

    if (parts.isEmpty) return '?';
    final a = parts.first.substring(0, 1).toUpperCase();
    final b = parts.length >= 2 ? parts[1].substring(0, 1).toUpperCase() : '';
    return (a + b).trim();
  }
}
