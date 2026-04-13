import 'package:flutter/material.dart';

import '../../../core/api_client.dart';
import '../../../core/auth_storage.dart';
import '../../../models/offre.dart';
import '../../../models/utilisateur.dart';
import 'admin_offer_detail.dart';

class AdminOffersScreen extends StatefulWidget {
  const AdminOffersScreen({super.key});

  @override
  State<AdminOffersScreen> createState() => _AdminOffersScreenState();
}

class _AdminOffersScreenState extends State<AdminOffersScreen> {
  static const _bg = Color(0xFF0B141B);
  static const _card = Color(0xFF101F2A);
  static const _muted = Color(0xFF7D8A97);

  late List<Offre> _offers;

  @override
  void initState() {
    super.initState();
    _offers = ApiClient.getOffers();
  }

  void _reload() => setState(() => _offers = ApiClient.getOffers());

  bool get _allowed {
    final r = AuthStorage.currentUser?.role;
    return r == UserRole.ADMIN || r == UserRole.MANAGER;
  }

  String _enumLabel(Object e) => e.toString().split('.').last.replaceAll('_', ' ');

  @override
  Widget build(BuildContext context) {
    if (!_allowed) {
      return const Scaffold(
        body: Center(child: Text('Accès refusé')),
      );
    }

    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        title: const Text('Offres (Admin/Manager)'),
        actions: [
          IconButton(
            tooltip: 'Créer une offre',
            onPressed: () async {
              final created = await Navigator.of(context).push<bool>(
                MaterialPageRoute(builder: (_) => const OfferFormScreen()),
              );
              if (created == true) _reload();
            },
            icon: const Icon(Icons.add),
          ),
        ],
      ),
      body: _offers.isEmpty
          ? const Center(
              child: Text('Aucune offre.', style: TextStyle(color: _muted)),
            )
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
              itemCount: _offers.length,
              itemBuilder: (context, i) {
                final o = _offers[i];

                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: _card,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: Colors.white12),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: InkWell(
                          onTap: () async {
                            final changed = await Navigator.of(context).push<bool>(
                              MaterialPageRoute(builder: (_) => AdminOfferDetailScreen(offer: o)),
                            );
                            if (changed == true) _reload();
                          },
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                o.titre,
                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                '${o.entreprise} • ${o.lieu}',
                                style: const TextStyle(color: _muted, fontWeight: FontWeight.w700),
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  _chip('Statut: ${_enumLabel(o.statut)}'),
                                  _chip('Contrat: ${_enumLabel(o.typeContrat)}'),
                                  _chip('Temps: ${_enumLabel(o.tempsTravail)}'),
                                  if ((o.department ?? '').trim().isNotEmpty) _chip('Dept: ${o.department}'),
                                  if ((o.recruiter ?? '').trim().isNotEmpty) _chip('Recruteur: ${o.recruiter}'),
                                  if (o.openings != null) _chip('Postes: ${o.openings}'),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      PopupMenuButton<String>(
                        icon: const Icon(Icons.more_vert, color: Colors.white70),
                        onSelected: (v) async {
                          if (v == 'edit') {
                            final updated = await Navigator.of(context).push<bool>(
                              MaterialPageRoute(builder: (_) => OfferFormScreen(offer: o)),
                            );
                            if (updated == true) _reload();
                            return;
                          }

                          if (v == 'publish') ApiClient.setOfferStatus(o.id, OffreStatut.PUBLIEE);
                          if (v == 'draft') ApiClient.setOfferStatus(o.id, OffreStatut.BROUILLON);
                          if (v == 'archive') ApiClient.setOfferStatus(o.id, OffreStatut.ARCHIVEE);

                          if (v == 'delete') {
                            final ok = await _confirmDelete(context, o.titre);
                            if (!ok) return;
                            ApiClient.deleteOffer(o.id);
                          }

                          _reload();
                        },
                        itemBuilder: (_) => const [
                          PopupMenuItem(value: 'edit', child: Text('Modifier')),
                          PopupMenuDivider(),
                          PopupMenuItem(value: 'publish', child: Text('Publier')),
                          PopupMenuItem(value: 'draft', child: Text('Mettre en brouillon')),
                          PopupMenuItem(value: 'archive', child: Text('Archiver')),
                          PopupMenuDivider(),
                          PopupMenuItem(value: 'delete', child: Text('Supprimer')),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }

  Widget _chip(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white10,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white12),
      ),
      child: Text(
        text,
        style: const TextStyle(color: Color(0xFFB9C2CC), fontWeight: FontWeight.w800, fontSize: 11),
      ),
    );
  }

  static Future<bool> _confirmDelete(BuildContext context, String title) async {
    final res = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Supprimer ?'),
        content: Text('Supprimer l’offre “$title” ?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Annuler')),
          ElevatedButton(onPressed: () => Navigator.pop(context, true), child: const Text('Supprimer')),
        ],
      ),
    );
    return res == true;
  }
}

class OfferFormScreen extends StatefulWidget {
  final Offre? offer;
  const OfferFormScreen({super.key, this.offer});

  @override
  State<OfferFormScreen> createState() => _OfferFormScreenState();
}

class _OfferFormScreenState extends State<OfferFormScreen> {
  static const _bg = Color(0xFF0B141B);
  static const _card = Color(0xFF101F2A);
  static const _muted = Color(0xFF7D8A97);
  static const _accent = Color(0xFF1FB6FF);

  late final bool _isEdit;

  late final TextEditingController _titreCtrl;
  late final TextEditingController _descCtrl;
  late final TextEditingController _lieuCtrl;
  late final TextEditingController _categorieCtrl;
  late final TextEditingController _competencesCtrl; // "React, SQL, Docker"
  late final TextEditingController _salaireMinCtrl;
  late final TextEditingController _salaireMaxCtrl;

  // internes
  late final TextEditingController _departmentCtrl;
  late final TextEditingController _recruiterCtrl;
  late final TextEditingController _interviewersCtrl; // "a@b.com, c@d.com"
  late final TextEditingController _companySizeCtrl;
  late final TextEditingController _openingsCtrl;
  late final TextEditingController _internalNotesCtrl;

  ModeTravail _modeTravail = ModeTravail.HYBRIDE;
  TypeContrat _typeContrat = TypeContrat.CDI;
  TempsTravail _tempsTravail = TempsTravail.TEMPS_PLEIN;
  OffreStatut _statut = OffreStatut.BROUILLON;

  @override
  void initState() {
    super.initState();
    _isEdit = widget.offer != null;

    final o = widget.offer;

    _titreCtrl = TextEditingController(text: o?.titre ?? '');
    _descCtrl = TextEditingController(text: o?.description ?? '');
    _lieuCtrl = TextEditingController(text: o?.lieu ?? '');
    _categorieCtrl = TextEditingController(text: o?.categorie ?? 'Tech');
    _competencesCtrl = TextEditingController(text: (o?.competences ?? const []).join(', '));
    _salaireMinCtrl = TextEditingController(text: o == null ? '' : '${o.salaireMinK}');
    _salaireMaxCtrl = TextEditingController(text: o == null ? '' : '${o.salaireMaxK}');

    _departmentCtrl = TextEditingController(text: o?.department ?? '');
    _recruiterCtrl = TextEditingController(text: o?.recruiter ?? '');
    _interviewersCtrl = TextEditingController(text: (o?.interviewers ?? const []).join(', '));
    _companySizeCtrl = TextEditingController(text: o?.companySize ?? '');
    _openingsCtrl = TextEditingController(text: (o?.openings == null) ? '' : '${o?.openings}');
    _internalNotesCtrl = TextEditingController(text: o?.internalNotes ?? '');

    _modeTravail = o?.modeTravail ?? ModeTravail.HYBRIDE;
    _typeContrat = o?.typeContrat ?? TypeContrat.CDI;
    _tempsTravail = o?.tempsTravail ?? TempsTravail.TEMPS_PLEIN;
    _statut = o?.statut ?? OffreStatut.BROUILLON;
  }

  @override
  void dispose() {
    _titreCtrl.dispose();
    _descCtrl.dispose();
    _lieuCtrl.dispose();
    _categorieCtrl.dispose();
    _competencesCtrl.dispose();
    _salaireMinCtrl.dispose();
    _salaireMaxCtrl.dispose();

    _departmentCtrl.dispose();
    _recruiterCtrl.dispose();
    _interviewersCtrl.dispose();
    _companySizeCtrl.dispose();
    _openingsCtrl.dispose();
    _internalNotesCtrl.dispose();
    super.dispose();
  }

  String _enumLabel(Object e) => e.toString().split('.').last.replaceAll('_', ' ');

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        title: Text(_isEdit ? 'Modifier une offre' : 'Créer une offre'),
        actions: [
          TextButton(
            onPressed: _save,
            child: const Text('Enregistrer', style: TextStyle(color: _accent, fontWeight: FontWeight.w900)),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
        children: [
          _section('Champs obligatoires', [
            _tf(_titreCtrl, 'Titre'),
            _tf(_descCtrl, 'Description', maxLines: 4),
            _tf(_lieuCtrl, 'Lieu'),
            const SizedBox(height: 10),
            _dropdown<ModeTravail>(
              label: 'Mode de travail',
              value: _modeTravail,
              values: ModeTravail.values,
              itemLabel: (v) => _enumLabel(v),
              onChanged: (v) => setState(() => _modeTravail = v),
            ),
            const SizedBox(height: 10),
            _dropdown<TypeContrat>(
              label: 'Type de contrat',
              value: _typeContrat,
              values: TypeContrat.values,
              itemLabel: (v) => _enumLabel(v),
              onChanged: (v) => setState(() => _typeContrat = v),
            ),
            const SizedBox(height: 10),
            _dropdown<TempsTravail>(
              label: 'Temps de travail',
              value: _tempsTravail,
              values: TempsTravail.values,
              itemLabel: (v) => _enumLabel(v),
              onChanged: (v) => setState(() => _tempsTravail = v),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: _tf(_salaireMinCtrl, 'Salaire min (k€)', keyboardType: TextInputType.number)),
                const SizedBox(width: 10),
                Expanded(child: _tf(_salaireMaxCtrl, 'Salaire max (k€)', keyboardType: TextInputType.number)),
              ],
            ),
            const SizedBox(height: 10),
            _tf(_competencesCtrl, 'Compétences (ex: React, SQL, Docker)'),
            const SizedBox(height: 10),
            _tf(_categorieCtrl, 'Catégorie (Tech/Design/Marketing...)'),
          ]),
          const SizedBox(height: 14),
          _section('Champs internes (Admin/Manager)', [
            _tf(_departmentCtrl, 'Département'),
            const SizedBox(height: 10),
            _tf(_recruiterCtrl, 'Recruteur (email)'),
            const SizedBox(height: 10),
            _tf(_interviewersCtrl, 'Interviewers (emails séparés par virgule)'),
            const SizedBox(height: 10),
            _tf(_companySizeCtrl, 'Taille société (ex: 50-200 / 1000+)'),
            const SizedBox(height: 10),
            _tf(_openingsCtrl, 'Nombre de postes', keyboardType: TextInputType.number),
            const SizedBox(height: 10),
            _tf(_internalNotesCtrl, 'Notes internes', maxLines: 3),
            const SizedBox(height: 10),
            _dropdown<OffreStatut>(
              label: 'Statut',
              value: _statut,
              values: OffreStatut.values,
              itemLabel: (v) => _enumLabel(v),
              onChanged: (v) => setState(() => _statut = v),
            ),
          ]),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white10,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white12),
            ),
            child: const Text(
              "Note: datePublication est gérée automatiquement dans le modèle. Plus tard, tu peux la mettre à jour seulement quand tu passes en PUBLIEE.",
              style: TextStyle(color: _muted, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  Widget _section(String title, List<Widget> children) {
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
          Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900)),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }

  Widget _tf(
    TextEditingController c,
    String label, {
    int maxLines = 1,
    TextInputType? keyboardType,
  }) {
    return TextField(
      controller: c,
      maxLines: maxLines,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Colors.white70),
        filled: true,
        fillColor: Colors.white10,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
      ),
      style: const TextStyle(color: Colors.white),
    );
  }

  Widget _dropdown<T>({
    required String label,
    required T value,
    required List<T> values,
    required String Function(T) itemLabel,
    required void Function(T v) onChanged,
  }) {
    return DropdownButtonFormField<T>(
      value: value,
      items: values
          .map(
            (v) => DropdownMenuItem<T>(
              value: v,
              child: Text(itemLabel(v)),
            ),
          )
          .toList(),
      onChanged: (v) {
        if (v == null) return;
        onChanged(v);
      },
      dropdownColor: const Color(0xFF101F2A),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Colors.white70),
        filled: true,
        fillColor: Colors.white10,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
      ),
      style: const TextStyle(color: Colors.white),
    );
  }

  void _save() {
    final titre = _titreCtrl.text.trim();
    final desc = _descCtrl.text.trim();
    final lieu = _lieuCtrl.text.trim();

    if (titre.isEmpty || desc.isEmpty || lieu.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Titre, description et lieu sont obligatoires.')),
      );
      return;
    }

    final salaireMin = int.tryParse(_salaireMinCtrl.text.trim()) ?? 0;
    final salaireMax = int.tryParse(_salaireMaxCtrl.text.trim()) ?? 0;

    final comps = _competencesCtrl.text
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    final interviewers = _interviewersCtrl.text
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    final openings = int.tryParse(_openingsCtrl.text.trim());

    if (_isEdit) {
      final old = widget.offer!;
      final updated = old.copyWith(
        titre: titre,
        description: desc,
        lieu: lieu,
        modeTravail: _modeTravail,
        typeContrat: _typeContrat,
        tempsTravail: _tempsTravail,
        salaireMinK: salaireMin,
        salaireMaxK: salaireMax,
        competences: comps,
        categorie: _categorieCtrl.text.trim().isEmpty ? 'Tech' : _categorieCtrl.text.trim(),
        statut: _statut,
        department: _departmentCtrl.text.trim().isEmpty ? null : _departmentCtrl.text.trim(),
        recruiter: _recruiterCtrl.text.trim().isEmpty ? null : _recruiterCtrl.text.trim(),
        interviewers: interviewers,
        companySize: _companySizeCtrl.text.trim().isEmpty ? null : _companySizeCtrl.text.trim(),
        openings: openings,
        internalNotes: _internalNotesCtrl.text.trim().isEmpty ? null : _internalNotesCtrl.text.trim(),
      );

      ApiClient.updateOffer(updated);
      Navigator.pop(context, true);
      return;
    }

    final newId = 'o${DateTime.now().millisecondsSinceEpoch}';
    final offer = Offre(
      id: newId,
      titre: titre,
      description: desc,
      lieu: lieu,
      modeTravail: _modeTravail,
      competences: comps,
      statut: _statut,
      categorie: _categorieCtrl.text.trim().isEmpty ? 'Tech' : _categorieCtrl.text.trim(),
      typeContrat: _typeContrat,
      tempsTravail: _tempsTravail,
      salaireMinK: salaireMin,
      salaireMaxK: salaireMax,
      department: _departmentCtrl.text.trim().isEmpty ? null : _departmentCtrl.text.trim(),
      recruiter: _recruiterCtrl.text.trim().isEmpty ? null : _recruiterCtrl.text.trim(),
      interviewers: interviewers,
      companySize: _companySizeCtrl.text.trim().isEmpty ? null : _companySizeCtrl.text.trim(),
      openings: openings,
      internalNotes: _internalNotesCtrl.text.trim().isEmpty ? null : _internalNotesCtrl.text.trim(),
    );

    ApiClient.addOffer(offer);
    Navigator.pop(context, true);
  }
}
