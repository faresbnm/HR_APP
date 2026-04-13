import 'package:flutter/material.dart';
import 'package:dio/dio.dart';

import '../../../core/auth_storage.dart';
import '../../../core/http_client.dart';
import '../../../models/offre.dart';
import '../../../models/utilisateur.dart';

import '../../common/widgets/admin_offer_card.dart';
import '../../common/widgets/admin_status_filter_sheet.dart';
import 'admin_offer_form_screen.dart';
import '../../../main.dart';

// NOUVEAU
import 'admin_offer_candidates_screen.dart';

class AdminOffersScreen extends StatefulWidget {
  const AdminOffersScreen({super.key});

  @override
  State<AdminOffersScreen> createState() => _AdminOffersScreenState();
}

class _AdminOffersScreenState extends State<AdminOffersScreen> with RouteAware {
  static const _bg = Color(0xFF0B141B);

  final _searchCtrl = TextEditingController();
  OffreStatut? _statusFilter; // null = Tout

  bool _loading = true;
  Object? _error;
  List<Offre> _offers = <Offre>[];

  bool get _allowed {
    final r = AuthStorage.currentUser?.role;
    return r == UserRole.ADMIN || r == UserRole.MANAGER;
  }

  bool get _isManager => AuthStorage.currentUser?.role == UserRole.MANAGER;

  String get _managerDepartmentId =>
      (AuthStorage.currentUser?.departmentId ?? '').trim();

  @override
  void initState() {
    super.initState();
    _loadOffers();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route is PageRoute) {
      routeObserver.subscribe(this, route);
    }
  }

  @override
  void didPopNext() {
    // appelé quand on revient sur cet écran (après avoir pop un autre écran)
    _loadOffers();
  }

  @override
  void dispose() {
    routeObserver.unsubscribe(this);
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<List<Offre>> _fetchOffers() async {
    final dio = HttpClient.instance.dio;
    final res = await dio.get('/api/offers/');
    final data = res.data;
    if (data is List) {
      return data
          .map((e) => Offre.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    }
    return <Offre>[];
  }

  Future<void> _loadOffers() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final list = await _fetchOffers();
      if (!mounted) return;
      setState(() {
        _offers = list;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e;
        _loading = false;
      });
    }
  }

  void _openCandidatesForOffer(Offre offer) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AdminOfferCandidatesScreen(offer: offer),
      ),
    );
  }

  List<Offre> _applyFilters(List<Offre> all) {
    final q = _searchCtrl.text.trim().toLowerCase();
    Iterable<Offre> res = all;

    if (_isManager) {
      final depId = _managerDepartmentId;
      if (depId.isEmpty) {
        res = const <Offre>[];
      } else {
        res = res.where((o) => (o.departmentId?.toString() ?? '') == depId);
      }
    }

    if (_statusFilter != null) {
      res = res.where((o) => o.statut == _statusFilter);
    }

    if (q.isNotEmpty) {
      res = res.where((o) {
        final hay = <String>[
          o.titre,
          o.entreprise,
          o.lieu,
          o.categorie,
          ...o.competences,
        ].join(' ').toLowerCase();
        return hay.contains(q);
      });
    }

    final list = res.toList();
    list.sort((a, b) => b.datePublication.compareTo(a.datePublication));
    return list;
  }

  String _chipLabel(OffreStatut? s) {
    if (s == null) return 'Tout';
    switch (s) {
      case OffreStatut.PUBLIEE:
        return 'Publiées';
      case OffreStatut.BROUILLON:
        return 'Brouillons';
      case OffreStatut.ARCHIVEE:
        return 'Archivées';
      case OffreStatut.CLOTUREE:
        return 'Clôturées';
    }
  }

  Future<void> _openFilterSheet() async {
    await showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => AdminStatusFilterSheet(
        selected: _statusFilter,
        onSelected: (v) => setState(() => _statusFilter = v),
      ),
    );
  }

  Future<void> _openCreate() async {
    await Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const AdminOfferFormScreen()));
    if (!mounted) return;
    await _loadOffers();
  }

  Future<void> _openEdit(Offre offer) async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => AdminOfferFormScreen(offer: offer)),
    );
    if (!mounted) return;
    await _loadOffers();
  }

  String _statutToApiValue(OffreStatut s) {
    // Envoie exactement le nom de l'enum (ex: "PUBLIEE") comme ton code actuel.
    // Si ton backend attend autre chose (ex: "published"), dis-moi et je te donne le mapping.
    return s.toString().split('.').last;
  }

  String _dioPrettyError(Object e) {
    if (e is DioException) {
      final code = e.response?.statusCode;
      final data = e.response?.data;
      return 'HTTP $code - $data';
    }
    return e.toString();
  }

  Future<void> _deleteOffer(Offre offer) async {
    final dio = HttpClient.instance.dio;

    // 1) DELETE côté serveur
    await dio.delete('/api/offers/${offer.id}/');

    // 2) Mise à jour UI immédiate (sans attendre un reload)
    if (!mounted) return;
    setState(() {
      _offers.removeWhere((o) => o.id == offer.id);
    });
  }

  Future<void> _confirmDelete(Offre offer) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Supprimer ?'),
        content: Text('Supprimer l’offre "${offer.titre}" ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );

    if (ok != true) return;

    try {
      await _deleteOffer(offer);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Offre supprimée')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Suppression impossible: ${_dioPrettyError(e)}'),
        ),
      );
    }
  }

  Future<void> _changeStatus(Offre offer, OffreStatut target) async {
    final dio = HttpClient.instance.dio;

    // IMPORTANT:
    // - PATCH (partiel) au lieu de PUT (souvent cause de 400 si champs requis manquants)
    // - clé "statut" comme dans ton code
    await dio.patch(
      '/api/offers/${offer.id}/',
      data: {'statut': _statutToApiValue(target)},
    );

    // Mise à jour UI immédiate
    if (!mounted) return;
    setState(() {
      final idx = _offers.indexWhere((o) => o.id == offer.id);
      if (idx != -1) {
        _offers[idx] = _offers[idx].copyWith(statut: target);
      }
    });
  }

  Future<void> _openStatusMenu(Offre offer) async {
    final selected = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) {
        return SafeArea(
          child: Container(
            margin: const EdgeInsets.all(12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFF101F2A),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.white12),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _actionTile('Publier', () => Navigator.pop(context, 'publish')),
                _actionTile(
                  'Mettre en brouillon',
                  () => Navigator.pop(context, 'draft'),
                ),
                _actionTile('Clôturer', () => Navigator.pop(context, 'close')),
                _actionTile(
                  'Archiver',
                  () => Navigator.pop(context, 'archive'),
                ),
                const SizedBox(height: 6),
              ],
            ),
          ),
        );
      },
    );

    if (selected == null) return;

    OffreStatut? target;
    if (selected == 'publish') target = OffreStatut.PUBLIEE;
    if (selected == 'draft') target = OffreStatut.BROUILLON;
    if (selected == 'close') target = OffreStatut.CLOTUREE;
    if (selected == 'archive') target = OffreStatut.ARCHIVEE;

    if (target == null) return;

    try {
      await _changeStatus(offer, target);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Statut modifié')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Changement de statut impossible: ${_dioPrettyError(e)}',
          ),
        ),
      );
    }
  }

  Widget _actionTile(String label, VoidCallback onTap) {
    return ListTile(
      title: Text(label, style: const TextStyle(fontWeight: FontWeight.w800)),
      onTap: onTap,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_allowed) {
      return const Scaffold(body: Center(child: Text('Accès refusé')));
    }

    final filtered = _applyFilters(_offers);

    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        title: const Text(
          'Gestion des Offres',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
        actions: [
          IconButton(
            tooltip: 'Filtrer',
            onPressed: _openFilterSheet,
            icon: const Icon(Icons.tune),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'fab_admin_offers',
        onPressed: _openCreate,
        child: const Icon(Icons.add),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : (_error != null)
          ? RefreshIndicator(
              onRefresh: _loadOffers,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 24),
                children: [
                  const SizedBox(height: 30),
                  const Center(child: Text('Erreur chargement offres')),
                  const SizedBox(height: 10),
                  Center(
                    child: Text(
                      _dioPrettyError(_error!),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ),
            )
          : RefreshIndicator(
              onRefresh: _loadOffers,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 24),
                children: [
                  _searchBar(),
                  const SizedBox(height: 12),
                  _chipsRow(_offers),
                  const SizedBox(height: 12),
                  ...filtered.map((o) {
                    final count = o.candidaturesCount;

                    return AdminOfferCard(
                      offer: o,
                      candidatesCount: count,
                      onTap: () => _openEdit(o),
                      onEdit: () => _openEdit(o),
                      onDelete: () => _confirmDelete(o),
                      onChangeStatus: () => _openStatusMenu(o),
                      onOpenCandidates: () => _openCandidatesForOffer(o),
                    );
                  }),
                  if (filtered.isEmpty)
                    const Padding(
                      padding: EdgeInsets.only(top: 24),
                      child: Center(child: Text('Aucune offre')),
                    ),
                ],
              ),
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
                hintText: 'Rechercher une offre...',
                border: InputBorder.none,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _chipsRow(List<Offre> all) {
    final counts = <OffreStatut?, int>{
      null: all.length,
      OffreStatut.PUBLIEE: all
          .where((o) => o.statut == OffreStatut.PUBLIEE)
          .length,
      OffreStatut.BROUILLON: all
          .where((o) => o.statut == OffreStatut.BROUILLON)
          .length,
      OffreStatut.ARCHIVEE: all
          .where((o) => o.statut == OffreStatut.ARCHIVEE)
          .length,
      OffreStatut.CLOTUREE: all
          .where((o) => o.statut == OffreStatut.CLOTUREE)
          .length,
    };

    final items = <OffreStatut?>[
      null,
      OffreStatut.PUBLIEE,
      OffreStatut.BROUILLON,
      OffreStatut.ARCHIVEE,
      OffreStatut.CLOTUREE,
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: items.map((s) {
          final selected = _statusFilter == s;
          final label = '${_chipLabel(s)} (${counts[s] ?? 0})';

          return Padding(
            padding: const EdgeInsets.only(right: 10),
            child: ChoiceChip(
              selected: selected,
              label: Text(
                label,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              onSelected: (_) => setState(() => _statusFilter = s),
            ),
          );
        }).toList(),
      ),
    );
  }
}
