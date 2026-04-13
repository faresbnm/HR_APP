import 'package:flutter/material.dart';

import '../../../core/users_management_api.dart';
import '../../../models/department.dart';
import '../../../models/utilisateur.dart';

class AdminPipelineFilters {
  final String? department; // ex: "Design", "Tech"
  final String? recruiterId; // userId
  final DateTimeRange? appliedRange;

  const AdminPipelineFilters({
    this.department,
    this.recruiterId,
    this.appliedRange,
  });

  AdminPipelineFilters copyWith({
    String? department,
    String? recruiterId,
    DateTimeRange? appliedRange,
    bool clearDepartment = false,
    bool clearRecruiter = false,
    bool clearRange = false,
  }) {
    return AdminPipelineFilters(
      department: clearDepartment ? null : (department ?? this.department),
      recruiterId: clearRecruiter ? null : (recruiterId ?? this.recruiterId),
      appliedRange: clearRange ? null : (appliedRange ?? this.appliedRange),
    );
  }

  bool get isEmpty => department == null && recruiterId == null && appliedRange == null;
}

class AdminPipelineFiltersSheet extends StatefulWidget {
  final AdminPipelineFilters initial;

  const AdminPipelineFiltersSheet({
    super.key,
    required this.initial,
  });

  @override
  State<AdminPipelineFiltersSheet> createState() => _AdminPipelineFiltersSheetState();
}

class _AdminPipelineFiltersSheetState extends State<AdminPipelineFiltersSheet> {
  static const _bg = Color(0xFF0B141B);
  static const _card = Color(0xFF101F2A);

  late String? _department;
  late String? _recruiterId;
  DateTimeRange? _range;

  bool _loading = true;
  String? _loadError;

  List<String> _departments = const [];
  List<Utilisateur> _recruiters = const [];

  @override
  void initState() {
    super.initState();
    _department = widget.initial.department;
    _recruiterId = widget.initial.recruiterId;
    _range = widget.initial.appliedRange;

    _loadMeta();
  }

  Future<void> _loadMeta() async {
    try {
      setState(() {
        _loading = true;
        _loadError = null;
      });

      final deps = await UsersManagementApi.fetchDepartments();
      final users = await UsersManagementApi.adminFetchUsers();

      final depNames = deps.map((Department d) => d.name.trim()).where((e) => e.isNotEmpty).toSet().toList()..sort();
      final rec = users.where((u) => u.role != UserRole.CANDIDAT).toList()
        ..sort((a, b) {
          final an = '${a.prenom} ${a.nom}'.trim().toLowerCase();
          final bn = '${b.prenom} ${b.nom}'.trim().toLowerCase();
          return an.compareTo(bn);
        });

      if (!mounted) return;
      setState(() {
        _departments = depNames;
        _recruiters = rec;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadError = e.toString();
      });
    }
  }

  Future<void> _pickRange() async {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day).subtract(const Duration(days: 30));
    final end = DateTime(now.year, now.month, now.day);

    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 2),
      lastDate: DateTime(now.year + 1),
      initialDateRange: _range ?? DateTimeRange(start: start, end: end),
    );

    if (picked != null && mounted) {
      setState(() => _range = picked);
    }
  }

  String _fmt(DateTime d) {
    String two(int x) => x.toString().padLeft(2, '0');
    return '${two(d.day)}/${two(d.month)}/${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Container(
        height: MediaQuery.of(context).size.height * 0.82,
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
                      'Filtres avancés',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      setState(() {
                        _department = null;
                        _recruiterId = null;
                        _range = null;
                      });
                    },
                    child: const Text('Réinitialiser'),
                  ),
                ],
              ),
            ),

            if (_loading)
              const Padding(
                padding: EdgeInsets.all(16),
                child: LinearProgressIndicator(minHeight: 3),
              ),

            if (_loadError != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.red.withOpacity(0.10),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.red.withOpacity(0.35)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.error_outline, color: Colors.redAccent),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Impossible de charger les filtres (départements/utilisateurs).\n$_loadError',
                          style: const TextStyle(color: Colors.white70, fontSize: 12),
                        ),
                      ),
                      TextButton(
                        onPressed: _loadMeta,
                        child: const Text('Réessayer'),
                      ),
                    ],
                  ),
                ),
              ),

            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
                children: [
                  _sectionTitle('Département'),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: _card,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: Colors.white12),
                    ),
                    child: Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        ChoiceChip(
                          selected: _department == null,
                          label: const Text('Tous'),
                          onSelected: (_) => setState(() => _department = null),
                        ),
                        ..._departments.map((d) {
                          final selected = _department == d;
                          return ChoiceChip(
                            selected: selected,
                            label: Text(d),
                            onSelected: (_) => setState(() => _department = d),
                          );
                        }),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  _sectionTitle('Recruteur'),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: _card,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: Colors.white12),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String?>(
                        value: _recruiterId,
                        isExpanded: true,
                        dropdownColor: _card,
                        hint: const Text('Tous'),
                        items: [
                          const DropdownMenuItem<String?>(
                            value: null,
                            child: Text('Tous'),
                          ),
                          ..._recruiters.map((u) {
                            final label = '${u.prenom} ${u.nom}'.trim();
                            return DropdownMenuItem<String?>(
                              value: u.id,
                              child: Text(label),
                            );
                          }),
                        ],
                        onChanged: _loading ? null : (v) => setState(() => _recruiterId = v),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),

                  _sectionTitle('Date de postulation'),
                  const SizedBox(height: 8),
                  Container(
                    decoration: BoxDecoration(
                      color: _card,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: Colors.white12),
                    ),
                    child: ListTile(
                      title: Text(
                        _range == null ? 'Toutes les dates' : '${_fmt(_range!.start)} → ${_fmt(_range!.end)}',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: const Text(
                        'Limite les candidatures à une période',
                        style: TextStyle(color: Colors.white60),
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            onPressed: _pickRange,
                            icon: const Icon(Icons.date_range),
                          ),
                          IconButton(
                            onPressed: _range == null ? null : () => setState(() => _range = null),
                            icon: const Icon(Icons.clear),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton.icon(
                  onPressed: () {
                    final out = AdminPipelineFilters(
                      department: _department,
                      recruiterId: _recruiterId,
                      appliedRange: _range,
                    );
                    Navigator.pop(context, out);
                  },
                  icon: const Icon(Icons.check),
                  label: const Text('Appliquer'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String t) {
    return Text(t, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900));
  }
}
