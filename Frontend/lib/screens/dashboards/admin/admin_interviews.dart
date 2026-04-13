import 'package:flutter/material.dart';

import '../../../core/api_client.dart';
import '../../../core/auth_storage.dart';
import '../../../core/candidatures_api.dart';
import '../../../core/interviews_api.dart';
import '../../../models/candidature.dart';
import '../../../models/entretien.dart';
import '../../../models/utilisateur.dart';
import '../../common/widgets/interview_card.dart';

import 'admin_interview_booking_screen.dart';
import 'admin_interview_close_screen.dart';
import 'admin_interview_create_screen.dart';
import 'admin_interview_manage_screen.dart';

enum _InterviewTab { upcoming, past, cancelled }

class AdminInterviewsScreen extends StatefulWidget {
  const AdminInterviewsScreen({super.key});

  @override
  State<AdminInterviewsScreen> createState() => _AdminInterviewsScreenState();
}

class _AdminInterviewsScreenState extends State<AdminInterviewsScreen> {
  static const _bg = Color(0xFF0B141B);
  static const _card = Color(0xFF0E1B24);

  final _searchCtrl = TextEditingController();
  final Set<EntretienMode> _modeFilter = {};

  _InterviewTab _tab = _InterviewTab.upcoming;
  late Future<_AdminInterviewsData> _future;
  _AdminInterviewsData? _lastData;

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

  Future<_AdminInterviewsData> _loadData() async {
    final interviews = await InterviewsApi.instance.listAll();
    final candidatures = await CandidaturesApi.instance.listAll();
    final byId = <String, Candidature>{for (final c in candidatures) c.id: c};
    return _AdminInterviewsData(interviews: interviews, candidaturesById: byId);
  }

  void _refresh() {
    setState(() {
      _future = _loadData();
    });
  }

  bool _isUpcoming(Entretien e, DateTime now) {
    return e.statut == EntretienStatut.PLANIFIE && e.fin.isAfter(now);
  }

  bool _isPast(Entretien e, DateTime now) {
    if (e.statut == EntretienStatut.ANNULE) return false;
    if (e.statut == EntretienStatut.A_PLANIFIER) return false;
    if (e.statut == EntretienStatut.TERMINE) return true;
    return e.fin.isBefore(now) || e.fin.isAtSameMomentAs(now);
  }

  bool _isCancelled(Entretien e) => e.statut == EntretienStatut.ANNULE;

  bool get _isManager => AuthStorage.currentUser?.role == UserRole.MANAGER;

  String get _managerDepartmentId =>
      (AuthStorage.currentUser?.departmentId ?? '').trim();

  bool _isInManagerScope(
    Entretien interview,
    Map<String, Candidature> candidaturesById,
  ) {
    if (!_isManager) return true;
    final depId = _managerDepartmentId;
    if (depId.isEmpty) return false;
    final candidature = candidaturesById[interview.candidatureId];
    final offerDepId = (candidature?.offer?.departmentId?.toString() ?? '').trim();
    return offerDepId == depId;
  }

  bool _matchesMode(Entretien e) {
    if (_modeFilter.isEmpty) return true;
    return _modeFilter.contains(e.mode);
  }

  bool _matchesSearch(
    Entretien e,
    String q,
    Map<String, Candidature> candidaturesById,
  ) {
    if (q.isEmpty) return true;
    final c = candidaturesById[e.candidatureId];
    final hay = [
      c?.userFullName ?? '',
      c?.userEmail ?? '',
      c?.offer?.titre ?? '',
      c?.offer?.entreprise ?? '',
    ].join(' ').toLowerCase();
    return hay.contains(q);
  }

  bool _inCurrentTab(Entretien e, DateTime now) {
    switch (_tab) {
      case _InterviewTab.upcoming:
        return _isUpcoming(e, now);
      case _InterviewTab.past:
        return _isPast(e, now);
      case _InterviewTab.cancelled:
        return _isCancelled(e);
    }
  }

  List<Entretien> _buildList(
    List<Entretien> all,
    Map<String, Candidature> candidaturesById,
  ) {
    final now = DateTime.now();
    final q = _searchCtrl.text.trim().toLowerCase();

    Iterable<Entretien> res = all;
    res = res.where((e) => _inCurrentTab(e, now));
    res = res.where(_matchesMode);
    if (q.isNotEmpty) {
      res = res.where((e) => _matchesSearch(e, q, candidaturesById));
    }

    final list = res.toList();

    if (_tab == _InterviewTab.upcoming) {
      list.sort((a, b) => a.debut.compareTo(b.debut));
    } else {
      list.sort((a, b) => b.debut.compareTo(a.debut));
    }

    return list;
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

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<_AdminInterviewsData>(
      future: _future,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Scaffold(
            backgroundColor: _bg,
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (snap.hasError) {
          return Scaffold(
            backgroundColor: _bg,
            appBar: AppBar(
              backgroundColor: _bg,
              title: const Text(
                'Tous les Entretiens',
                style: TextStyle(fontWeight: FontWeight.w900),
              ),
            ),
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  'Erreur: ${snap.error}',
                  style: const TextStyle(color: Colors.white70),
                ),
              ),
            ),
          );
        }

        final all = snap.data?.interviews ?? const <Entretien>[];
        final candidaturesById =
            snap.data?.candidaturesById ?? const <String, Candidature>{};
        final scopedAll = all
            .where((e) => _isInManagerScope(e, candidaturesById))
            .toList();
        _lastData = snap.data;
        final now = DateTime.now();

        final upcomingCount = scopedAll.where((e) => _isUpcoming(e, now)).length;
        final pastCount = scopedAll.where((e) => _isPast(e, now)).length;
        final cancelledCount = scopedAll.where(_isCancelled).length;
        final list = _buildList(scopedAll, candidaturesById);

        return Scaffold(
          backgroundColor: _bg,
          appBar: AppBar(
            backgroundColor: _bg,
            title: const Text(
              'Tous les Entretiens',
              style: TextStyle(fontWeight: FontWeight.w900),
            ),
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
          floatingActionButton: FloatingActionButton(
            heroTag: 'fab_admin_interviews',
            onPressed: () async {
              final createdId = await Navigator.push<String?>(
                context,
                MaterialPageRoute(
                  builder: (_) => const AdminInterviewCreateScreen(),
                ),
              );
              if (createdId != null && mounted) {
                _refresh();
              }
            },
            child: const Icon(Icons.add),
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 20),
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
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: _card,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: Colors.white12),
                  ),
                  child: const Text(
                    'Aucun entretien pour ce filtre.',
                    style: TextStyle(
                      color: Colors.white70,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ...list.map((e) {
                final isCancelled = e.statut == EntretienStatut.ANNULE;
                return InterviewCard(
                  interview: e,
                  candidateName: _candidateName(
                    candidaturesById[e.candidatureId],
                  ),
                  offerTitle: candidaturesById[e.candidatureId]?.offer?.titre,
                  offerCompany:
                      candidaturesById[e.candidatureId]?.offer?.entreprise,
                  onTap: isCancelled ? null : () => _openNextStep(context, e),
                  showDetailsButton: !isCancelled,
                  onDetails: isCancelled
                      ? null
                      : () => _openNextStep(context, e),
                  trailingAction: PopupMenuButton<String>(
                    tooltip: 'Actions',
                    onSelected: (value) async {
                      if (value != 'delete') return;
                      await _deleteInterview(e);
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem<String>(
                        value: 'delete',
                        child: Row(
                          children: [
                            Icon(Icons.delete_outline, color: Colors.redAccent),
                            SizedBox(width: 8),
                            Text('Supprimer'),
                          ],
                        ),
                      ),
                    ],
                    icon: const Icon(Icons.more_vert, color: Colors.white70),
                  ),
                );
              }),
            ],
          ),
        );
      },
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
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
              ),
              decoration: const InputDecoration(
                hintText: 'Rechercher un candidat ou un poste',
                hintStyle: TextStyle(
                  color: Colors.white54,
                  fontWeight: FontWeight.w800,
                ),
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
              icon: const Icon(Icons.close, color: Colors.white70),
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
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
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
      child: Column(
        children: [
          Row(
            children: [
              chip(
                label: 'A venir ($upcomingCount)',
                selected: _tab == _InterviewTab.upcoming,
                onTap: () => setState(() => _tab = _InterviewTab.upcoming),
              ),
              const SizedBox(width: 8),
              chip(
                label: 'Passes ($pastCount)',
                selected: _tab == _InterviewTab.past,
                onTap: () => setState(() => _tab = _InterviewTab.past),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              chip(
                label: 'Annules ($cancelledCount)',
                selected: _tab == _InterviewTab.cancelled,
                onTap: () => setState(() => _tab = _InterviewTab.cancelled),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _openNextStep(BuildContext context, Entretien e) async {
    final now = DateTime.now();
    Widget screen;

    if (e.statut == EntretienStatut.A_PLANIFIER) {
      screen = AdminInterviewBookingScreen(interviewId: e.id);
    } else if (e.statut == EntretienStatut.ANNULE || _isPast(e, now)) {
      screen = AdminInterviewCloseScreen(interviewId: e.id, readOnly: true);
    } else {
      screen = AdminInterviewManageScreen(interviewId: e.id);
    }

    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => screen),
    );

    if (changed == true && mounted) {
      _refresh();
    }
  }

  Future<void> _deleteInterview(Entretien e) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Supprimer cet entretien ?'),
        content: const Text('Cette action est definitive.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (ok != true) return;

    final previous = _lastData;
    if (previous != null) {
      final updated = _AdminInterviewsData(
        interviews: previous.interviews.where((i) => i.id != e.id).toList(),
        candidaturesById: previous.candidaturesById,
      );
      _lastData = updated;
      setState(() {
        _future = Future.value(updated);
      });
    }

    try {
      await ApiClient.instance.deleteInterview(e.id);
      if (!mounted) return;
      _refresh();
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Entretien supprime.')));
    } catch (err) {
      if (!mounted) return;
      if (previous != null) {
        _lastData = previous;
        setState(() {
          _future = Future.value(previous);
        });
      }
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Suppression impossible: $err')));
    }
  }

  void _openFilters() {
    final tmpMode = Set<EntretienMode>.from(_modeFilter);

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF0E1B24),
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
                              color: Colors.white,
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
                          icon: const Icon(Icons.close, color: Colors.white70),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Mode',
                      style: TextStyle(
                        color: Colors.white70,
                        fontWeight: FontWeight.w900,
                      ),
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
                          label: Text(
                            m.toString().split('.').last,
                            style: const TextStyle(fontWeight: FontWeight.w900),
                          ),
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
                        child: const Text(
                          'Appliquer',
                          style: TextStyle(fontWeight: FontWeight.w900),
                        ),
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
}

class _AdminInterviewsData {
  final List<Entretien> interviews;
  final Map<String, Candidature> candidaturesById;

  const _AdminInterviewsData({
    required this.interviews,
    required this.candidaturesById,
  });
}
