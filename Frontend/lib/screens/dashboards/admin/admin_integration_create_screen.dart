import 'package:flutter/material.dart';

import '../../../core/employee_api.dart';
import '../../../core/role_guard.dart';
import '../../../models/integration.dart';

class AdminIntegrationCreateScreen extends StatefulWidget {
  const AdminIntegrationCreateScreen({super.key});

  @override
  State<AdminIntegrationCreateScreen> createState() =>
      _AdminIntegrationCreateScreenState();
}

class _AdminIntegrationCreateScreenState
    extends State<AdminIntegrationCreateScreen> {
  final EmployeeApi _employeeApi = EmployeeApi.instance;

  final _formKey = GlobalKey<FormState>();
  final _jobCtrl = TextEditingController();

  List<_LookupItem> _employees = const [];
  List<String> _departments = const [];
  List<_LookupItem> _managers = const [];

  String? _selectedEmployeeId;
  String? _selectedDepartment;
  String? _selectedManagerId;

  DateTime _startDate = DateTime.now();

  bool _loadingLookups = true;
  bool _saving = false;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _loadLookups();
  }

  @override
  void dispose() {
    _jobCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadLookups() async {
    setState(() {
      _loadingLookups = true;
      _loadError = null;
    });

    try {
      final data = await _employeeApi.getIntegrationLookups();
      final employeesRaw = (data['employees'] as List?) ?? const [];
      final departmentsRaw = (data['departments'] as List?) ?? const [];
      final managersRaw = (data['managers'] as List?) ?? const [];

      final employees = employeesRaw
          .map((e) => Map<String, dynamic>.from(e as Map))
          .map(
            (e) => _LookupItem(
              id: (e['id'] ?? '').toString(),
              label: (e['name'] ?? '').toString(),
            ),
          )
          .where((e) => e.id.trim().isNotEmpty && e.label.trim().isNotEmpty)
          .toList();

      final departments = departmentsRaw
          .map((e) => e.toString().trim())
          .where((e) => e.isNotEmpty)
          .toList();

      final managers = managersRaw
          .map((e) => Map<String, dynamic>.from(e as Map))
          .map(
            (e) => _LookupItem(
              id: (e['id'] ?? '').toString(),
              label: (e['name'] ?? '').toString(),
            ),
          )
          .where((e) => e.id.trim().isNotEmpty && e.label.trim().isNotEmpty)
          .toList();

      if (!mounted) return;
      setState(() {
        _employees = employees;
        _departments = departments;
        _managers = managers;
        _selectedEmployeeId =
            employees.any((e) => e.id == _selectedEmployeeId)
                ? _selectedEmployeeId
                : (employees.isEmpty ? null : employees.first.id);
        _selectedDepartment =
            departments.contains(_selectedDepartment)
                ? _selectedDepartment
                : (departments.isEmpty ? null : departments.first);
        _selectedManagerId =
            managers.any((m) => m.id == _selectedManagerId)
                ? _selectedManagerId
                : (managers.isEmpty ? null : managers.first.id);
        _loadingLookups = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loadError = 'Erreur de chargement des listes';
        _loadingLookups = false;
      });
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _startDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );

    if (picked != null) {
      setState(() => _startDate = picked);
    }
  }

  String _fmtDate(DateTime d) {
    final day = d.day.toString().padLeft(2, '0');
    final month = d.month.toString().padLeft(2, '0');
    return '$day/$month/${d.year}';
  }

  Future<void> _submit() async {
    if (!OnboardingPermissions.canCreateOnboarding) return;
    if (_loadingLookups || _saving) return;
    if (!_formKey.currentState!.validate()) return;

    final employeeId = _selectedEmployeeId;
    final managerId = _selectedManagerId;
    final department = _selectedDepartment;
    final job = _jobCtrl.text.trim();

    if (employeeId == null ||
        managerId == null ||
        department == null ||
        job.isEmpty) {
      return;
    }

    setState(() => _saving = true);
    try {
      final created = await _employeeApi.createIntegration(
        employeeId: employeeId,
        managerId: managerId,
        jobTitle: job,
        department: department,
        startDate: _startDate,
      );

      if (!mounted) return;
      Navigator.of(context).pop<Integration>(created);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  InputDecoration _dec(String label) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: Color(0xFF9AB0CF)),
      filled: true,
      fillColor: const Color(0xFF101C31),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFF1A2A45)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFF1A2A45)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFF2E8BFF)),
      ),
    );
  }

  Widget _buildLookupDropdown({
    required String label,
    required List<_LookupItem> items,
    required String? value,
    required ValueChanged<String?> onChanged,
    String? emptyText,
  }) {
    final hasItems = items.isNotEmpty;
    return DropdownButtonFormField<String>(
      initialValue: (value != null && items.any((e) => e.id == value))
          ? value
          : null,
      isExpanded: true,
      dropdownColor: const Color(0xFF101C31),
      iconEnabledColor: const Color(0xFF9AB0CF),
      style: const TextStyle(color: Colors.white),
      decoration: _dec(label),
      items: items
          .map(
            (e) => DropdownMenuItem<String>(
              value: e.id,
              child: Text(
                e.label,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.white),
              ),
            ),
          )
          .toList(),
      onChanged: (_loadingLookups || !hasItems) ? null : onChanged,
      validator: (v) {
        if (!hasItems) return emptyText ?? 'Aucune donnee disponible';
        if (v == null || v.trim().isEmpty) return 'Champ obligatoire';
        return null;
      },
    );
  }

  Widget _buildStringDropdown({
    required String label,
    required List<String> items,
    required String? value,
    required ValueChanged<String?> onChanged,
    String? emptyText,
  }) {
    final hasItems = items.isNotEmpty;
    return DropdownButtonFormField<String>(
      initialValue: (value != null && items.contains(value)) ? value : null,
      isExpanded: true,
      dropdownColor: const Color(0xFF101C31),
      iconEnabledColor: const Color(0xFF9AB0CF),
      style: const TextStyle(color: Colors.white),
      decoration: _dec(label),
      items: items
          .map(
            (e) => DropdownMenuItem<String>(
              value: e,
              child: Text(
                e,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.white),
              ),
            ),
          )
          .toList(),
      onChanged: (_loadingLookups || !hasItems) ? null : onChanged,
      validator: (v) {
        if (!hasItems) return emptyText ?? 'Aucune donnee disponible';
        if (v == null || v.trim().isEmpty) return 'Champ obligatoire';
        return null;
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!OnboardingPermissions.isAdmin) {
      return const Scaffold(body: Center(child: Text('Acces refuse')));
    }

    return Scaffold(
      backgroundColor: const Color(0xFF081423),
      appBar: AppBar(
        backgroundColor: const Color(0xFF081423),
        elevation: 0,
        title: const Text(
          'Creer une integration',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
        ),
      ),
      body: _loadingLookups
          ? const Center(child: CircularProgressIndicator())
          : _loadError != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _loadError!,
                          style: const TextStyle(color: Colors.white),
                        ),
                        const SizedBox(height: 12),
                        ElevatedButton(
                          onPressed: _loadLookups,
                          child: const Text('Reessayer'),
                        ),
                      ],
                    ),
                  ),
                )
              : Form(
                  key: _formKey,
                  child: ListView(
                    padding: const EdgeInsets.all(12),
                    children: [
                      _buildLookupDropdown(
                        label: 'Employe',
                        items: _employees,
                        value: _selectedEmployeeId,
                        onChanged: (v) =>
                            setState(() => _selectedEmployeeId = v),
                        emptyText: 'Aucun employe disponible',
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _jobCtrl,
                        style: const TextStyle(color: Colors.white),
                        decoration: _dec('Poste (Job)'),
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) {
                            return 'Champ obligatoire';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      _buildStringDropdown(
                        label: 'Departement',
                        items: _departments,
                        value: _selectedDepartment,
                        onChanged: (v) =>
                            setState(() => _selectedDepartment = v),
                        emptyText: 'Aucun departement disponible',
                      ),
                      const SizedBox(height: 12),
                      _buildLookupDropdown(
                        label: 'Manager assigne',
                        items: _managers,
                        value: _selectedManagerId,
                        onChanged: (v) =>
                            setState(() => _selectedManagerId = v),
                        emptyText: 'Aucun manager disponible',
                      ),
                      const SizedBox(height: 12),
                      InkWell(
                        onTap: _pickDate,
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 14,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF101C31),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: const Color(0xFF1A2A45),
                            ),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.calendar_today_outlined,
                                color: Color(0xFF9AB0CF),
                                size: 18,
                              ),
                              const SizedBox(width: 10),
                              Text(
                                'Date de debut : ${_fmtDate(_startDate)}',
                                style: const TextStyle(color: Colors.white),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      SizedBox(
                        height: 50,
                        child: ElevatedButton(
                          onPressed: _saving ? null : _submit,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF2E8BFF),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: _saving
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child:
                                      CircularProgressIndicator(strokeWidth: 2),
                                )
                              : const Text(
                                  'Creer',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
    );
  }
}

class _LookupItem {
  final String id;
  final String label;
  const _LookupItem({required this.id, required this.label});
}
