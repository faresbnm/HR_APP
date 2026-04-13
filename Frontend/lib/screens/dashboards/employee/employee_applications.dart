import 'package:flutter/material.dart';

import '../../../core/api_client.dart';
import '../../../models/candidature.dart';
import '../../../models/offre.dart';
import 'employee_application_detail_screen.dart';
import '../../common/widgets/candidature_filters_sheet.dart';
import '../../common/widgets/candidature_list_tile.dart';
import '../../common/widgets/status_chip.dart';

class EmployeeApplications extends StatefulWidget {
  const EmployeeApplications({super.key});

  @override
  State<EmployeeApplications> createState() => _EmployeeApplicationsState();
}

class _EmployeeApplicationsState extends State<EmployeeApplications> {
  final _searchCtrl = TextEditingController();

  CandidatureFilters _filters = const CandidatureFilters();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const cardBg = Color(0xFF101F2A);
    const actionBlue = Color(0xFF1FB6FF);

    final fieldBg = Colors.white.withOpacity(0.06);
    final border = Colors.white.withOpacity(0.10);
    final hint = Colors.white.withOpacity(0.55);

    final apps = ApiClient.getMyApplications();
    final items = _buildItems(apps);

    final companies = items
        .map((e) => e.offer?.entreprise)
        .whereType<String>()
        .toSet()
        .toList()
      ..sort();

    final visible = _applySearchAndFilters(items);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Candidatures',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Suivez vos opportunites en temps reel',
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.62),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _searchCtrl,
                      onChanged: (_) => setState(() {}),
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        hintText: 'Rechercher un poste...',
                        hintStyle: TextStyle(color: hint),
                        prefixIcon: Icon(Icons.search, color: Colors.white.withOpacity(0.70)),
                        filled: true,
                        fillColor: fieldBg,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(color: border),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(color: border),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(color: actionBlue.withOpacity(0.95)),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    width: 48,
                    height: 48,
                    decoration: const BoxDecoration(color: actionBlue, shape: BoxShape.circle),
                    child: IconButton(
                      onPressed: () async {
                        final res = await showModalBottomSheet<CandidatureFilters>(
                          context: context,
                          isScrollControlled: true,
                          backgroundColor: cardBg,
                          shape: const RoundedRectangleBorder(
                            borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
                          ),
                          builder: (_) => CandidatureFiltersSheet(
                            initial: _filters,
                            companies: companies,
                          ),
                        );

                        if (res != null && mounted) {
                          setState(() => _filters = res);
                        }
                      },
                      icon: const Icon(Icons.tune, color: Colors.white),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              _ActiveFiltersLine(filters: _filters),
              const SizedBox(height: 10),
              Expanded(
                child: visible.isEmpty
                    ? Center(
                        child: Text(
                          'Aucune candidature trouvee.',
                          style: TextStyle(color: Colors.white.withOpacity(0.65)),
                        ),
                      )
                    : ListView.separated(
                        itemCount: visible.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 12),
                        itemBuilder: (context, i) {
                          final item = visible[i];

                          final title = _formatTitle(item.offer?.titre ?? 'Poste', maxWordsFirstLine: 2);
                          final company = item.offer?.entreprise ?? 'Entreprise';
                          final status = _mapToSimpleStatus(item.app);
                          final dateLabel = 'Candidature le ${_fmtDate(item.app.appliedAt)}';

                          return CandidatureListTile(
                            title: title,
                            company: company,
                            status: status,
                            dateLabel: dateLabel,
                            checked: false,
                            showCheckmark: false,
                            onToggleChecked: () {},
                            onDetails: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => EmployeeApplicationDetailScreen(app: item.app),
                                ),
                              );
                            },
                            leadingIcon: _iconForOffer(item.offer),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<_AppItem> _buildItems(List<Candidature> apps) {
    final items = apps
        .map((a) => _AppItem(app: a, offer: ApiClient.getOfferById(a.offreId)))
        .toList();

    items.sort((x, y) => y.app.appliedAt.compareTo(x.app.appliedAt));
    return items;
  }

  List<_AppItem> _applySearchAndFilters(List<_AppItem> items) {
    final q = _searchCtrl.text.trim().toLowerCase();

    return items.where((it) {
      final offer = it.offer;
      final status = _mapToSimpleStatus(it.app);

      if (q.isNotEmpty) {
        final t = (offer?.titre ?? '').toLowerCase();
        final c = (offer?.entreprise ?? '').toLowerCase();
        if (!t.contains(q) && !c.contains(q)) return false;
      }

      if (_filters.status != null && status != _filters.status) return false;

      if (_filters.company != null) {
        final comp = offer?.entreprise;
        if (comp == null || comp != _filters.company) return false;
      }

      if (_filters.dateRange != null) {
        final d = it.app.appliedAt;
        final start = DateTime(
          _filters.dateRange!.start.year,
          _filters.dateRange!.start.month,
          _filters.dateRange!.start.day,
        );
        final end = DateTime(
          _filters.dateRange!.end.year,
          _filters.dateRange!.end.month,
          _filters.dateRange!.end.day,
          23,
          59,
          59,
        );

        if (d.isBefore(start) || d.isAfter(end)) return false;
      }

      return true;
    }).toList();
  }

  SimpleCandidatureStatus _mapToSimpleStatus(Candidature app) {
    final n = app.normalizedStage();
    if (n == CandidatureStatut.REFUSEE) return SimpleCandidatureStatus.refusee;
    if (n == CandidatureStatut.CONTRACT_SIGNED) return SimpleCandidatureStatus.acceptee;
    return SimpleCandidatureStatus.enCours;
  }

  String _fmtDate(DateTime d) {
    const months = ['Jan', 'Fev', 'Mar', 'Avr', 'Mai', 'Juin', 'Juil', 'Aou', 'Sep', 'Oct', 'Nov', 'Dec'];
    final day = d.day.toString().padLeft(2, '0');
    return '$day ${months[d.month - 1]}.';
  }

  IconData _iconForOffer(Offre? offer) {
    final cat = (offer?.categorie ?? '').toLowerCase();
    if (cat.contains('design')) return Icons.brush_outlined;
    if (cat.contains('product')) return Icons.bar_chart_outlined;
    if (cat.contains('devops') || cat.contains('cloud')) return Icons.cloud_outlined;
    if (cat.contains('data')) return Icons.analytics_outlined;
    return Icons.code_outlined;
  }

  String _formatTitle(String t, {required int maxWordsFirstLine}) {
    final parts = t.split(RegExp(r'\s+')).where((e) => e.trim().isNotEmpty).toList();
    if (parts.length <= maxWordsFirstLine) return t;

    final first = parts.take(maxWordsFirstLine).join(' ');
    final rest = parts.skip(maxWordsFirstLine).join(' ');
    return '$first\n$rest';
  }
}

class _AppItem {
  final Candidature app;
  final Offre? offer;

  _AppItem({required this.app, required this.offer});
}

class _ActiveFiltersLine extends StatelessWidget {
  final CandidatureFilters filters;

  const _ActiveFiltersLine({required this.filters});

  @override
  Widget build(BuildContext context) {
    final active = <String>[];

    if (filters.status != null) {
      active.add(
        filters.status == SimpleCandidatureStatus.enCours
            ? 'Statut: en cours'
            : filters.status == SimpleCandidatureStatus.acceptee
                ? 'Statut: acceptee'
                : 'Statut: refusee',
      );
    }
    if (filters.company != null) {
      active.add('Entreprise: ${filters.company}');
    }
    if (filters.dateRange != null) {
      active.add('Date: ${_short(filters.dateRange!.start)} -> ${_short(filters.dateRange!.end)}');
    }

    if (active.isEmpty) return const SizedBox.shrink();

    return Text(
      active.join(' • '),
      style: TextStyle(
        color: Colors.white.withOpacity(0.60),
        fontWeight: FontWeight.w600,
        fontSize: 12.5,
      ),
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
    );
  }

  String _short(DateTime d) {
    const months = ['Jan', 'Fev', 'Mar', 'Avr', 'Mai', 'Juin', 'Juil', 'Aou', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${d.day.toString().padLeft(2, '0')} ${months[d.month - 1]}';
  }
}
