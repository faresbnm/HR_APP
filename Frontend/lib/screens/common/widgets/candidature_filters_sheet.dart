import 'package:flutter/material.dart';
import 'status_chip.dart';

class CandidatureFilters {
  final SimpleCandidatureStatus? status;
  final String? company;
  final DateTimeRange? dateRange;

  const CandidatureFilters({
    this.status,
    this.company,
    this.dateRange,
  });

  CandidatureFilters copyWith({
    SimpleCandidatureStatus? status,
    bool clearStatus = false,
    String? company,
    bool clearCompany = false,
    DateTimeRange? dateRange,
    bool clearDateRange = false,
  }) {
    return CandidatureFilters(
      status: clearStatus ? null : (status ?? this.status),
      company: clearCompany ? null : (company ?? this.company),
      dateRange: clearDateRange ? null : (dateRange ?? this.dateRange),
    );
  }
}

class CandidatureFiltersSheet extends StatefulWidget {
  final CandidatureFilters initial;
  final List<String> companies;

  const CandidatureFiltersSheet({
    super.key,
    required this.initial,
    required this.companies,
  });

  @override
  State<CandidatureFiltersSheet> createState() => _CandidatureFiltersSheetState();
}

class _CandidatureFiltersSheetState extends State<CandidatureFiltersSheet> {
  late CandidatureFilters _filters;

  @override
  void initState() {
    super.initState();
    _filters = widget.initial;
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Filtres',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                  ),
                ),
                TextButton(
                  onPressed: () => setState(() {
                    _filters = const CandidatureFilters();
                  }),
                  child: const Text('Réinitialiser'),
                ),
              ],
            ),
            const SizedBox(height: 10),

            Text(
              'Statut',
              style: TextStyle(
                color: cs.onSurface.withOpacity(0.8),
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _statusChoice(SimpleCandidatureStatus.enCours),
                _statusChoice(SimpleCandidatureStatus.acceptee),
                _statusChoice(SimpleCandidatureStatus.refusee),
              ],
            ),

            const SizedBox(height: 14),
            Text(
              'Entreprise',
              style: TextStyle(
                color: cs.onSurface.withOpacity(0.8),
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              value: _filters.company,
              items: [
                const DropdownMenuItem<String>(
                  value: null,
                  child: Text('Toutes'),
                ),
                ...widget.companies.map(
                  (c) => DropdownMenuItem<String>(value: c, child: Text(c)),
                ),
              ],
              onChanged: (v) => setState(() {
                _filters = _filters.copyWith(company: v, clearCompany: v == null);
              }),
              decoration: InputDecoration(
                filled: true,
                fillColor: cs.surfaceContainerHighest.withOpacity(0.25),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),

            const SizedBox(height: 14),
            Text(
              'Date',
              style: TextStyle(
                color: cs.onSurface.withOpacity(0.8),
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () async {
                      final now = DateTime.now();
                      final initialStart = _filters.dateRange?.start ?? now.subtract(const Duration(days: 30));
                      final initialEnd = _filters.dateRange?.end ?? now;

                      final picked = await showDateRangePicker(
                        context: context,
                        firstDate: DateTime(now.year - 2),
                        lastDate: DateTime(now.year + 1),
                        initialDateRange: DateTimeRange(start: initialStart, end: initialEnd),
                      );

                      if (picked != null && mounted) {
                        setState(() {
                          _filters = _filters.copyWith(dateRange: picked);
                        });
                      }
                    },
                    child: Text(
                      _filters.dateRange == null
                          ? 'Choisir une période'
                          : '${_fmt(_filters.dateRange!.start)} → ${_fmt(_filters.dateRange!.end)}',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                IconButton(
                  onPressed: _filters.dateRange == null
                      ? null
                      : () => setState(() {
                          _filters = _filters.copyWith(clearDateRange: true);
                        }),
                  icon: const Icon(Icons.clear),
                )
              ],
            ),

            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => Navigator.of(context).pop(_filters),
                child: const Text('Appliquer'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statusChoice(SimpleCandidatureStatus s) {
    final cs = Theme.of(context).colorScheme;
    final selected = _filters.status == s;

    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: () => setState(() {
        _filters = selected
            ? _filters.copyWith(clearStatus: true)
            : _filters.copyWith(status: s);
      }),
      child: Container(
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected ? cs.primary : cs.outlineVariant.withOpacity(0.35),
          ),
        ),
        child: StatusChip(status: s),
      ),
    );
  }

  String _fmt(DateTime d) {
    const months = [
      'Jan', 'Fév', 'Mar', 'Avr', 'Mai', 'Juin',
      'Juil', 'Aoû', 'Sep', 'Oct', 'Nov', 'Déc'
    ];
    return '${d.day.toString().padLeft(2, '0')} ${months[d.month - 1]}';
  }
}
