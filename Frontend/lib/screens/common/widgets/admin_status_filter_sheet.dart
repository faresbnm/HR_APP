import 'package:flutter/material.dart';

import '../../../models/offre.dart';

class AdminStatusFilterSheet extends StatelessWidget {
  final OffreStatut? selected; // null => Tout
  final ValueChanged<OffreStatut?> onSelected;

  const AdminStatusFilterSheet({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  static const _bg = Color(0xFF0B141B);
  static const _card = Color(0xFF101F2A);

  @override
  Widget build(BuildContext context) {
    final items = <OffreStatut?>[
      null,
      OffreStatut.PUBLIEE,
      OffreStatut.BROUILLON,
      OffreStatut.CLOTUREE,
      OffreStatut.ARCHIVEE,
    ];

    return SafeArea(
      child: Container(
        margin: const EdgeInsets.all(12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: _bg,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.white12),
        ),
        child: Container(
          decoration: BoxDecoration(
            color: _card,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.white12),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 8),
              const Text(
                'Filtrer par statut',
                style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
              ),
              const SizedBox(height: 6),
              ...items.map((s) {
                final isSel = selected == s;
                return ListTile(
                  title: Text(_label(s), style: const TextStyle(fontWeight: FontWeight.w800)),
                  trailing: Icon(
                    isSel ? Icons.radio_button_checked : Icons.radio_button_off,
                    color: isSel ? Colors.lightBlueAccent : Colors.white38,
                  ),
                  onTap: () {
                    onSelected(s);
                    Navigator.pop(context);
                  },
                );
              }).toList(),
              const SizedBox(height: 6),
            ],
          ),
        ),
      ),
    );
  }

  String _label(OffreStatut? s) {
    if (s == null) return 'Tout';
    switch (s) {
      case OffreStatut.PUBLIEE:
        return 'Publiées';
      case OffreStatut.BROUILLON:
        return 'Brouillons';
      case OffreStatut.CLOTUREE:
        return 'Clôturées';
      case OffreStatut.ARCHIVEE:
        return 'Archivées';
    }
  }
}
