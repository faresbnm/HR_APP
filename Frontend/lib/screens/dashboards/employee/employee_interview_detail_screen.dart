import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/api_client.dart';
import '../../../models/candidature.dart';
import '../../../models/entretien.dart';
import '../../../models/offre.dart';
import '../../../models/utilisateur.dart';

class EmployeeInterviewDetailScreen extends StatelessWidget {
  final Entretien interview;

  const EmployeeInterviewDetailScreen({
    super.key,
    required this.interview,
  });

  static const Color _bg = Color(0xFF0B141B);
  static const Color _surface = Color(0xFF101F2A);
  static const Color _surfaceSoft = Color(0xFF101F2A);
  static const Color _stroke = Color(0x1AFFFFFF);
  static const Color _textMuted = Color(0xFF9AA6B2);
  static const Color _accent = Color(0xFF1FB6FF);
  static const Color _success = Color(0xFF41D38A);

  @override
  Widget build(BuildContext context) {
    final safeInterview = ApiClient.getInterviewByIdSync(interview.id) ?? interview;
    final Candidature? candidature =
        ApiClient.getCandidatureById(safeInterview.candidatureId);
    final Offre? offer =
        candidature == null ? null : ApiClient.getOfferById(candidature.offreId);

    final List<Utilisateur> interviewers = safeInterview.interviewerIds
        .map((id) => ApiClient.getUserById(id))
        .whereType<Utilisateur>()
        .toList();

    final String title = _resolveTitle(offer, candidature, safeInterview);
    final String company = _resolveCompany(offer);

    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.chevron_left, color: Colors.white),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        titleSpacing: 0,
        title: const Text(
          'Détails entretien',
          style: TextStyle(
            color: Colors.white,
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 16),
        children: [
          _HeaderCard(
            title: title,
            company: company,
            statusLabel: _statusLabel(safeInterview.statut),
            statusColor: _statusColor(safeInterview.statut),
          ),
          const SizedBox(height: 14),
          _SectionLabel('DATE ET HEURE'),
          const SizedBox(height: 8),
          _InfoCard(
            child: Row(
              children: [
                _IconBadge(
                  icon: Icons.calendar_today_rounded,
                  background: const Color(0x1F1FB6FF),
                  iconColor: _accent,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _formatDate(safeInterview.debut),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${_formatTime(safeInterview.debut)}  -  ${_formatTime(safeInterview.fin)}',
                        style: const TextStyle(
                          color: _textMuted,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _SectionLabel('FORMAT'),
          const SizedBox(height: 8),
          _InfoCard(
            child: Row(
              children: [
                _IconBadge(
                  icon: _modeIcon(safeInterview.mode),
                  background: const Color(0x1F1FB6FF),
                  iconColor: _accent,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _modeLabel(safeInterview.mode),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _modeDetails(safeInterview),
                        style: const TextStyle(
                          color: _accent,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                if (safeInterview.mode == EntretienMode.VISIO)
                  InkWell(
                    onTap: () => _openMeetingLink(context, safeInterview),
                    borderRadius: BorderRadius.circular(999),
                    child: Container(
                      width: 30,
                      height: 30,
                      decoration: const BoxDecoration(
                        color: _accent,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.call_rounded,
                        color: Colors.white,
                        size: 16,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _SectionLabel('INTERVIEWER(S)'),
          const SizedBox(height: 8),
          _InfoCard(
            child: Row(
              children: [
                _IconBadge(
                  icon: Icons.people_alt_outlined,
                  background: const Color(0x1FFFFFFF),
                  iconColor: const Color(0xFF9AA6B2),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    interviewers.isEmpty
                        ? 'Non renseigné'
                        : interviewers
                            .map((u) => '${u.prenom} ${u.nom}'.trim())
                            .where((e) => e.trim().isNotEmpty)
                            .join(', '),
                    style: TextStyle(
                      color: interviewers.isEmpty ? _textMuted : Colors.white,
                      fontSize: 14,
                      fontStyle:
                          interviewers.isEmpty ? FontStyle.italic : FontStyle.normal,
                      fontWeight:
                          interviewers.isEmpty ? FontWeight.w500 : FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Center(
            child: Text(
              _footerMessage(safeInterview),
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white.withOpacity(0.34),
                fontSize: 11,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _statusLabel(EntretienStatut status) {
    switch (status) {
      case EntretienStatut.A_PLANIFIER:
        return 'EN ATTENTE';
      case EntretienStatut.PLANIFIE:
        return 'CONFIRMÉ';
      case EntretienStatut.TERMINE:
        return 'TERMINE';
      case EntretienStatut.ANNULE:
        return 'ANNULÉ';
    }
  }

  Color _statusColor(EntretienStatut status) {
    switch (status) {
      case EntretienStatut.A_PLANIFIER:
        return const Color(0xFFFFB84D);
      case EntretienStatut.PLANIFIE:
        return const Color(0xFF69A7FF);
      case EntretienStatut.TERMINE:
        return _success;
      case EntretienStatut.ANNULE:
        return const Color(0xFFFF6B6B);
    }
  }

  IconData _modeIcon(EntretienMode mode) {
    switch (mode) {
      case EntretienMode.VISIO:
        return Icons.videocam_rounded;
      case EntretienMode.PRESENTIEL:
        return Icons.location_on_rounded;
      case EntretienMode.TELEPHONE:
        return Icons.call_rounded;
    }
  }

  String _modeLabel(EntretienMode mode) {
    switch (mode) {
      case EntretienMode.VISIO:
        return 'Visioconférence';
      case EntretienMode.PRESENTIEL:
        return 'Présentiel';
      case EntretienMode.TELEPHONE:
        return 'Téléphone';
    }
  }

  String _modeDetails(Entretien interview) {
    final raw = interview.lienOuLieu.trim();
    if (interview.mode == EntretienMode.TELEPHONE) {
      return raw.isEmpty ? 'Ligne : -' : 'Ligne : $raw';
    }
    if (interview.mode == EntretienMode.PRESENTIEL) {
      return raw.isEmpty ? 'Lieu : -' : 'Lieu : $raw';
    }
    return raw.isEmpty ? 'Lien : -' : 'Lien : $raw';
  }

  String _formatDate(DateTime date) {
    const months = [
      'Janvier',
      'Février',
      'Mars',
      'Avril',
      'Mai',
      'Juin',
      'Juillet',
      'Août',
      'Septembre',
      'Octobre',
      'Novembre',
      'Decembre',
    ];
    return '${date.day.toString().padLeft(2, '0')} ${months[date.month - 1]} ${date.year}';
  }

  String _formatTime(DateTime date) {
    final h = date.hour.toString().padLeft(2, '0');
    final m = date.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  String _resolveTitle(Offre? offer, Candidature? candidature, Entretien interview) {
    final t = (offer?.titre ?? '').trim();
    if (t.isNotEmpty) return t;
    if ((candidature?.offreId ?? '').trim().isNotEmpty) {
      return 'Entretien - Offre ${candidature!.offreId}';
    }
    return 'Entretien ${interview.id}';
  }

  String _resolveCompany(Offre? offer) {
    final c = (offer?.entreprise ?? '').trim();
    return c.isEmpty ? '-' : c;
  }

  String _footerMessage(Entretien interview) {
    if (interview.statut == EntretienStatut.TERMINE) {
      return 'Entretien terminé.';
    }
    if (interview.statut == EntretienStatut.ANNULE) {
      return 'Entretien annulé.';
    }
    return 'Détail entretien en lecture seule.';
  }

  Future<void> _openMeetingLink(BuildContext context, Entretien interview) async {
    if (interview.mode != EntretienMode.VISIO) return;
    final raw = interview.lienOuLieu.trim();
    if (raw.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lien visio indisponible.')),
      );
      return;
    }
    final uri = Uri.tryParse(raw);
    if (uri == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lien visio invalide.')),
      );
      return;
    }
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Impossible d’ouvrir le lien visio.')),
      );
    }
  }
}

class _HeaderCard extends StatelessWidget {
  final String title;
  final String company;
  final String statusLabel;
  final Color statusColor;

  const _HeaderCard({
    required this.title,
    required this.company,
    required this.statusLabel,
    required this.statusColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      decoration: BoxDecoration(
        color: EmployeeInterviewDetailScreen._surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: EmployeeInterviewDetailScreen._stroke),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(right: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      height: 1.2,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    company,
                    style: const TextStyle(
                      color: EmployeeInterviewDetailScreen._accent,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: statusColor.withOpacity(0.10),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: statusColor.withOpacity(0.22)),
              boxShadow: [
                BoxShadow(
                  color: statusColor.withOpacity(0.14),
                  blurRadius: 14,
                  spreadRadius: 1,
                ),
              ],
            ),
            child: Text(
              statusLabel,
              style: TextStyle(
                color: statusColor,
                fontSize: 10.5,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;

  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        color: EmployeeInterviewDetailScreen._textMuted,
        fontSize: 11,
        fontWeight: FontWeight.w900,
        letterSpacing: 1.1,
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  final Widget child;

  const _InfoCard({
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: EmployeeInterviewDetailScreen._surfaceSoft,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: EmployeeInterviewDetailScreen._stroke),
      ),
      child: child,
    );
  }
}

class _IconBadge extends StatelessWidget {
  final IconData icon;
  final Color background;
  final Color iconColor;

  const _IconBadge({
    required this.icon,
    required this.background,
    required this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 30,
      height: 30,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(
        icon,
        color: iconColor,
        size: 16,
      ),
    );
  }
}
