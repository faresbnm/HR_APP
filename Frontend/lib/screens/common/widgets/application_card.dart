import 'package:flutter/material.dart';

import '../../../../models/candidature.dart';
import '../../../../models/offre.dart';

class ApplicationCard extends StatelessWidget {
  final Candidature app;
  final Offre? offer;
  final bool isFavorite;

  final VoidCallback onOpenDetails;
  final VoidCallback onToggleFavorite;
  final VoidCallback onDelete;
  final VoidCallback onFeedback;

  const ApplicationCard({
    super.key,
    required this.app,
    required this.offer,
    required this.isFavorite,
    required this.onOpenDetails,
    required this.onToggleFavorite,
    required this.onDelete,
    required this.onFeedback,
  });

  static const _bgCard = Color(0xFF101F2A);
  static const _muted = Color(0xFF7D8A97);
  static const _textSoft = Color(0xFFB9C2CC);
  static const _accent = Color(0xFF1FB6FF);

  @override
  Widget build(BuildContext context) {
    final normalized = app.normalizedStage();
    final visibleStage = _candidateVisibleStage(normalized);

    final status = _statusUi(visibleStage);

    final title = offer?.titre ?? 'Offre';
    final company = offer?.entreprise ?? 'Entreprise';

    final applied = _formatApplied(app.appliedAt);
    final isRefused = visibleStage == CandidatureStatut.REFUSEE;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _bgCard,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                applied,
                style: const TextStyle(
                  color: _muted,
                  fontSize: 10.5,
                  letterSpacing: 0.3,
                ),
              ),
              const Spacer(),
              _statusPill(status.label, status.bg, status.fg),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 4),
          Text(
            company,
            style: const TextStyle(
              color: _accent,
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          if (!isRefused) ...[
            Row(
              children: [
                const Text(
                  'Progression du recrutement',
                  style: TextStyle(
                    color: _textSoft,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Spacer(),
                Text(
                  'Étape ${app.stepCurrent} / ${app.stepTotal}',
                  style: const TextStyle(
                    color: _muted,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: _progressValue(app.stepCurrent, app.stepTotal),
                minHeight: 8,
                backgroundColor: Colors.white10,
                valueColor: const AlwaysStoppedAnimation<Color>(_accent),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Prochaine étape : ${_safeNextStep(app.nextStepLabel)}',
              style: const TextStyle(color: _muted, fontSize: 11.5),
            ),
          ] else ...[
            Text(
              app.feedbackMessage ??
                  "Merci pour votre intérêt. Après examen de votre profil, nous avons décidé de ne pas poursuivre votre candidature pour ce poste.",
              style: const TextStyle(
                color: _textSoft,
                height: 1.35,
                fontSize: 12.5,
              ),
            ),
          ],
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  onPressed: isRefused ? onFeedback : onOpenDetails,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _accent,
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(44),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    isRefused ? 'Feedback' : 'Voir les détails',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              InkWell(
                onTap: isRefused ? onDelete : () => _openMenu(context),
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: Colors.white10,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.white12),
                  ),
                  child: Icon(
                    isRefused ? Icons.delete_outline : Icons.more_horiz,
                    color: Colors.white70,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  CandidatureStatut _candidateVisibleStage(CandidatureStatut s) {
    switch (s) {
      case CandidatureStatut.QUALIFICATION_INTERNE:
        return CandidatureStatut.ENVOYEE;

      case CandidatureStatut.ENVOYEE:
      case CandidatureStatut.FIRST_INTERVIEW:
      case CandidatureStatut.SECOND_INTERVIEW:
      case CandidatureStatut.CONTRACT_PROPOSAL:
      case CandidatureStatut.CONTRACT_SIGNED:
      case CandidatureStatut.REFUSEE:

      case CandidatureStatut.EN_REVISION:
      case CandidatureStatut.ENTRETIEN:
      case CandidatureStatut.ACCEPTEE:
        return s;
    }
  }

  String _safeNextStep(String? v) {
    final s = (v ?? '').trim();
    return s.isEmpty ? '-' : s;
  }

  void _openMenu(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF0F1B24),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  leading: Icon(
                    isFavorite ? Icons.star : Icons.star_border,
                    color: Colors.white70,
                  ),
                  title: Text(
                    isFavorite ? 'Retirer des favoris' : 'Ajouter aux favoris',
                    style: const TextStyle(color: Colors.white),
                  ),
                  onTap: () {
                    Navigator.pop(ctx);
                    onToggleFavorite();
                  },
                ),
                ListTile(
                  leading:
                      const Icon(Icons.delete_outline, color: Colors.white70),
                  title: const Text(
                    'Supprimer la candidature',
                    style: TextStyle(color: Colors.white),
                  ),
                  onTap: () {
                    Navigator.pop(ctx);
                    onDelete();
                  },
                ),
                const SizedBox(height: 4),
              ],
            ),
          ),
        );
      },
    );
  }

  double _progressValue(int current, int total) {
    if (total <= 0) return 0;
    final v = current / total;
    if (v < 0) return 0;
    if (v > 1) return 1;
    return v;
  }

  String _formatApplied(DateTime dt) {
    const months = [
      'JAN.',
      'FÉV.',
      'MAR.',
      'AVR.',
      'MAI',
      'JUIN',
      'JUIL.',
      'AOÛT',
      'SEP.',
      'OCT.',
      'NOV.',
      'DÉC.'
    ];
    final d = dt.day.toString().padLeft(2, '0');
    final m = months[dt.month - 1];
    final y = dt.year;
    return 'APPLIQUÉ LE $d $m $y';
  }

  _StatusUI _statusUi(CandidatureStatut s) {
    switch (s) {
      case CandidatureStatut.REFUSEE:
        return _StatusUI('REFUSÉE', const Color(0xFF3B1B22),
            const Color(0xFFFF6B6B));

      case CandidatureStatut.CONTRACT_SIGNED:
        return _StatusUI('CONTRAT SIGNÉ', const Color(0xFF143B34),
            const Color(0xFF4ADE80));

      case CandidatureStatut.CONTRACT_PROPOSAL:
        return _StatusUI('OFFRE ENVOYÉE', const Color(0xFF1B3A52),
            const Color(0xFF7CC7FF));

      case CandidatureStatut.SECOND_INTERVIEW:
        return _StatusUI('SECOND INTERVIEW', const Color(0xFF143B34),
            const Color(0xFF4ADE80));

      case CandidatureStatut.FIRST_INTERVIEW:
        return _StatusUI('FIRST INTERVIEW', const Color(0xFF143B34),
            const Color(0xFF4ADE80));

      case CandidatureStatut.ENVOYEE:
      case CandidatureStatut.QUALIFICATION_INTERNE:
      case CandidatureStatut.EN_REVISION:
      case CandidatureStatut.ENTRETIEN:
      case CandidatureStatut.ACCEPTEE:
        return _StatusUI('ENVOYÉE', const Color(0xFF1B3A52),
            const Color(0xFF7CC7FF));
    }
  }

  Widget _statusPill(String text, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(
          color: fg,
          fontSize: 10.5,
          fontWeight: FontWeight.w900,
          height: 1.1,
        ),
      ),
    );
  }
}

class _StatusUI {
  final String label;
  final Color bg;
  final Color fg;
  _StatusUI(this.label, this.bg, this.fg);
}
