import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../../../core/users_management_api.dart';
import '../../../models/department.dart';
import '../../../models/utilisateur.dart';
import 'admin_user_form_screen.dart';
import 'admin_users_filters_sheet.dart';

class AdminUsersScreen extends StatefulWidget {
  const AdminUsersScreen({super.key});

  @override
  State<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends State<AdminUsersScreen> {
  final _searchCtrl = TextEditingController();

  UserRole? _roleFilter;
  bool? _activeFilter; // null=all, true=active, false=inactive
  String? _departmentFilter; // departmentId (UUID), null = all

  bool _loading = false;

  DateTime? _createdFrom;
  DateTime? _createdTo;
  DateTime? _lastLoginFrom;
  DateTime? _lastLoginTo;

  List<Utilisateur> _users = [];
  List<Department> _departments = [];

  @override
  void initState() {
    super.initState();
    _loadInitial();
    _searchCtrl.addListener(() {
      // rafraîchir quand on tape
      Future.microtask(_refreshUsers);
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadInitial() async {
    await Future.wait([_refreshDepartments(), _refreshUsers()]);
  }

  Future<void> _refreshDepartments() async {
    try {
      final deps = await UsersManagementApi.fetchDepartments();
      if (!mounted) return;
      setState(() => _departments = deps);
    } on DioException catch (e) {
      final msg =
          e.response?.data?['message']?.toString() ??
          e.message ??
          'Erreur API (departments)';
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(msg)));
      }
    }
  }

  Future<void> _refreshUsers() async {
    setState(() => _loading = true);

    try {
      final all = await UsersManagementApi.adminFetchUsers();
      final q = _searchCtrl.text.trim().toLowerCase();

      final filtered = all.where((u) {
        if (q.isNotEmpty) {
          final hay = '${u.prenom} ${u.nom} ${u.email}'.toLowerCase();
          if (!hay.contains(q)) return false;
        }

        if (_roleFilter != null && u.role != _roleFilter) return false;
        if (_activeFilter != null && u.isActive != _activeFilter) return false;

        // Department filter compare ID <-> ID
        if (_departmentFilter != null && _departmentFilter!.trim().isNotEmpty) {
          final depId = (u.departmentId ?? '').trim();
          if (depId != _departmentFilter!.trim()) return false;
        }

        // NOTE: Filtres avancés (dates) pas encore branchés car le modèle Utilisateur
        // ne contient pas createdAt/lastLogin dans ton front actuellement.

        return true;
      }).toList();

      if (!mounted) return;
      setState(() => _users = filtered);
    } on DioException catch (e) {
      final msg =
          e.response?.data?['message']?.toString() ?? e.message ?? 'Erreur API';
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(msg)));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _roleLabel(UserRole r) => r.toString().split('.').last;
  String _activeLabel(bool v) => v ? 'Actif' : 'Inactif';

  Color _roleColor(UserRole r) {
    switch (r) {
      case UserRole.ADMIN:
        return const Color(0xFF2A7CFF);
      case UserRole.MANAGER:
        return const Color(0xFFA855F7);
      case UserRole.EMPLOYE:
        return const Color(0xFF22C55E);
      case UserRole.CANDIDAT:
        return const Color(0xFF94A3B8);
    }
  }

  String _departmentLabel(String? depId) {
    if (depId == null || depId.trim().isEmpty) return 'Département';
    for (final d in _departments) {
      if (d.id == depId) return d.name;
    }
    // fallback
    return depId;
  }

  String _departmentNameById(String? depId) {
    if (depId == null || depId.trim().isEmpty) return '';
    for (final d in _departments) {
      if (d.id == depId) return d.name;
    }
    return depId;
  }

  Future<void> _openAdvancedFilters() async {
    final result = await showModalBottomSheet<AdminUserAdvancedFiltersResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF0B1220),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (_) {
        return AdminUsersFiltersSheet(
          initial: AdminUserAdvancedFiltersResult(
            createdFrom: _createdFrom,
            createdTo: _createdTo,
            lastLoginFrom: _lastLoginFrom,
            lastLoginTo: _lastLoginTo,
            accessRole: _roleFilter,
          ),
        );
      },
    );

    if (result == null) return;

    setState(() {
      _createdFrom = result.createdFrom;
      _createdTo = result.createdTo;
      _lastLoginFrom = result.lastLoginFrom;
      _lastLoginTo = result.lastLoginTo;
      _roleFilter = result.accessRole;
    });

    _refreshUsers();
  }

  Future<void> _openCreate() async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const AdminUserFormScreen()),
    );
    if (saved == true) {
      await _refreshDepartments();
      _refreshUsers();
    }
  }

  Future<void> _openEdit(Utilisateur user) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => AdminUserFormScreen(user: user)),
    );
    if (saved == true) {
      await _refreshDepartments();
      _refreshUsers();
    }
  }

  Future<void> _confirmDelete(Utilisateur user) async {
    final ok = await showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (_) {
        return AlertDialog(
          backgroundColor: const Color(0xFF0F1B2E),
          title: const Text(
            'Supprimer utilisateur',
            style: TextStyle(color: Colors.white),
          ),
          content: Text(
            'Voulez-vous supprimer ${user.prenom} ${user.nom} ?',
            style: TextStyle(color: Colors.white70),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text(
                'Annuler',
                style: TextStyle(color: Colors.white70),
              ),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFEF4444),
                foregroundColor: Colors.white,
              ),
              child: const Text('Supprimer'),
            ),
          ],
        );
      },
    );

    if (ok != true) return;

    try {
      await UsersManagementApi.adminDeleteUserApi(user.id);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Utilisateur supprimé')));
      _refreshUsers();
    } on DioException catch (e) {
      final msg =
          e.response?.data?['message']?.toString() ??
          e.message ??
          'Suppression impossible';
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0B1220),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0B1220),
        title: const Text('Gestion Utilisateurs'),
        actions: [
          IconButton(
            onPressed: _openCreate,
            icon: const Icon(Icons.add_circle_outline),
            tooltip: 'Créer',
          ),
          IconButton(
            onPressed: () async {
              await _refreshDepartments();
              _refreshUsers();
            },
            icon: const Icon(Icons.refresh),
            tooltip: 'Rafraîchir',
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'fab_admin_users',
        onPressed: _openCreate,
        backgroundColor: const Color(0xFF2A7CFF),
        child: const Icon(Icons.add),
      ),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
        child: Column(
          children: [
            _SearchBar(controller: _searchCtrl),
            const SizedBox(height: 10),

            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _FilterChip(
                    label: _roleFilter == null
                        ? 'Rôle'
                        : _roleLabel(_roleFilter!),
                    selected: _roleFilter != null,
                    onTap: () async {
                      final r = await _pickRole(context, _roleFilter);
                      setState(() => _roleFilter = r);
                      _refreshUsers();
                    },
                  ),
                  const SizedBox(width: 8),
                  _FilterChip(
                    label: _activeFilter == null
                        ? 'Statut'
                        : _activeLabel(_activeFilter!),
                    selected: _activeFilter != null,
                    onTap: () async {
                      final v = await _pickStatus(context, _activeFilter);
                      setState(() => _activeFilter = v);
                      _refreshUsers();
                    },
                  ),
                  const SizedBox(width: 8),
                  _FilterChip(
                    label: _departmentLabel(_departmentFilter),
                    selected:
                        _departmentFilter != null &&
                        _departmentFilter!.isNotEmpty,
                    onTap: () async {
                      final depId = await _pickDepartmentId(
                        context,
                        _departmentFilter,
                        _departments,
                      );
                      setState(() => _departmentFilter = depId);
                      _refreshUsers();
                    },
                  ),
                  const SizedBox(width: 8),
                  _FilterChip(
                    label: 'Filtres avancés',
                    selected:
                        _createdFrom != null ||
                        _createdTo != null ||
                        _lastLoginFrom != null ||
                        _lastLoginTo != null,
                    onTap: _openAdvancedFilters,
                    leading: Icons.tune,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            if (_loading) ...[
              const SizedBox(height: 24),
              const Center(child: CircularProgressIndicator()),
              const SizedBox(height: 24),
            ],

            Expanded(
              child: ListView.separated(
                itemCount: _users.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final u = _users[index];

                  final depName = _departmentNameById(u.departmentId);
                  final active = u.isActive;

                  final badge = _roleLabel(u.role);
                  final badgeColor = _roleColor(u.role);

                  return _UserCard(
                    user: u,
                    department: depName,
                    isActive: active,
                    badge: badge,
                    badgeColor: badgeColor,
                    onTap: () => _openEdit(u),
                    onEdit: () => _openEdit(u),
                    onDelete: () => _confirmDelete(u),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------
// UI pieces
// ---------------------------

class _SearchBar extends StatelessWidget {
  final TextEditingController controller;
  const _SearchBar({required this.controller});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 46,
      decoration: BoxDecoration(
        color: const Color(0xFF0F1B2E),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
      ),
      child: Row(
        children: [
          const SizedBox(width: 12),
          Icon(Icons.search, color: Colors.white.withOpacity(0.6)),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: controller,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'Rechercher nom ou email...',
                hintStyle: TextStyle(color: Colors.white.withOpacity(0.35)),
                border: InputBorder.none,
              ),
            ),
          ),
          if (controller.text.isNotEmpty)
            IconButton(
              onPressed: () => controller.clear(),
              icon: Icon(Icons.close, color: Colors.white.withOpacity(0.6)),
            ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? leading;

  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.leading,
  });

  @override
  Widget build(BuildContext context) {
    final bg = selected ? const Color(0xFF123A6B) : const Color(0xFF0F1B2E);
    final border = selected
        ? const Color(0xFF2A7CFF)
        : Colors.white.withOpacity(0.06);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: border),
        ),
        child: Row(
          children: [
            if (leading != null) ...[
              Icon(leading, size: 16, color: Colors.white.withOpacity(0.8)),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 12,
              ),
            ),
            const SizedBox(width: 6),
            Icon(
              Icons.keyboard_arrow_down,
              size: 18,
              color: Colors.white.withOpacity(0.7),
            ),
          ],
        ),
      ),
    );
  }
}

class _UserCard extends StatelessWidget {
  final Utilisateur user;
  final String department;
  final bool isActive;
  final String badge;
  final Color badgeColor;

  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _UserCard({
    required this.user,
    required this.department,
    required this.isActive,
    required this.badge,
    required this.badgeColor,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final name = '${user.prenom} ${user.nom}'.trim();
    final email = user.email;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFF0F1B2E),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white.withOpacity(0.06)),
        ),
        child: Row(
          children: [
            Stack(
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: const Color(0xFF13243D),
                  child: Text(
                    (user.prenom.isNotEmpty ? user.prenom[0] : user.nom[0])
                        .toUpperCase(),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: isActive
                          ? const Color(0xFF22C55E)
                          : const Color(0xFFEF4444),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: const Color(0xFF0F1B2E),
                        width: 2,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(width: 10),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: badgeColor.withOpacity(0.18),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: badgeColor.withOpacity(0.35),
                          ),
                        ),
                        child: Text(
                          badge,
                          style: TextStyle(
                            color: badgeColor,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          email,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.55),
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (department.trim().isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      department,
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.45),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ],
              ),
            ),

            IconButton(
              tooltip: 'Modifier',
              onPressed: onEdit,
              icon: Icon(
                Icons.edit_outlined,
                color: Colors.white.withOpacity(0.8),
              ),
            ),
            IconButton(
              tooltip: 'Supprimer',
              onPressed: onDelete,
              icon: const Icon(Icons.delete_outline, color: Color(0xFFEF4444)),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------
// Pickers helpers
// ---------------------------

Future<UserRole?> _pickRole(BuildContext context, UserRole? current) async {
  return showModalBottomSheet<UserRole?>(
    context: context,
    backgroundColor: const Color(0xFF0B1220),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
    ),
    builder: (_) {
      return SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 10),
            const Text(
              'Rôle',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            ListTile(
              title: const Text('Tous', style: TextStyle(color: Colors.white)),
              onTap: () => Navigator.pop(context, null),
            ),
            ...UserRole.values.map((r) {
              return ListTile(
                title: Text(
                  r.toString().split('.').last,
                  style: const TextStyle(color: Colors.white),
                ),
                trailing: (current == r)
                    ? const Icon(Icons.check, color: Color(0xFF2A7CFF))
                    : null,
                onTap: () => Navigator.pop(context, r),
              );
            }),
            const SizedBox(height: 10),
          ],
        ),
      );
    },
  );
}

Future<bool?> _pickStatus(BuildContext context, bool? current) async {
  return showModalBottomSheet<bool?>(
    context: context,
    backgroundColor: const Color(0xFF0B1220),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
    ),
    builder: (_) {
      return SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 10),
            const Text(
              'Statut',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            ListTile(
              title: const Text('Tous', style: TextStyle(color: Colors.white)),
              onTap: () => Navigator.pop(context, null),
            ),
            ListTile(
              title: const Text('Actif', style: TextStyle(color: Colors.white)),
              trailing: (current == true)
                  ? const Icon(Icons.check, color: Color(0xFF2A7CFF))
                  : null,
              onTap: () => Navigator.pop(context, true),
            ),
            ListTile(
              title: const Text(
                'Inactif',
                style: TextStyle(color: Colors.white),
              ),
              trailing: (current == false)
                  ? const Icon(Icons.check, color: Color(0xFF2A7CFF))
                  : null,
              onTap: () => Navigator.pop(context, false),
            ),
            const SizedBox(height: 10),
          ],
        ),
      );
    },
  );
}

Future<String?> _pickDepartmentId(
  BuildContext context,
  String? currentId,
  List<Department> deps,
) async {
  return showModalBottomSheet<String?>(
    context: context,
    backgroundColor: const Color(0xFF0B1220),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
    ),
    builder: (_) {
      return SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 10),
            const Text(
              'Département',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            ListTile(
              title: const Text('Tous', style: TextStyle(color: Colors.white)),
              onTap: () => Navigator.pop(context, null),
            ),
            ...deps.map((d) {
              final sel = (currentId ?? '') == d.id;
              return ListTile(
                title: Text(
                  d.name,
                  style: const TextStyle(color: Colors.white),
                ),
                trailing: sel
                    ? const Icon(Icons.check, color: Color(0xFF2A7CFF))
                    : null,
                onTap: () => Navigator.pop(context, d.id),
              );
            }),
            const SizedBox(height: 10),
          ],
        ),
      );
    },
  );
}
