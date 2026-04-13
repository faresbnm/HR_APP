import 'package:flutter/material.dart';

import '../../../../core/candidatures_api.dart';
import '../../../../models/candidature.dart';
import '../../../../models/utilisateur.dart';
import '../../../../models/offre.dart';

class AdminUpdateStatusSheet extends StatefulWidget {
  final Candidature candidature;
  final Utilisateur? candidate;
  final Offre? offer;

  const AdminUpdateStatusSheet({
    super.key,
    required this.candidature,
    required this.candidate,
    required this.offer,
  });

  @override
  State<AdminUpdateStatusSheet> createState() => _AdminUpdateStatusSheetState();
}

class _AdminUpdateStatusSheetState extends State<AdminUpdateStatusSheet> {
  static const _bg = Color(0xFF0B141B);
  static const _card = Color(0xFF101F2A);

  late CandidatureStatut _selected;
  bool _saving = false;

  final _stages = const <_StageItem>[
    _StageItem(CandidatureStatut.ENVOYEE, 'Candidature envoyée', 'Dossier reçu, en attente de revue.'),
    _StageItem(CandidatureStatut.QUALIFICATION_INTERNE, 'Qualification (Interne)', 'Évaluation initiale par l’équipe RH.'),
    _StageItem(CandidatureStatut.FIRST_INTERVIEW, 'First Interview', 'Premier entretien découverte & fit.'),
    _StageItem(CandidatureStatut.SECOND_INTERVIEW, 'Second Interview', 'Entretien approfondi (tech/management).'),
    _StageItem(CandidatureStatut.CONTRACT_PROPOSAL, 'Contract Proposal', 'Offre formelle envoyée au candidat.'),
    _StageItem(CandidatureStatut.CONTRACT_SIGNED, 'Contract Signed', 'Contrat validé et signé.'),
    _StageItem(CandidatureStatut.REFUSEE, 'Refused', 'Candidature refusée.'),
  ];

  @override
  void initState() {
    super.initState();
    _selected = widget.candidature.normalizedStage();
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.candidate;
    final backendName = (widget.candidature.userFullName ?? '').trim();
    final name = backendName.isNotEmpty
        ? backendName
        : '${user?.prenom ?? 'Candidat'} ${user?.nom ?? ''}'.trim();
    final title = widget.offer?.titre ?? 'Offre';

    return SafeArea(
      child: Container(
        height: MediaQuery.of(context).size.height * 0.92,
        decoration: const BoxDecoration(
          color: _bg,
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        ),
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 44,
              height: 5,
              decoration: BoxDecoration(
                color: Colors.white12,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
            const SizedBox(height: 14),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Statut du candidat',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: Container(
                decoration: BoxDecoration(
                  color: _card,
                  borderRadius: BorderRadius.circular(18),
                ),
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    CircleAvatar(radius: 18, child: Text(_initials(name))),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(name, style: const TextStyle(fontWeight: FontWeight.w700)),
                          const SizedBox(height: 2),
                          Text(title, style: const TextStyle(color: Colors.white60, fontSize: 12)),
                        ],
                      ),
                    ),
                    _pill('ACTUEL', Colors.white12),
                    const SizedBox(width: 8),
                    _pill(_label(_selected), Colors.white12),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 6),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Changer le statut',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
              ),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 6, 16, 10),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Sélectionnez la nouvelle étape du processus de recrutement.',
                  style: TextStyle(color: Colors.white60),
                ),
              ),
            ),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
                itemCount: _stages.length,
                itemBuilder: (context, i) {
                  final s = _stages[i];
                  final selected = _selected == s.stage;
                  return _stageTile(
                    title: s.title,
                    subtitle: s.subtitle,
                    selected: selected,
                    onTap: () => setState(() => _selected = s.stage),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _saving
                      ? null
                      : () async {
                          setState(() => _saving = true);
                          try {
                            final updated = await CandidaturesApi.instance.updateStatus(
                              candidatureId: widget.candidature.id,
                              statut: _selected,
                            );
                            if (!mounted) return;
                            Navigator.pop(context, updated);
                          } catch (e) {
                            if (!mounted) return;
                            setState(() => _saving = false);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(e.toString())),
                            );
                          }
                        },
                  child: Text(_saving ? 'Sauvegarde...' : 'Mettre à jour'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _stageTile({
    required String title,
    required String subtitle,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: selected ? Colors.white24 : Colors.transparent),
      ),
      child: ListTile(
        onTap: onTap,
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text(subtitle, style: const TextStyle(color: Colors.white60)),
        trailing: Icon(
          selected ? Icons.radio_button_checked : Icons.radio_button_off,
          color: selected ? Colors.lightBlueAccent : Colors.white38,
        ),
      ),
    );
  }

  Widget _pill(String text, Color border) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: border),
      ),
      child: Text(text, style: const TextStyle(fontSize: 11)),
    );
  }

  String _label(CandidatureStatut s) {
    switch (s) {
      case CandidatureStatut.ENVOYEE:
        return 'Envoyée';
      case CandidatureStatut.QUALIFICATION_INTERNE:
        return 'Qualification';
      case CandidatureStatut.FIRST_INTERVIEW:
        return '1er entretien';
      case CandidatureStatut.SECOND_INTERVIEW:
        return '2e entretien';
      case CandidatureStatut.CONTRACT_PROPOSAL:
        return 'Offre';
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

class _StageItem {
  final CandidatureStatut stage;
  final String title;
  final String subtitle;
  const _StageItem(this.stage, this.title, this.subtitle);
}
