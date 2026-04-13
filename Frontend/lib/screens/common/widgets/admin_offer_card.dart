import 'package:flutter/material.dart';

import '../../../models/offre.dart';

class AdminOfferCard extends StatelessWidget {
  final Offre offer;
  final int candidatesCount;

  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onChangeStatus;

  // NOUVEAU
  final VoidCallback onOpenCandidates;

  const AdminOfferCard({
    super.key,
    required this.offer,
    required this.candidatesCount,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
    required this.onChangeStatus,
    required this.onOpenCandidates,
  });

  static const _bgCard = Color(0xFF101F2A);
  static const _muted = Color(0xFF7D8A97);

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(22),
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: _bgCard,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: Colors.white12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: _titleBlock()),
                const SizedBox(width: 10),
                _pill(_statusLabel(offer.statut)),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              children: [
                _metaChip(Icons.business, offer.entreprise),
                _metaChip(Icons.place, offer.lieu),
                _metaChip(Icons.people_alt_outlined, '$candidatesCount candidature(s)'),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                TextButton.icon(
                  onPressed: onOpenCandidates,
                  icon: const Icon(Icons.people_alt_outlined),
                  label: Text('Candidats ($candidatesCount)'),
                ),
                TextButton.icon(
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('Modifier'),
                ),
                TextButton.icon(
                  onPressed: onChangeStatus,
                  icon: const Icon(Icons.sync_alt),
                  label: const Text('Statut'),
                ),
                IconButton(
                  tooltip: 'Supprimer',
                  onPressed: onDelete,
                  icon: const Icon(Icons.delete_outline),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _titleBlock() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          offer.titre,
          style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 4),
        Text(
          '${offer.categorie} • ${offer.typeContrat.toString().split(".").last} • '
          '${offer.tempsTravail.toString().split(".").last}',
          style: const TextStyle(color: _muted),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 4),
        Text(
          '${offer.salaireMinK}-${offer.salaireMaxK}k',
          style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.w700),
        ),
      ],
    );
  }

  Widget _metaChip(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white10,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: Colors.white70),
          const SizedBox(width: 6),
          Text(text, style: const TextStyle(color: Colors.white70)),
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

  String _statusLabel(OffreStatut s) {
    switch (s) {
      case OffreStatut.PUBLIEE:
        return 'PUBLIÉE';
      case OffreStatut.BROUILLON:
        return 'BROUILLON';
      case OffreStatut.CLOTUREE:
        return 'CLOTURÉE';
      case OffreStatut.ARCHIVEE:
        return 'ARCHIVÉE';
    }
  }
}
