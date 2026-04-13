import 'package:flutter/material.dart';
import '../../../models/entretien.dart';

class InterviewCard extends StatelessWidget {
  final String title; // ex: "Développeur Fullstack Senior"
  final String subtitle; // ex: "HR Team & Tech Lead"
  final Entretien interview;

  final String primaryLabel; // "Rejoindre" / "Replanifier"
  final VoidCallback onPrimary;
  final VoidCallback onMore; // menu "..."

  const InterviewCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.interview,
    required this.primaryLabel,
    required this.onPrimary,
    required this.onMore,
  });

  static const _bgCard = Color(0xFF101F2A);
  static const _muted = Color(0xFF7D8A97);
  static const _accent = Color(0xFF1FB6FF);

  @override
  Widget build(BuildContext context) {
    final modeLabel = _modeLabel(interview.mode);

    final placeText = _placeText(interview);
    final timeText = _timeRange(interview.debut, interview.fin);

    final bool isJoin = primaryLabel.toLowerCase().contains('rejo');
    final Color btnBg = isJoin ? _accent : Colors.white12;
    final Color btnFg = isJoin ? Colors.white : Colors.white70;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: _bgCard,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // "Image" + badge mode + menu
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
            child: Stack(
              children: [
                Container(
                  height: 135,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Colors.white.withOpacity(0.10),
                        Colors.white.withOpacity(0.03),
                      ],
                    ),
                  ),
                  child: Center(
                    child: Icon(
                      interview.mode == EntretienMode.VISIO
                          ? Icons.videocam
                          : interview.mode == EntretienMode.PRESENTIEL
                              ? Icons.meeting_room
                              : Icons.call,
                      color: Colors.white24,
                      size: 42,
                    ),
                  ),
                ),

                Positioned(
                  left: 12,
                  top: 12,
                  child: _pill(modeLabel, _pillBg(interview.mode), _pillFg(interview.mode)),
                ),

                Positioned(
                  right: 6,
                  top: 4,
                  child: IconButton(
                    onPressed: onMore,
                    icon: const Icon(Icons.more_horiz, color: Colors.white70),
                  ),
                ),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Titre
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15.5,
                    fontWeight: FontWeight.w900,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 8),

                // Ligne 1 : heure + intervenants
                Row(
                  children: [
                    const Icon(Icons.schedule, color: Colors.white60, size: 16),
                    const SizedBox(width: 6),
                    Text(
                      timeText,
                      style: const TextStyle(
                        color: _muted,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Icon(Icons.group, color: Colors.white60, size: 16),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        subtitle,
                        style: const TextStyle(
                          color: _muted,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 8),

                // Ligne 2 : lieu
                Row(
                  children: [
                    const Icon(Icons.place, color: Colors.white60, size: 16),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        placeText,
                        style: const TextStyle(
                          color: _muted,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                // Bouton à droite (comme ton screenshot)
                Row(
                  children: [
                    const Spacer(),
                    SizedBox(
                      height: 38,
                      child: ElevatedButton(
                        onPressed: onPrimary,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: btnBg,
                          foregroundColor: btnFg,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: Text(
                          primaryLabel,
                          style: const TextStyle(fontWeight: FontWeight.w900),
                        ),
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

  String _placeText(Entretien it) {
    // Si visio: soit le lien, soit juste "Visio"
    if (it.mode == EntretienMode.VISIO) {
      // Tu peux remplacer par "Visio" si tu ne veux pas montrer le lien
      return it.lienOuLieu.trim().isEmpty ? 'Visio' : it.lienOuLieu;
    }
    // Présentiel / Téléphone
    return it.lienOuLieu.trim().isEmpty ? '-' : it.lienOuLieu;
  }

  String _modeLabel(EntretienMode mode) {
    switch (mode) {
      case EntretienMode.VISIO:
        return 'VISIO';
      case EntretienMode.PRESENTIEL:
        return 'PRÉSENTIEL';
      case EntretienMode.TELEPHONE:
        return 'TÉLÉPHONE';
    }
  }

  Color _pillBg(EntretienMode mode) {
    switch (mode) {
      case EntretienMode.VISIO:
        return const Color(0xFF1B3A52);
      case EntretienMode.PRESENTIEL:
        return const Color(0xFF3B2A12);
      case EntretienMode.TELEPHONE:
        return const Color(0xFF143B34);
    }
  }

  Color _pillFg(EntretienMode mode) {
    switch (mode) {
      case EntretienMode.VISIO:
        return const Color(0xFF7CC7FF);
      case EntretienMode.PRESENTIEL:
        return const Color(0xFFFFC46B);
      case EntretienMode.TELEPHONE:
        return const Color(0xFF4ADE80);
    }
  }

  Widget _pill(String text, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
      child: Text(
        text,
        style: TextStyle(
          color: fg,
          fontSize: 10.5,
          fontWeight: FontWeight.w900,
          letterSpacing: 0.4,
        ),
      ),
    );
  }

  String _timeRange(DateTime a, DateTime b) {
    String hhmm(DateTime d) =>
        '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
    return '${hhmm(a)} - ${hhmm(b)}';
  }
}
