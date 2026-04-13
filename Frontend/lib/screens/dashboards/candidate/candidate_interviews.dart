import 'package:flutter/material.dart';

import '../../../core/api_client.dart';
import '../../../core/candidatures_api.dart';
import '../../../core/interviews_api.dart';
import '../../../models/candidature.dart';
import '../../../models/entretien.dart';
import '../../common/widgets/interview_card.dart';
import 'candidate_interview_detail_screen.dart';

enum _CandidateInterviewTab { upcoming, past, cancelled }

class CandidateInterviewsScreen extends StatefulWidget {
  const CandidateInterviewsScreen({super.key});

  @override
  State<CandidateInterviewsScreen> createState() =>
      _CandidateInterviewsScreenState();
}

class _CandidateInterviewsScreenState extends State<CandidateInterviewsScreen> {
  final _searchCtrl = TextEditingController();
  final Set<EntretienMode> _modeFilter = {};

  _CandidateInterviewTab _tab = _CandidateInterviewTab.upcoming;
  late Future<_CandidateInterviewsData> _future;
  String? _savingInterviewId;

  @override
  void initState() {
    super.initState();
    _future = _loadData();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<_CandidateInterviewsData> _loadData() async {
    final interviews = await InterviewsApi.instance.listMine();
    final candidatures = await CandidaturesApi.instance.listAll();
    final byId = <String, Candidature>{for (final c in candidatures) c.id: c};
    return _CandidateInterviewsData(
      interviews: interviews,
      candidaturesById: byId,
    );
  }

  void _refresh() {
    setState(() {
      _future = _loadData();
    });
  }

  bool _isCancelled(Entretien e) => e.statut == EntretienStatut.ANNULE;

  bool _isPast(Entretien e, DateTime now) {
    if (e.statut == EntretienStatut.ANNULE) return false;
    if (e.statut == EntretienStatut.A_PLANIFIER) return false;
    if (e.statut == EntretienStatut.TERMINE) return true;
    return e.fin.isBefore(now) || e.fin.isAtSameMomentAs(now);
  }

  bool _isUpcoming(Entretien e, DateTime now) {
    if (_isCancelled(e)) return false;
    return !_isPast(e, now);
  }

  bool _matchesSearch(Entretien e, Candidature? c, String q) {
    if (q.isEmpty) return true;
    final hay = [
      c?.userFullName ?? '',
      c?.userEmail ?? '',
      c?.offer?.titre ?? '',
      c?.offer?.entreprise ?? '',
      e.messageInvitation,
      e.lienOuLieu,
    ].join(' ').toLowerCase();
    return hay.contains(q);
  }

  bool _inTab(Entretien e, DateTime now) {
    switch (_tab) {
      case _CandidateInterviewTab.upcoming:
        return _isUpcoming(e, now);
      case _CandidateInterviewTab.past:
        return _isPast(e, now);
      case _CandidateInterviewTab.cancelled:
        return _isCancelled(e);
    }
  }

  List<Entretien> _buildList(
    List<Entretien> all,
    Map<String, Candidature> candidaturesById,
  ) {
    final q = _searchCtrl.text.trim().toLowerCase();
    final now = DateTime.now();

    Iterable<Entretien> res = all.where((e) => _inTab(e, now));

    if (_modeFilter.isNotEmpty) {
      res = res.where((e) => _modeFilter.contains(e.mode));
    }

    if (q.isNotEmpty) {
      res = res.where(
        (e) => _matchesSearch(e, candidaturesById[e.candidatureId], q),
      );
    }

    final list = res.toList();
    if (_tab == _CandidateInterviewTab.upcoming) {
      list.sort((a, b) => a.debut.compareTo(b.debut));
    } else {
      list.sort((a, b) => b.debut.compareTo(a.debut));
    }
    return list;
  }

  @override
  Widget build(BuildContext context) {
    final api = ApiClient.instance;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mes entretiens'),
        actions: [
          IconButton(
            tooltip: 'Filtres',
            onPressed: _openFilters,
            icon: const Icon(Icons.tune),
          ),
          IconButton(
            tooltip: 'Rafraichir',
            onPressed: _refresh,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: FutureBuilder<_CandidateInterviewsData>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return Padding(
              padding: const EdgeInsets.all(16),
              child: Text('Erreur: ${snap.error}'),
            );
          }

          final candidaturesById =
              snap.data?.candidaturesById ?? const <String, Candidature>{};
          final all = snap.data?.interviews ?? <Entretien>[];
          final now = DateTime.now();

          final upcomingCount = all.where((e) => _isUpcoming(e, now)).length;
          final pastCount = all.where((e) => _isPast(e, now)).length;
          final cancelledCount = all.where(_isCancelled).length;

          final list = _buildList(all, candidaturesById);

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _searchBar(),
              const SizedBox(height: 12),
              _tabs(
                upcomingCount: upcomingCount,
                pastCount: pastCount,
                cancelledCount: cancelledCount,
              ),
              const SizedBox(height: 12),
              if (list.isEmpty)
                const Center(child: Text('Aucun entretien pour ce filtre')),
              ...list.map((e) {
                final c = candidaturesById[e.candidatureId];

                final slots = e.creneauxProposes;
                final canChooseSlot =
                    e.statut == EntretienStatut.A_PLANIFIER && slots.isNotEmpty;
                final savingThis = _savingInterviewId == e.id;

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    InterviewCard(
                      interview: e,
                      candidateName: _candidateName(c),
                      offerTitle: c?.offer?.titre,
                      offerCompany: c?.offer?.entreprise,
                      onTap: () => _openDetails(e.id),
                      showDetailsButton: true,
                      onDetails: () => _openDetails(e.id),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(
                        left: 4,
                        right: 4,
                        bottom: 14,
                      ),
                      child: canChooseSlot
                          ? SizedBox(
                              width: double.infinity,
                              child: FilledButton(
                                onPressed: savingThis
                                    ? null
                                    : () async {
                                        final chosen = await _pickSlot(
                                          context: context,
                                          slots: slots,
                                        );
                                        if (chosen == null) return;

                                        setState(
                                          () => _savingInterviewId = e.id,
                                        );
                                        try {
                                          await api.confirmSlot(
                                            interviewId: e.id,
                                            chosen: chosen,
                                          );
                                          if (!mounted) return;
                                          _refresh();
                                        } finally {
                                          if (mounted) {
                                            setState(
                                              () => _savingInterviewId = null,
                                            );
                                          }
                                        }
                                      },
                                child: savingThis
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : const Text('Choisir un creneau'),
                              ),
                            )
                          : (e.statut == EntretienStatut.A_PLANIFIER &&
                                slots.isEmpty)
                          ? const Text(
                              'En attente des creneaux proposes.',
                              style: TextStyle(fontStyle: FontStyle.italic),
                            )
                          : const SizedBox.shrink(),
                    ),
                  ],
                );
              }),
            ],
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
                hintText: 'Rechercher un entretien',
                border: InputBorder.none,
              ),
            ),
          ),
          if (_searchCtrl.text.trim().isNotEmpty)
            IconButton(
              tooltip: 'Effacer',
              onPressed: () {
                _searchCtrl.clear();
                setState(() {});
              },
              icon: const Icon(Icons.close),
            ),
        ],
      ),
    );
  }

  Widget _tabs({
    required int upcomingCount,
    required int pastCount,
    required int cancelledCount,
  }) {
    Widget chip({
      required String label,
      required bool selected,
      required VoidCallback onTap,
    }) {
      return Expanded(
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected ? Colors.white10 : Colors.transparent,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: selected ? Colors.white24 : Colors.white12,
              ),
            ),
            child: Text(
              label,
              style: TextStyle(
                color: selected ? Colors.white : Colors.white70,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: const Color(0xFF0E1B24),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white12),
      ),
      child: Row(
        children: [
          chip(
            label: 'A venir ($upcomingCount)',
            selected: _tab == _CandidateInterviewTab.upcoming,
            onTap: () => setState(() => _tab = _CandidateInterviewTab.upcoming),
          ),
          const SizedBox(width: 8),
          chip(
            label: 'Passes ($pastCount)',
            selected: _tab == _CandidateInterviewTab.past,
            onTap: () => setState(() => _tab = _CandidateInterviewTab.past),
          ),
          const SizedBox(width: 8),
          chip(
            label: 'Annules ($cancelledCount)',
            selected: _tab == _CandidateInterviewTab.cancelled,
            onTap: () =>
                setState(() => _tab = _CandidateInterviewTab.cancelled),
          ),
        ],
      ),
    );
  }

  void _openFilters() {
    final tmpMode = Set<EntretienMode>.from(_modeFilter);

    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setLocal) {
            return SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Filtres',
                            style: TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 16,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: () {
                            tmpMode.clear();
                            setLocal(() {});
                          },
                          child: const Text('Reinitialiser'),
                        ),
                        IconButton(
                          onPressed: () => Navigator.pop(ctx),
                          icon: const Icon(Icons.close),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Mode',
                      style: TextStyle(fontWeight: FontWeight.w900),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: EntretienMode.values.map((m) {
                        final selected = tmpMode.contains(m);
                        return FilterChip(
                          selected: selected,
                          onSelected: (_) {
                            if (selected) {
                              tmpMode.remove(m);
                            } else {
                              tmpMode.add(m);
                            }
                            setLocal(() {});
                          },
                          label: Text(m.toString().split('.').last),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: FilledButton(
                        onPressed: () {
                          setState(() {
                            _modeFilter
                              ..clear()
                              ..addAll(tmpMode);
                          });
                          Navigator.pop(ctx);
                        },
                        child: const Text('Appliquer'),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<EntretienCreneau?> _pickSlot({
    required BuildContext context,
    required List<EntretienCreneau> slots,
  }) async {
    return showModalBottomSheet<EntretienCreneau>(
      context: context,
      showDragHandle: true,
      builder: (_) {
        return SafeArea(
          child: ListView(
            shrinkWrap: true,
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 10, 16, 10),
                child: Text(
                  'Choisir un creneau',
                  style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
                ),
              ),
              const Divider(height: 1),
              ...slots.map((s) {
                return ListTile(
                  title: Text('${_fmt(s.debut)} -> ${_fmt(s.fin)}'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.pop(context, s),
                );
              }),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }

  String _fmt(DateTime d) {
    String two(int v) => v.toString().padLeft(2, '0');
    return '${two(d.day)}/${two(d.month)}/${d.year} ${two(d.hour)}:${two(d.minute)}';
  }

  Future<void> _openDetails(String interviewId) async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) =>
            CandidateInterviewDetailScreen(interviewId: interviewId),
      ),
    );
    if (!mounted) return;
    _refresh();
  }

  String? _candidateName(Candidature? c) {
    if (c == null) return null;
    final fullName = (c.userFullName ?? '').trim();
    if (fullName.isNotEmpty) return fullName;
    final email = (c.userEmail ?? '').trim();
    if (email.contains('@')) return email.split('@').first;
    final candidateId = c.candidatId.trim();
    if (candidateId.isNotEmpty) return candidateId;
    return null;
  }
}

class _CandidateInterviewsData {
  final List<Entretien> interviews;
  final Map<String, Candidature> candidaturesById;
  const _CandidateInterviewsData({
    required this.interviews,
    required this.candidaturesById,
  });
}
