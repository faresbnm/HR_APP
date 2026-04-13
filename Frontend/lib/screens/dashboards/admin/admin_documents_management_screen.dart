import 'package:flutter/material.dart';

import '../../../core/auth_storage.dart';
import '../../../core/documents_api.dart';
import '../../../core/file_actions.dart';
import '../../../core/users_management_api.dart';
import '../../../models/utilisateur.dart';

class AdminDocumentsManagementScreen extends StatefulWidget {
  const AdminDocumentsManagementScreen({super.key});

  @override
  State<AdminDocumentsManagementScreen> createState() =>
      _AdminDocumentsManagementScreenState();
}

class _AdminDocumentsManagementScreenState
    extends State<AdminDocumentsManagementScreen> {
  static const _bg = Color(0xFF0B1220);
  static const _card = Color(0xFF0F1B2E);
  static const _muted = Color(0xFF8FA3BF);
  static const _accent = Color(0xFF4DA3FF);

  bool _loading = true;
  bool _uploading = false;
  List<Utilisateur> _employees = const [];
  List<ProfileDocument> _docs = const [];
  String _kindFilter = 'all';
  String? _employeeFilterId;
  String _uploadKind = 'payslip';
  String? _uploadEmployeeId;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final isManager = AuthStorage.currentUser?.role == UserRole.MANAGER;
      final managerDepartmentId =
          (AuthStorage.currentUser?.departmentId ?? '').trim();
      final users = await UsersManagementApi.adminFetchUsers();
      final employees = users.where((u) {
        if (u.role != UserRole.EMPLOYE) return false;
        if (!isManager) return true;
        return managerDepartmentId.isNotEmpty &&
            (u.departmentId ?? '').trim() == managerDepartmentId;
      }).toList()
        ..sort(
          (a, b) => ('${a.prenom} ${a.nom}').toLowerCase().compareTo(
            ('${b.prenom} ${b.nom}').toLowerCase(),
          ),
        );
      final filterKind = _kindFilter == 'all' ? null : _kindFilter;
      final docs = await DocumentsApi.instance.list(
        ownerId: _employeeFilterId,
        kind: filterKind,
      );
      final allowedOwnerIds = employees.map((e) => e.id).toSet();
      final filtered =
          docs
              .where((d) => !isManager || allowedOwnerIds.contains(d.ownerId))
              .where((d) => d.kind == 'payslip' || d.kind == 'shared_document')
              .toList()
            ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      if (!mounted) return;
      setState(() {
        _employees = employees;
        _docs = filtered;
        _uploadEmployeeId ??= employees.isEmpty ? null : employees.first.id;
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _employeeName(String? userId) {
    if (userId == null) return 'Employe';
    Utilisateur? u;
    for (final e in _employees) {
      if (e.id == userId) {
        u = e;
        break;
      }
    }
    if (u == null) return userId;
    final full = '${u.prenom} ${u.nom}'.trim();
    return full.isEmpty ? u.email : full;
  }

  String _kindLabel(String kind) {
    switch (kind) {
      case 'payslip':
        return 'Bulletin de paie';
      case 'shared_document':
        return 'Document partage';
      default:
        return kind;
    }
  }

  Future<void> _upload() async {
    final employeeId = _uploadEmployeeId;
    if (employeeId == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Selectionnez un employe.')));
      return;
    }
    final picked = await FileActions.pickDocument();
    if (picked == null || !mounted) return;

    setState(() => _uploading = true);
    try {
      await DocumentsApi.instance.upload(
        bytes: picked.bytes,
        filename: picked.name,
        kind: _uploadKind,
        ownerId: employeeId,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Document envoye.')));
      await _load();
    } on DocumentsApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<void> _download(ProfileDocument doc) async {
    try {
      final bytes = await DocumentsApi.instance.downloadBytes(doc.id);
      await FileActions.download(doc.copyWith(bytes: bytes));
    } on DocumentsApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        title: const Text('Documents Employes'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: _accent))
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: _card,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.white12),
                    ),
                    child: Column(
                      children: [
                        DropdownButtonFormField<String>(
                          initialValue: _uploadKind,
                          dropdownColor: _card,
                          decoration: const InputDecoration(
                            labelText: 'Type a envoyer',
                            labelStyle: TextStyle(color: _muted),
                          ),
                          items: const [
                            DropdownMenuItem(
                              value: 'payslip',
                              child: Text('Bulletin de paie'),
                            ),
                            DropdownMenuItem(
                              value: 'shared_document',
                              child: Text('Document partage'),
                            ),
                          ],
                          onChanged: (v) {
                            if (v != null) setState(() => _uploadKind = v);
                          },
                        ),
                        const SizedBox(height: 10),
                        DropdownButtonFormField<String>(
                          initialValue: _uploadEmployeeId,
                          dropdownColor: _card,
                          decoration: const InputDecoration(
                            labelText: 'Employe',
                            labelStyle: TextStyle(color: _muted),
                          ),
                          items: _employees
                              .map(
                                (e) => DropdownMenuItem(
                                  value: e.id,
                                  child: Text(_employeeName(e.id)),
                                ),
                              )
                              .toList(),
                          onChanged: (v) =>
                              setState(() => _uploadEmployeeId = v),
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            onPressed: _uploading ? null : _upload,
                            icon: _uploading
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(Icons.upload_file_rounded),
                            label: const Text('Ajouter un document'),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: _kindFilter,
                          dropdownColor: _card,
                          decoration: const InputDecoration(
                            labelText: 'Filtre type',
                            labelStyle: TextStyle(color: _muted),
                          ),
                          items: const [
                            DropdownMenuItem(value: 'all', child: Text('Tous')),
                            DropdownMenuItem(
                              value: 'payslip',
                              child: Text('Bulletins'),
                            ),
                            DropdownMenuItem(
                              value: 'shared_document',
                              child: Text('Partages'),
                            ),
                          ],
                          onChanged: (v) {
                            if (v == null) return;
                            setState(() => _kindFilter = v);
                            _load();
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: DropdownButtonFormField<String?>(
                          initialValue: _employeeFilterId,
                          dropdownColor: _card,
                          decoration: const InputDecoration(
                            labelText: 'Filtre employe',
                            labelStyle: TextStyle(color: _muted),
                          ),
                          items: [
                            const DropdownMenuItem<String?>(
                              value: null,
                              child: Text('Tous'),
                            ),
                            ..._employees.map(
                              (e) => DropdownMenuItem<String?>(
                                value: e.id,
                                child: Text(_employeeName(e.id)),
                              ),
                            ),
                          ],
                          onChanged: (v) {
                            setState(() => _employeeFilterId = v);
                            _load();
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (_docs.isEmpty)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.only(top: 30),
                        child: Text(
                          'Aucun document.',
                          style: TextStyle(color: _muted),
                        ),
                      ),
                    ),
                  ..._docs.map(
                    (d) => Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: _card,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.white12),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.description_rounded, color: _accent),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  d.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${_kindLabel(d.kind)} • ${_employeeName(d.ownerId)}',
                                  style: const TextStyle(
                                    color: _muted,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: () => _download(d),
                            icon: const Icon(
                              Icons.download_rounded,
                              color: _accent,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
