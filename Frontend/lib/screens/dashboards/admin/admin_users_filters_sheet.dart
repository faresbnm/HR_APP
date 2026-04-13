import 'package:flutter/material.dart';
import '../../../models/utilisateur.dart';

class AdminUserAdvancedFiltersResult {
  final DateTime? createdFrom;
  final DateTime? createdTo;
  final DateTime? lastLoginFrom;
  final DateTime? lastLoginTo;
  final UserRole? accessRole;

  const AdminUserAdvancedFiltersResult({
    this.createdFrom,
    this.createdTo,
    this.lastLoginFrom,
    this.lastLoginTo,
    this.accessRole,
  });

  AdminUserAdvancedFiltersResult copyWith({
    DateTime? createdFrom,
    DateTime? createdTo,
    DateTime? lastLoginFrom,
    DateTime? lastLoginTo,
    UserRole? accessRole,
    bool clearRole = false,
  }) {
    return AdminUserAdvancedFiltersResult(
      createdFrom: createdFrom ?? this.createdFrom,
      createdTo: createdTo ?? this.createdTo,
      lastLoginFrom: lastLoginFrom ?? this.lastLoginFrom,
      lastLoginTo: lastLoginTo ?? this.lastLoginTo,
      accessRole: clearRole ? null : (accessRole ?? this.accessRole),
    );
  }
}

class AdminUsersFiltersSheet extends StatefulWidget {
  final AdminUserAdvancedFiltersResult initial;
  const AdminUsersFiltersSheet({super.key, required this.initial});

  @override
  State<AdminUsersFiltersSheet> createState() => _AdminUsersFiltersSheetState();
}

class _AdminUsersFiltersSheetState extends State<AdminUsersFiltersSheet> {
  DateTime? _createdFrom;
  DateTime? _createdTo;

  DateTime? _lastLoginFrom;
  DateTime? _lastLoginTo;

  UserRole? _role;

  String _quickLast = 'today'; // today/week/month/custom/none

  @override
  void initState() {
    super.initState();
    _createdFrom = widget.initial.createdFrom;
    _createdTo = widget.initial.createdTo;
    _lastLoginFrom = widget.initial.lastLoginFrom;
    _lastLoginTo = widget.initial.lastLoginTo;
    _role = widget.initial.accessRole;

    if (_lastLoginFrom == null && _lastLoginTo == null) {
      _quickLast = 'none';
    } else {
      _quickLast = 'custom';
    }
  }

  DateTime _startOfDay(DateTime d) => DateTime(d.year, d.month, d.day);
  DateTime _endOfDay(DateTime d) => DateTime(d.year, d.month, d.day, 23, 59, 59);

  void _applyQuickLast(String key) {
    final now = DateTime.now();
    setState(() {
      _quickLast = key;

      if (key == 'none') {
        _lastLoginFrom = null;
        _lastLoginTo = null;
        return;
      }

      if (key == 'today') {
        _lastLoginFrom = _startOfDay(now);
        _lastLoginTo = _endOfDay(now);
      } else if (key == 'week') {
        final from = now.subtract(const Duration(days: 7));
        _lastLoginFrom = _startOfDay(from);
        _lastLoginTo = _endOfDay(now);
      } else if (key == 'month') {
        final from = now.subtract(const Duration(days: 30));
        _lastLoginFrom = _startOfDay(from);
        _lastLoginTo = _endOfDay(now);
      } else {
        // custom -> on ne touche pas
      }
    });
  }

  Future<DateTime?> _pickDate(DateTime? initial) async {
    final now = DateTime.now();
    return showDatePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year + 5),
      initialDate: initial ?? now,
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          top: 14,
          bottom: 16 + MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Filtres Avancés',
                    style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w900),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close, color: Colors.white70),
                ),
              ],
            ),
            const SizedBox(height: 8),

            _SectionTitle('DATE DE CRÉATION'),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _DateBox(
                    label: 'Du',
                    value: _createdFrom,
                    onTap: () async {
                      final d = await _pickDate(_createdFrom);
                      if (d == null) return;
                      setState(() => _createdFrom = d);
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _DateBox(
                    label: 'Au',
                    value: _createdTo,
                    onTap: () async {
                      final d = await _pickDate(_createdTo);
                      if (d == null) return;
                      setState(() => _createdTo = d);
                    },
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            _SectionTitle('DERNIÈRE CONNEXION'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                _ChoicePill(
                  label: 'Aujourd’hui',
                  selected: _quickLast == 'today',
                  onTap: () => _applyQuickLast('today'),
                ),
                _ChoicePill(
                  label: 'Cette semaine',
                  selected: _quickLast == 'week',
                  onTap: () => _applyQuickLast('week'),
                ),
                _ChoicePill(
                  label: 'Ce mois',
                  selected: _quickLast == 'month',
                  onTap: () => _applyQuickLast('month'),
                ),
                _ChoicePill(
                  label: 'Aucun',
                  selected: _quickLast == 'none',
                  onTap: () => _applyQuickLast('none'),
                ),
              ],
            ),

            const SizedBox(height: 16),

            _SectionTitle('NIVEAU D’ACCÈS'),
            const SizedBox(height: 8),
            Column(
              children: [
                _RoleRow(
                  label: 'Administrateur',
                  selected: _role == UserRole.ADMIN,
                  onTap: () => setState(() => _role = UserRole.ADMIN),
                ),
                _RoleRow(
                  label: 'Manager',
                  selected: _role == UserRole.MANAGER,
                  onTap: () => setState(() => _role = UserRole.MANAGER),
                ),
                _RoleRow(
                  label: 'Employé',
                  selected: _role == UserRole.EMPLOYE,
                  onTap: () => setState(() => _role = UserRole.EMPLOYE),
                ),
                _RoleRow(
                  label: 'Candidat',
                  selected: _role == UserRole.CANDIDAT,
                  onTap: () => setState(() => _role = UserRole.CANDIDAT),
                ),
                _RoleRow(
                  label: 'Tous',
                  selected: _role == null,
                  onTap: () => setState(() => _role = null),
                ),
              ],
            ),

            const SizedBox(height: 14),

            Row(
              children: [
                TextButton(
                  onPressed: () {
                    setState(() {
                      _createdFrom = null;
                      _createdTo = null;
                      _lastLoginFrom = null;
                      _lastLoginTo = null;
                      _role = null;
                      _quickLast = 'none';
                    });
                  },
                  child: const Text('Réinitialiser', style: TextStyle(color: Colors.white70)),
                ),
                const Spacer(),
                SizedBox(
                  height: 46,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(
                        context,
                        AdminUserAdvancedFiltersResult(
                          createdFrom: _createdFrom,
                          createdTo: _createdTo,
                          lastLoginFrom: _lastLoginFrom,
                          lastLoginTo: _lastLoginTo,
                          accessRole: _role,
                        ),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2A7CFF),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    child: const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 14),
                      child: Text('Appliquer les filtres', style: TextStyle(fontWeight: FontWeight.w900)),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Text(
        text,
        style: TextStyle(
          color: Colors.white.withOpacity(0.35),
          fontSize: 12,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.3,
        ),
      ),
    );
  }
}

class _DateBox extends StatelessWidget {
  final String label;
  final DateTime? value;
  final VoidCallback onTap;

  const _DateBox({required this.label, required this.value, required this.onTap});

  String _fmt(DateTime d) {
    String two(int x) => x.toString().padLeft(2, '0');
    return '${two(d.day)}/${two(d.month)}/${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFF0F1B2E),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white.withOpacity(0.06)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: TextStyle(color: Colors.white.withOpacity(0.45), fontSize: 12)),
                  const SizedBox(height: 6),
                  Text(
                    value == null ? '--/--/----' : _fmt(value!),
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
                  ),
                ],
              ),
            ),
            const Icon(Icons.calendar_today_outlined, size: 18, color: Colors.white70),
          ],
        ),
      ),
    );
  }
}

class _ChoicePill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _ChoicePill({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final bg = selected ? const Color(0xFF123A6B) : const Color(0xFF0F1B2E);
    final border = selected ? const Color(0xFF2A7CFF) : Colors.white.withOpacity(0.06);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: border),
        ),
        child: Text(label, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12)),
      ),
    );
  }
}

class _RoleRow extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _RoleRow({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: const Color(0xFF0F1B2E),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white.withOpacity(0.06)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(label, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
            ),
            if (selected) const Icon(Icons.check_circle, color: Color(0xFF2A7CFF)),
            if (!selected) Icon(Icons.radio_button_unchecked, color: Colors.white.withOpacity(0.35)),
          ],
        ),
      ),
    );
  }
}
