import 'package:flutter/material.dart';

import '../../../core/api_client.dart';
import '../../../core/auth_storage.dart';
import '../../../core/role_guard.dart';
import '../../../core/users_management_api.dart';
import '../../../models/integration.dart';
import '../../../models/utilisateur.dart';
import 'admin_integration_create_screen.dart';
import 'admin_integration_detail_screen.dart';

class AdminIntegrationsScreen extends StatefulWidget {
  const AdminIntegrationsScreen({super.key});

  @override
  State<AdminIntegrationsScreen> createState() => _AdminIntegrationsScreenState();
}

class _AdminIntegrationsScreenState extends State<AdminIntegrationsScreen> {
  static const _bg = Color(0xFF111821);
  static const _card = Color(0xFF101F2A);
  static const _primary = Color(0xFF1978E5);
  static const _muted = Color(0xFF94A3B8);

  final ApiClient _api = ApiClient.instance;
  final _searchCtrl = TextEditingController();

  bool _loading = true;
  List<Integration> _items = const [];
  _OnboardingFilter _filter = _OnboardingFilter.all;

  @override
  void initState() {
    super.initState();
    _searchCtrl.addListener(() => setState(() {}));
    _load();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (!OnboardingPermissions.isAdmin) {
      if (!mounted) return;
      setState(() {
        _items = const [];
        _loading = false;
      });
      return;
    }

    setState(() => _loading = true);
    var list = await _api.getIntegrations();
    final isManager = AuthStorage.currentUser?.role == UserRole.MANAGER;
    if (isManager) {
      final managerDepartmentId =
          (AuthStorage.currentUser?.departmentId ?? '').trim();
      if (managerDepartmentId.isEmpty) {
        list = const [];
      } else {
        try {
          final users = await UsersManagementApi.adminFetchUsers();
          final employeeDepartmentById = <String, String>{};
          for (final u in users) {
            if (u.role != UserRole.EMPLOYE) continue;
            employeeDepartmentById[u.id] = (u.departmentId ?? '').trim();
          }
          list = list.where((it) {
            final employeeId = (it.employeeId ?? '').trim();
            if (employeeId.isEmpty) return false;
            return employeeDepartmentById[employeeId] == managerDepartmentId;
          }).toList();
        } catch (_) {
          list = const [];
        }
      }
    }
    if (!mounted) return;
    setState(() {
      _items = list;
      _loading = false;
    });
  }

  Future<void> _openCreate() async {
    if (!OnboardingPermissions.canCreateOnboarding) return;
    final created = await Navigator.of(context).push<Integration>(
      MaterialPageRoute(builder: (_) => const AdminIntegrationCreateScreen()),
    );
    if (created != null) {
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Onboarding cree avec succes')),
      );
    }
  }

  Future<void> _openDetail(Integration item) async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => AdminIntegrationDetailScreen(integrationId: item.id),
      ),
    );
    await _load();
  }

  List<Integration> get _filteredItems {
    final q = _searchCtrl.text.trim().toLowerCase();
    return _items.where((it) {
      final bucket = _bucketOf(it);
      final hitFilter = switch (_filter) {
        _OnboardingFilter.all => true,
        _OnboardingFilter.toStart => bucket == _OnboardingFilter.toStart,
        _OnboardingFilter.inProgress => bucket == _OnboardingFilter.inProgress,
        _OnboardingFilter.done => bucket == _OnboardingFilter.done,
      };
      final blob = '${it.employeeName} ${it.jobTitle} ${it.department}'.toLowerCase();
      final hitSearch = q.isEmpty || blob.contains(q);
      return hitFilter && hitSearch;
    }).toList();
  }

  _OnboardingFilter _bucketOf(Integration it) {
    if (it.status == IntegrationStatus.termine || it.progressPercent >= 100) {
      return _OnboardingFilter.done;
    }
    if (it.progressPercent <= 0) {
      return _OnboardingFilter.toStart;
    }
    return _OnboardingFilter.inProgress;
  }

  @override
  Widget build(BuildContext context) {
    if (!OnboardingPermissions.isAdmin) {
      return const Scaffold(body: Center(child: Text('Acces refuse')));
    }

    return Scaffold(
      backgroundColor: _bg,
      floatingActionButton: FloatingActionButton(
        onPressed: _openCreate,
        backgroundColor: _primary,
        child: const Icon(Icons.add_rounded, color: Colors.white),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _load,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 90),
            children: [
              _header(),
              const SizedBox(height: 12),
              _searchField(),
              const SizedBox(height: 10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _filterChip('Tous', _OnboardingFilter.all),
                    const SizedBox(width: 8),
                    _filterChip('A demarrer', _OnboardingFilter.toStart),
                    const SizedBox(width: 8),
                    _filterChip('En cours', _OnboardingFilter.inProgress),
                    const SizedBox(width: 8),
                    _filterChip('Termine', _OnboardingFilter.done),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              if (_loading)
                const Padding(
                  padding: EdgeInsets.only(top: 30),
                  child: Center(child: CircularProgressIndicator(color: _primary)),
                )
              else if (_filteredItems.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(top: 30),
                  child: Center(child: Text('Aucun onboarding trouve', style: TextStyle(color: _muted))),
                )
              else
                ..._filteredItems.map(_onboardingCard),
            ],
          ),
        ),
      ),
    );
  }

  Widget _header() {
    return Row(
      children: [
        const Expanded(
          child: Text(
            'Onboarding Admin',
            style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800),
          ),
        ),
      ],
    );
  }

  Widget _searchField() {
    return TextField(
      controller: _searchCtrl,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        hintText: 'Rechercher un employe...',
        hintStyle: const TextStyle(color: _muted),
        prefixIcon: const Icon(Icons.search_rounded, color: _muted),
        filled: true,
        fillColor: _card,
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.white12),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: _primary),
        ),
      ),
    );
  }

  Widget _filterChip(String label, _OnboardingFilter v) {
    final selected = _filter == v;
    return ChoiceChip(
      selected: selected,
      showCheckmark: false,
      label: Text(label),
      labelStyle: TextStyle(
        color: selected ? Colors.white : Colors.white70,
        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
      ),
      selectedColor: _primary,
      backgroundColor: _card,
      side: const BorderSide(color: Colors.white12),
      onSelected: (_) => setState(() => _filter = v),
    );
  }

  Widget _onboardingCard(Integration it) {
    final style = _statusStyle(it);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: _primary.withValues(alpha: 0.2),
                child: Text(_initials(it.employeeName), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(it.employeeName, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                    Text(it.jobTitle, style: const TextStyle(color: _muted, fontSize: 12)),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(color: style.$1, borderRadius: BorderRadius.circular(999)),
                child: Text(style.$2, style: TextStyle(color: style.$3, fontSize: 10, fontWeight: FontWeight.w700)),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Text('Debut: ${_fmtDate(it.startDate)}', style: const TextStyle(color: _muted, fontSize: 12)),
              const Spacer(),
              Text('${it.progressPercent}%', style: const TextStyle(color: _primary, fontSize: 12, fontWeight: FontWeight.w700)),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              minHeight: 6,
              value: (it.progressPercent.clamp(0, 100)) / 100,
              backgroundColor: const Color(0xFF1E293B),
              valueColor: AlwaysStoppedAnimation<Color>(style.$3),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: () => _openDetail(it),
              child: const Text('Voir detail'),
            ),
          ),
        ],
      ),
    );
  }

  (Color, String, Color) _statusStyle(Integration it) {
    final b = _bucketOf(it);
    switch (b) {
      case _OnboardingFilter.toStart:
        return (const Color(0xFF334155), 'A DEMARRER', const Color(0xFFCBD5E1));
      case _OnboardingFilter.inProgress:
        return (_primary.withValues(alpha: 0.2), 'EN COURS', _primary);
      case _OnboardingFilter.done:
        return (const Color(0xFF22C55E).withValues(alpha: 0.2), 'TERMINE', const Color(0xFF22C55E));
      case _OnboardingFilter.all:
        return (_primary.withValues(alpha: 0.2), 'EN COURS', _primary);
    }
  }

  String _fmtDate(DateTime d) {
    final dd = d.day.toString().padLeft(2, '0');
    final mm = d.month.toString().padLeft(2, '0');
    return '$dd/$mm/${d.year}';
  }

  String _initials(String name) {
    final p = name.trim().split(RegExp(r'\\s+')).where((e) => e.isNotEmpty).toList();
    if (p.isEmpty) return 'U';
    if (p.length == 1) return p.first[0].toUpperCase();
    return (p[0][0] + p[1][0]).toUpperCase();
  }
}

enum _OnboardingFilter {
  all,
  toStart,
  inProgress,
  done,
}

