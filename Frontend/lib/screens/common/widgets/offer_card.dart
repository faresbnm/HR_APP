import 'package:flutter/material.dart';
import '../../../models/offre.dart';
import 'offer_logo.dart';

class OfferCard extends StatelessWidget {
  final Offre offer;
  final bool isFavorite;
  final VoidCallback onToggleFavorite;
  final VoidCallback onTap;

  // Nouveau
  final bool isAdminView;


  const OfferCard({
    super.key,
    required this.offer,
    required this.isFavorite,
    required this.onToggleFavorite,
    required this.onTap,
    this.isAdminView = false,
  });

  static const _card = Color(0xFF101F2A);
  static const _muted = Color(0xFF7D8A97);
  static const _accent = Color(0xFF1FB6FF);
  static const _salary = Color(0xFF4ADE80);

  String _timeAgo(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 60) return 'il y a ${diff.inMinutes} minutes';
    if (diff.inHours < 24) return 'il y a ${diff.inHours} heures';
    if (diff.inDays == 1) return 'hier';
    return 'il y a ${diff.inDays} jours';
  }

  String _enumLabel(Object e) => e.toString().split('.').last.replaceAll('_', ' ');

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(22),
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: _card,
          borderRadius: BorderRadius.circular(22),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top row: logo + title + bookmark
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                OfferLogo(offer: offer, size: 42, radius: 14),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        offer.titre,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${offer.entreprise} • ${offer.lieu}',
                        style: const TextStyle(color: _muted, fontSize: 12.5),
                      ),

                      // Interne (admin/manager)
                      if (isAdminView) ...[
                        const SizedBox(height: 6),
                        Text(
                          'Statut: ${_enumLabel(offer.statut)}'
                          '${offer.department == null ? '' : ' • Dept: ${offer.department}'}',
                          style: const TextStyle(
                            color: Colors.white60,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                IconButton(
                  onPressed: onToggleFavorite,
                  icon: Icon(isFavorite ? Icons.bookmark : Icons.bookmark_border),
                  color: Colors.white70,
                ),
              ],
            ),

            const SizedBox(height: 10),

            // Tags + salary
            Row(
              children: [
                _chip(_enumLabel(offer.tempsTravail)),
                const SizedBox(width: 8),
                _chip(_enumLabel(offer.typeContrat)),
                const Spacer(),
                Text(
                  '${offer.salaireMinK}k€ - ${offer.salaireMaxK}k€ / an',
                  style: const TextStyle(
                    color: _salary,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),

            if (isAdminView) ...[
              const SizedBox(height: 10),
              _adminLine(
                recruiter: offer.recruiter,
                interviewers: offer.interviewers,
                openings: offer.openings,
              ),
            ],

            const SizedBox(height: 12),

            // Bottom row: time + “Voir plus”
            Row(
              children: [
                Text(
                  _timeAgo(offer.datePublication),
                  style: const TextStyle(color: _muted, fontSize: 12),
                ),
                const Spacer(),
                InkWell(
                  onTap: onTap,
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: _accent,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Row(
                      children: [
                        Text(
                          'Voir plus',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 12.5,
                          ),
                        ),
                        SizedBox(width: 8),
                        Icon(Icons.arrow_forward, size: 16, color: Colors.white),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _adminLine({String? recruiter, List<String>? interviewers, int? openings}) {
    final rec = (recruiter == null || recruiter.trim().isEmpty) ? '-' : recruiter.trim();
    final inter = (interviewers == null || interviewers.isEmpty) ? '-' : interviewers.join(', ');
    final open = (openings == null) ? '-' : '$openings';

    return Text(
      'Recruteur: $rec • Interviewers: $inter • Postes: $open',
      style: const TextStyle(
        color: Colors.white60,
        fontSize: 11.5,
        fontWeight: FontWeight.w700,
      ),
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
    );
  }

  Widget _chip(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white10,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Color(0xFFB9C2CC),
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
