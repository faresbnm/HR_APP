import 'package:flutter/material.dart';

import '../../../core/auth_storage.dart';
import '../../../core/candidatures_api.dart';
import '../../../models/candidature.dart';
import '../../../models/offre.dart';
import '../../../models/utilisateur.dart';

import '../../common/widgets/admin_update_status_sheet.dart';
import 'admin_candidate_detail_screen.dart';
import 'admin_contract_detail_screen.dart';

import 'admin_kanban_board.dart';
import 'admin_pipeline_filters_sheet.dart';

class AdminPipelineScreen extends StatefulWidget {
  const AdminPipelineScreen({super.key});

  @override
  State<AdminPipelineScreen> createState() => _AdminPipelineScreenState();
}

class _AdminPipelineScreenState extends State<AdminPipelineScreen> {
  static const _bg = Color(0xFF0B141B);

  final _searchCtrl = TextEditingController();
  _PipeFilter _scope = _PipeFilter.all;

  AdminPipelineFilters _filters = const AdminPipelineFilters();

  bool _loading = true;
  String? _error;

  List<Candidature> _all = const [];
  final Map<String, Utilisateur> _userCache = {};
  final Map<String, Offre> _offerCache = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      setState(() {
        _loading = true;
        _error = null;
      });

      final list = await CandidaturesApi.instance.listAll();

      _userCache.clear();
      _offerCache.clear();

      for (final c in list) {
        // user cache (on utilise les champs déjà fournis par l'API candidatures)
        _userCache.putIfAbsent(c.candidatId, () => _userFromCandidature(c));

        final offer = c.offer;
        if (offer != null) {
          final key = offer.id.isNotEmpty ? offer.id : c.offreId;
          if (key.isNotEmpty) _offerCache[key] = offer;
        }
      }

      if (!mounted) return;
      setState(() {
        _all = list;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.toString();
      });
    }
  }

  Utilisateur _userFromCandidature(Candidature c) {
    final full = (c.userFullName ?? '').trim();
    String prenom = 'Candidat';
    String nom = '';

    if (full.isNotEmpty) {
      final parts = full.split(RegExp(r'\s+')).where((e) => e.trim().isNotEmpty).toList();
      if (parts.isNotEmpty) {
        prenom = parts.first;
        nom = parts.length > 1 ? parts.sublist(1).join(' ') : '';
      }
    }

    return Utilisateur(
      id: c.candidatId,
      nom: nom,
      prenom: prenom,
      email: (c.userEmail ?? '').trim(),
      role: UserRole.CANDIDAT,
      age: 0,
      telephone: c.userPhone,
    );
  }

  Future<void> _openAdvancedFilters() async {
    final res = await showModalBottomSheet<AdminPipelineFilters>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AdminPipelineFiltersSheet(initial: _filters),
    );

    if (res != null && mounted) {
      setState(() => _filters = res);
    }
  }

  Future<void> _openStatusSheet(Candidature c, Utilisateur? u, Offre? o) async {
    final updated = await showModalBottomSheet<Candidature>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AdminUpdateStatusSheet(
        candidature: c,
        candidate: u,
        offer: o,
      ),
    );

    if (updated != null && mounted) {
      _replaceCandidature(updated);
    }
  }

  void _openDetails(Candidature c) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AdminCandidateDetailScreen(
          args: AdminCandidateDetailArgs(candidatureId: c.id),
        ),
      ),
    );
  }

  Future<void> _openContract(Candidature c) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => AdminContractDetailScreen(candidatureId: c.id),
      ),
    );
    if (changed == true && mounted) {
      // le contrat est encore mock dans ton projet, on recharge juste pour rester cohérent
      await _load();
    }
  }

  void _replaceCandidature(Candidature updated) {
    final next = _all.map((c) => c.id == updated.id ? updated : c).toList();

    // recache user/offer si besoin
    _userCache[updated.candidatId] = _userFromCandidature(updated);
    if (updated.offer != null) {
      final key = updated.offer!.id.isNotEmpty ? updated.offer!.id : updated.offreId;
      if (key.isNotEmpty) _offerCache[key] = updated.offer!;
    }

    setState(() => _all = next);
  }

  void _moveToLane(Candidature c, CandidatureStatut targetStage) {
    if (c.normalizedStage() == targetStage) return;
    _doMove(c, targetStage);
  }

  Future<void> _doMove(Candidature c, CandidatureStatut targetStage) async {
    try {
      final updated = await CandidaturesApi.instance.updateStatus(
        candidatureId: c.id,
        statut: targetStage,
      );
      if (!mounted) return;
      _replaceCandidature(updated);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }
  }

  DateTime _endOfDay(DateTime d) =>
      DateTime(d.year, d.month, d.day, 23, 59, 59);

  bool get _isManager => AuthStorage.currentUser?.role == UserRole.MANAGER;

  String get _managerDepartmentId =>
      (AuthStorage.currentUser?.departmentId ?? '').trim();

  bool _matchGlobalFilters(Candidature c, Utilisateur? u, Offre? o) {
    if (_isManager) {
      final depId = _managerDepartmentId;
      final offerDepId = (o?.departmentId?.toString() ?? '').trim();
      if (depId.isEmpty || offerDepId != depId) return false;
    }

    // 1) département
    if (_filters.department != null && _filters.department!.trim().isNotEmpty) {
      final dept = (o?.department ?? c.departement ?? '').trim();
      if (dept != _filters.department) return false;
    }

    // 2) recruteur (utilise les infos de l'offre)
    if (_filters.recruiterId != null && _filters.recruiterId!.trim().isNotEmpty) {
      final rid = (o?.recruiterId ?? '').trim();
      if (rid != _filters.recruiterId) return false;
    }

    // 3) date range (appliedAt)
    if (_filters.appliedRange != null) {
      final r = _filters.appliedRange!;
      if (c.appliedAt.isBefore(r.start)) return false;
      if (c.appliedAt.isAfter(_endOfDay(r.end))) return false;
    }

    // 4) search texte (candidat + offre)
    final q = _searchCtrl.text.trim().toLowerCase();
    if (q.isNotEmpty) {
      final hay = [
        u?.prenom ?? c.userFullName ?? '',
        u?.nom ?? '',
        c.userEmail ?? '',
        o?.titre ?? '',
        o?.entreprise ?? '',
        o?.lieu ?? '',
        o == null ? '' : o.typeContrat.toString().split('.').last,
        o == null ? '' : o.modeTravail.toString().split('.').last,
      ].join(' ').toLowerCase();

      if (!hay.contains(q)) return false;
    }

    return true;
  }

  List<KanbanLane> _lanesForScope(_PipeFilter scope) {
    final lanes = <KanbanLane>[];

    final showNew = scope == _PipeFilter.all || scope == _PipeFilter.newOnes;
    final showInterviews = scope == _PipeFilter.all || scope == _PipeFilter.interviews;
    final showOffers = scope == _PipeFilter.all || scope == _PipeFilter.offers;
    final showRefused = scope == _PipeFilter.all || scope == _PipeFilter.refused;

    if (showNew) {
      lanes.addAll(const [
        KanbanLane(stage: CandidatureStatut.ENVOYEE, title: 'Candidature envoyée'),
        KanbanLane(stage: CandidatureStatut.QUALIFICATION_INTERNE, title: 'Qualification (interne)'),
      ]);
    }

    if (showInterviews) {
      lanes.addAll(const [
        KanbanLane(stage: CandidatureStatut.FIRST_INTERVIEW, title: 'First interview'),
        KanbanLane(stage: CandidatureStatut.SECOND_INTERVIEW, title: 'Second interview'),
      ]);
    }

    if (showOffers) {
      lanes.addAll(const [
        KanbanLane(stage: CandidatureStatut.CONTRACT_PROPOSAL, title: 'Contract proposal'),
        KanbanLane(stage: CandidatureStatut.CONTRACT_SIGNED, title: 'Contract signed'),
      ]);
    }

    if (showRefused) {
      lanes.add(const KanbanLane(stage: CandidatureStatut.REFUSEE, title: 'Refused'));
    }

    return lanes;
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        backgroundColor: _bg,
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (_error != null) {
      return Scaffold(
        backgroundColor: _bg,
        appBar: AppBar(
          backgroundColor: _bg,
          title: const Text('Gestion des Candidatures', style: TextStyle(fontWeight: FontWeight.w900)),
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.error_outline, size: 34, color: Colors.redAccent),
                const SizedBox(height: 10),
                Text(
                  'Erreur chargement pipeline\n$_error',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white70),
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: _load,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Réessayer'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    Utilisateur? userOf(String id) => _userCache[id];
    Offre? offerOf(String id) => _offerCache[id];

    final filteredAll = _all.where((c) {
      final u = userOf(c.candidatId);
      final o = offerOf(c.offreId) ?? c.offer;
      return _matchGlobalFilters(c, u, o);
    }).toList();

    // lanes selon scope
    final lanes = _lanesForScope(_scope);

    // items par colonne
    final itemsByLane = <CandidatureStatut, List<Candidature>>{};
    for (final lane in lanes) {
      final list = filteredAll.where((c) => c.normalizedStage() == lane.stage).toList()
        ..sort((a, b) => b.appliedAt.compareTo(a.appliedAt));
      itemsByLane[lane.stage] = list;
    }

    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        title: const Text(
          'Gestion des Candidatures',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
        actions: [
          IconButton(
            tooltip: 'Rafraîchir',
            onPressed: _load,
            icon: const Icon(Icons.refresh),
          ),
          IconButton(
            tooltip: 'Filtres avancés',
            onPressed: _openAdvancedFilters,
            icon: const Icon(Icons.tune),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
            child: _searchBar(),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: _scopeRow(filteredAll),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
              child: AdminKanbanBoard(
                lanes: lanes,
                itemsByLane: itemsByLane,
                getUser: (id) => userOf(id),
                getOffer: (id) => offerOf(id),
                onOpenDetails: _openDetails,
                onOpenStatus: (c, u, o) => _openStatusSheet(c, u, o),
                onOpenContract: _openContract,
                onMoveToLane: _moveToLane,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _searchBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.white10,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white12),
      ),
      child: Row(
        children: [
          const Icon(Icons.search, color: Colors.white54),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: _searchCtrl,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                hintText: 'Rechercher une candidature (candidat, poste, entreprise)...',
                border: InputBorder.none,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _scopeRow(List<Candidature> base) {
    int countFor(_PipeFilter f) {
      bool inScope(CandidatureStatut st) {
        switch (f) {
          case _PipeFilter.all:
            return true;
          case _PipeFilter.newOnes:
            return st == CandidatureStatut.ENVOYEE || st == CandidatureStatut.QUALIFICATION_INTERNE;
          case _PipeFilter.interviews:
            return st == CandidatureStatut.FIRST_INTERVIEW || st == CandidatureStatut.SECOND_INTERVIEW;
          case _PipeFilter.offers:
            return st == CandidatureStatut.CONTRACT_PROPOSAL || st == CandidatureStatut.CONTRACT_SIGNED;
          case _PipeFilter.refused:
            return st == CandidatureStatut.REFUSEE;
        }
      }

      return base.where((c) => inScope(c.normalizedStage())).length;
    }

    final items = <_PipeFilter>[
      _PipeFilter.all,
      _PipeFilter.newOnes,
      _PipeFilter.interviews,
      _PipeFilter.offers,
      _PipeFilter.refused,
    ];

    String label(_PipeFilter f) {
      switch (f) {
        case _PipeFilter.all:
          return 'Tous';
        case _PipeFilter.newOnes:
          return 'Nouveaux';
        case _PipeFilter.interviews:
          return 'Entretiens';
        case _PipeFilter.offers:
          return 'Offre / Contrat';
        case _PipeFilter.refused:
          return 'Refusés';
      }
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: items.map((f) {
          final selected = _scope == f;
          final text = '${label(f)} (${countFor(f)})';
          return Padding(
            padding: const EdgeInsets.only(right: 10),
            child: ChoiceChip(
              selected: selected,
              label: Text(text, style: const TextStyle(fontWeight: FontWeight.w800)),
              onSelected: (_) => setState(() => _scope = f),
            ),
          );
        }).toList(),
      ),
    );
  }
}

enum _PipeFilter { all, newOnes, interviews, offers, refused }
