import 'package:flutter/material.dart';

import '../../../core/candidatures_api.dart';
import '../../../models/candidature.dart';
import '../../../models/offre.dart';

import '../../common/widgets/admin_candidate_card.dart';
import '../../common/widgets/admin_update_status_sheet.dart';
import 'admin_candidate_detail_screen.dart';
import 'admin_contract_detail_screen.dart';

class AdminOfferCandidatesScreen extends StatefulWidget {
  final Offre offer;

  const AdminOfferCandidatesScreen({
    super.key,
    required this.offer,
  });

  @override
  State<AdminOfferCandidatesScreen> createState() => _AdminOfferCandidatesScreenState();
}

class _AdminOfferCandidatesScreenState extends State<AdminOfferCandidatesScreen> {
  static const _bg = Color(0xFF0B141B);
  static const _muted = Color(0xFF7D8A97);

  final _searchCtrl = TextEditingController();
  _OfferCandidatesFilter _filter = _OfferCandidatesFilter.all;

  late Future<List<Candidature>> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<List<Candidature>> _load() {
    return CandidaturesApi.instance.listMine(offerId: widget.offer.id);
  }

  void _reload() {
    setState(() {
      _future = _load();
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<Candidature> _filtered(List<Candidature> all) {
    final q = _searchCtrl.text.trim().toLowerCase();
    Iterable<Candidature> res = all;

    res = res.where((c) {
      final st = c.normalizedStage();
      switch (_filter) {
        case _OfferCandidatesFilter.all:
          return true;

        case _OfferCandidatesFilter.newOnes:
          return st == CandidatureStatut.ENVOYEE || st == CandidatureStatut.QUALIFICATION_INTERNE;

        case _OfferCandidatesFilter.interviews:
          return st == CandidatureStatut.FIRST_INTERVIEW || st == CandidatureStatut.SECOND_INTERVIEW;

        case _OfferCandidatesFilter.refused:
          return st == CandidatureStatut.REFUSEE;
      }
    });

    if (q.isNotEmpty) {
      res = res.where((c) {
        final hay = [
          c.userFullName ?? '',
          c.userEmail ?? '',
          widget.offer.titre,
          widget.offer.entreprise,
          widget.offer.lieu,
        ].join(' ').toLowerCase();
        return hay.contains(q);
      });
    }

    final list = res.toList();
    list.sort((a, b) => b.appliedAt.compareTo(a.appliedAt));
    return list;
  }

  int _countFor(List<Candidature> all, _OfferCandidatesFilter f) {
    return all.where((c) {
      final st = c.normalizedStage();
      switch (f) {
        case _OfferCandidatesFilter.all:
          return true;
        case _OfferCandidatesFilter.newOnes:
          return st == CandidatureStatut.ENVOYEE || st == CandidatureStatut.QUALIFICATION_INTERNE;
        case _OfferCandidatesFilter.interviews:
          return st == CandidatureStatut.FIRST_INTERVIEW || st == CandidatureStatut.SECOND_INTERVIEW;
        case _OfferCandidatesFilter.refused:
          return st == CandidatureStatut.REFUSEE;
      }
    }).length;
  }

  String _label(_OfferCandidatesFilter f) {
    switch (f) {
      case _OfferCandidatesFilter.all:
        return 'Tous';
      case _OfferCandidatesFilter.newOnes:
        return 'Nouveaux';
      case _OfferCandidatesFilter.interviews:
        return 'En Entretien';
      case _OfferCandidatesFilter.refused:
        return 'Refusés';
    }
  }

  Future<void> _openStatusSheet(Candidature c) async {
    final updated = await showModalBottomSheet<Candidature>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AdminUpdateStatusSheet(
        candidature: c,
        candidate: null,
        offer: widget.offer,
      ),
    );

    if (updated != null && mounted) {
      _reload();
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        title: Text(
          widget.offer.titre,
          style: const TextStyle(fontWeight: FontWeight.w900),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          IconButton(
            onPressed: _reload,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: FutureBuilder<List<Candidature>>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snap.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  snap.error.toString(),
                  style: const TextStyle(color: _muted),
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          final all = snap.data ?? const <Candidature>[];
          final list = _filtered(all);

          return RefreshIndicator(
            onRefresh: () async => _reload(),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 20),
              children: [
                Text(
                  widget.offer.entreprise,
                  style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 10),
                _searchBar(),
                const SizedBox(height: 12),
                _filtersRow(all),
                const SizedBox(height: 12),
                ...list.map((c) {
                  return AdminCandidateCard(
                    candidature: c,
                    candidate: null,
                    offer: widget.offer,
                    onOpenDetails: () => _openDetails(c),
                    onOpenStatus: () => _openStatusSheet(c),
                    onOpenContract: () async {
                      final changed = await Navigator.push<bool>(
                        context,
                        MaterialPageRoute(
                          builder: (_) => AdminContractDetailScreen(candidatureId: c.id),
                        ),
                      );
                      if (changed == true && mounted) _reload();
                    },
                  );
                }),
                if (list.isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(top: 24),
                    child: Center(child: Text('Aucune candidature', style: TextStyle(color: _muted))),
                  ),
              ],
            ),
          );
        },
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
                hintText: 'Rechercher un candidat...',
                border: InputBorder.none,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _filtersRow(List<Candidature> all) {
    final items = <_OfferCandidatesFilter>[
      _OfferCandidatesFilter.all,
      _OfferCandidatesFilter.newOnes,
      _OfferCandidatesFilter.interviews,
      _OfferCandidatesFilter.refused,
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: items.map((f) {
          final selected = _filter == f;
          final text = '${_label(f)} (${_countFor(all, f)})';
          return Padding(
            padding: const EdgeInsets.only(right: 10),
            child: ChoiceChip(
              selected: selected,
              label: Text(text, style: const TextStyle(fontWeight: FontWeight.w800)),
              onSelected: (_) => setState(() => _filter = f),
            ),
          );
        }).toList(),
      ),
    );
  }
}

enum _OfferCandidatesFilter { all, newOnes, interviews, refused }
