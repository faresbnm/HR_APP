import 'package:flutter/material.dart';

import '../../../core/api_client.dart';
import '../../../core/auth_storage.dart';
import '../../../core/users_management_api.dart';
import '../../../models/demande.dart';
import '../../../models/utilisateur.dart';
import 'admin_request_detail_screen.dart';

class AdminRequestsListScreen extends StatefulWidget {
  final DemandeType? initialType;
  final String? initialCategory;

  const AdminRequestsListScreen({
    super.key,
    this.initialType,
    this.initialCategory,
  });

  @override
  State<AdminRequestsListScreen> createState() =>
      _AdminRequestsListScreenState();
}

class _AdminRequestsListScreenState extends State<AdminRequestsListScreen> {
  static const _bg = Color(0xFF0B141B);
  static const _card = Color(0xFF0E1B24);
  static const _muted = Color(0xFF7D8A97);
  static const _primary = Color(0xFF1FB6FF);

  final _searchCtrl = TextEditingController();
  final _api = ApiClient.instance;

  int _tab = 0; // 0 pending, 1 approved, 2 rejected
  bool _loading = true;
  List<Demande> _all = const [];
  Map<String, Utilisateur> _usersById = const {};
  DemandeType? _type;
  String? _category;
  DemandePriorite? _prio;
  DateTime? _from;
  DateTime? _to;
  String _employeeQuery = '';

  @override
  void initState() {
    super.initState();
    _type = widget.initialType;
    _category = widget.initialCategory;
    _load();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (mounted) {
      setState(() {
        _loading = true;
      });
    }
    try {
      final demandes = await _api.fetchAllDemandes();
      List<Utilisateur> users = const [];
      try {
        users = await UsersManagementApi.adminFetchUsers();
      } catch (_) {}
      if (!mounted) return;
      setState(() {
        _all = demandes;
        _usersById = {for (final u in users) u.id: u};
      });
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  String _typeLabel(DemandeType t) {
    switch (t) {
      case DemandeType.CONGE:
      case DemandeType.REPLANIFICATION_ENTRETIEN:
        return 'Conges';
      case DemandeType.ACCES_COMPTE_EMPLOYE:
        return 'Acces compte';
      case DemandeType.CANDIDATURE:
        return 'Candidature';
      case DemandeType.NOTE_FRAIS:
      case DemandeType.CONTRAT:
        return 'Note de frais';
      case DemandeType.GENERAL:
      case DemandeType.AUTRE:
        return 'General';
    }
  }

  String _categoryLabel(Demande d) {
    if (d.type != DemandeType.AUTRE && d.type != DemandeType.GENERAL) {
      return _typeLabel(d.type);
    }
    final text = '${d.titre} ${d.description}'.toLowerCase();
    if (text.contains('conge') ||
        text.contains('vacance') ||
        text.contains('absence')) {
      return 'Conges';
    }
    if (text.contains('frais') ||
        text.contains('montant declare') ||
        text.contains('note de frais')) {
      return 'Note de frais';
    }
    return 'General';
  }

  String _prioLabel(DemandePriorite p) {
    switch (p) {
      case DemandePriorite.BASSE:
        return 'Basse';
      case DemandePriorite.NORMALE:
        return 'Normale';
      case DemandePriorite.HAUTE:
        return 'Haute';
    }
  }

  DemandeStatut _tabToStatus() {
    switch (_tab) {
      case 0:
        return DemandeStatut.EN_ATTENTE;
      case 1:
        return DemandeStatut.APPROUVEE;
      default:
        return DemandeStatut.REJETEE;
    }
  }

  bool _inRange(DateTime? date) {
    if (date == null) return true;
    if (_from != null &&
        date.isBefore(DateTime(_from!.year, _from!.month, _from!.day))) {
      return false;
    }
    if (_to != null &&
        date.isAfter(DateTime(_to!.year, _to!.month, _to!.day, 23, 59, 59))) {
      return false;
    }
    return true;
  }

  List<Demande> _filtered() {
    final status = _tabToStatus();
    final query = _searchCtrl.text.trim().toLowerCase();
    final employeeQuery = _employeeQuery.trim().toLowerCase();
    final isManager = AuthStorage.currentUser?.role == UserRole.MANAGER;
    final managerDepartmentId =
        (AuthStorage.currentUser?.departmentId ?? '').trim();

    return _all.where((d) {
      if (isManager) {
        if (managerDepartmentId.isEmpty) return false;
        final requester = _usersById[d.requesterUserId];
        if (requester == null || requester.role != UserRole.EMPLOYE) {
          return false;
        }
        if ((requester.departmentId ?? '').trim() != managerDepartmentId) {
          return false;
        }
      }

      if (d.statut != status) return false;
      if (_type != null && d.type != _type) return false;
      if (_category != null && _categoryLabel(d) != _category) return false;
      if (_prio != null && d.priorite != _prio) return false;
      if (!_inRange(d.dateDebut)) return false;

      final name = _requesterDisplayName(d.requesterUserId).toLowerCase();
      final email = _usersById[d.requesterUserId]?.email.toLowerCase() ?? '';
      final username = _usernameFromEmail(email);
      final searchableUser = '$name $email $username'.trim();

      if (query.isNotEmpty &&
          !d.titre.toLowerCase().contains(query) &&
          !d.description.toLowerCase().contains(query) &&
          !searchableUser.contains(query) &&
          !d.id.toLowerCase().contains(query)) {
        return false;
      }

      if (employeeQuery.isNotEmpty && !searchableUser.contains(employeeQuery)) {
        return false;
      }

      return true;
    }).toList()..sort((a, b) => _lastUpdate(b).compareTo(_lastUpdate(a)));
  }

  DateTime _lastUpdate(Demande d) {
    if (d.historique.isEmpty) return DateTime.fromMillisecondsSinceEpoch(0);
    return d.historique.last.date;
  }

  String _requesterDisplayName(String requesterUserId) {
    final user = _usersById[requesterUserId];
    if (user == null) return 'Utilisateur';
    final fullName = '${user.prenom} ${user.nom}'.trim();
    if (fullName.isNotEmpty) return fullName;
    final email = user.email.trim();
    if (email.isNotEmpty) return _usernameFromEmail(email);
    return 'Utilisateur';
  }

  String _usernameFromEmail(String email) {
    final raw = email.trim();
    if (raw.isEmpty) return '';
    final idx = raw.indexOf('@');
    if (idx <= 0) return raw;
    return raw.substring(0, idx);
  }

  Future<void> _openFilters() async {
    DemandeType? type = _type;
    DemandePriorite? prio = _prio;
    DateTime? from = _from;
    DateTime? to = _to;
    final employeeCtrl = TextEditingController(text: _employeeQuery);

    await showModalBottomSheet(
      context: context,
      backgroundColor: _card,
      isScrollControlled: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheet) {
            return Padding(
              padding: EdgeInsets.only(
                left: 16,
                right: 16,
                top: 16,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 16,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Filtrage avance',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<DemandeType>(
                    initialValue: type,
                    dropdownColor: _card,
                    decoration: InputDecoration(
                      labelText: 'Type',
                      labelStyle: const TextStyle(color: _muted),
                      filled: true,
                      fillColor: _bg,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    items: [
                      for (final item in DemandeType.values)
                        DropdownMenuItem(
                          value: item,
                          child: Text(
                            _typeLabel(item),
                            style: const TextStyle(color: Colors.white),
                          ),
                        ),
                    ],
                    onChanged: (value) => setSheet(() => type = value),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<DemandePriorite>(
                    initialValue: prio,
                    dropdownColor: _card,
                    decoration: InputDecoration(
                      labelText: 'Priorite',
                      labelStyle: const TextStyle(color: _muted),
                      filled: true,
                      fillColor: _bg,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    items: [
                      for (final item in DemandePriorite.values)
                        DropdownMenuItem(
                          value: item,
                          child: Text(
                            _prioLabel(item),
                            style: const TextStyle(color: Colors.white),
                          ),
                        ),
                    ],
                    onChanged: (value) => setSheet(() => prio = value),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: employeeCtrl,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      labelText: 'Employe / Demandeur',
                      labelStyle: const TextStyle(color: _muted),
                      filled: true,
                      fillColor: _bg,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () async {
                            final picked = await showDatePicker(
                              context: context,
                              initialDate: from ?? DateTime.now(),
                              firstDate: DateTime(2020),
                              lastDate: DateTime(2100),
                            );
                            if (picked != null) setSheet(() => from = picked);
                          },
                          child: Text(
                            from == null
                                ? 'Date debut'
                                : '${from!.day}/${from!.month}/${from!.year}',
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () async {
                            final picked = await showDatePicker(
                              context: context,
                              initialDate: to ?? (from ?? DateTime.now()),
                              firstDate: DateTime(2020),
                              lastDate: DateTime(2100),
                            );
                            if (picked != null) setSheet(() => to = picked);
                          },
                          child: Text(
                            to == null
                                ? 'Date fin'
                                : '${to!.day}/${to!.month}/${to!.year}',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () {
                            setSheet(() {
                              type = null;
                              prio = null;
                              from = null;
                              to = null;
                              employeeCtrl.clear();
                            });
                          },
                          child: const Text('Reinitialiser'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () {
                            setState(() {
                              _type = type;
                              _prio = prio;
                              _from = from;
                              _to = to;
                              _employeeQuery = employeeCtrl.text;
                            });
                            Navigator.pop(ctx);
                          },
                          child: const Text('Appliquer'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
    employeeCtrl.dispose();
  }

  Widget _tabs(int pending, int approved, int rejected) {
    Widget chip(String label, bool active, VoidCallback onTap) {
      return Expanded(
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              color: active ? const Color(0xFF122B3A) : _card,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: active ? Colors.white24 : Colors.white12,
              ),
            ),
            child: Center(
              child: Text(
                label,
                style: TextStyle(
                  color: active ? Colors.white : Colors.white70,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Row(
      children: [
        chip(
          'En attente ($pending)',
          _tab == 0,
          () => setState(() => _tab = 0),
        ),
        const SizedBox(width: 10),
        chip(
          'Approuvees ($approved)',
          _tab == 1,
          () => setState(() => _tab = 1),
        ),
        const SizedBox(width: 10),
        chip('Rejetees ($rejected)', _tab == 2, () => setState(() => _tab = 2)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final pending = _all
        .where((d) => d.statut == DemandeStatut.EN_ATTENTE)
        .length;
    final approved = _all
        .where((d) => d.statut == DemandeStatut.APPROUVEE)
        .length;
    final rejected = _all
        .where((d) => d.statut == DemandeStatut.REJETEE)
        .length;
    final list = _filtered();

    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        title: const Text(
          'Demandes',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
        actions: [
          IconButton(
            tooltip: 'Filtrage avance',
            onPressed: _openFilters,
            icon: const Icon(Icons.tune),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: _primary))
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 20),
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: _card,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: Colors.white12),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.search, color: _muted),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: _searchCtrl,
                            style: const TextStyle(color: Colors.white),
                            decoration: const InputDecoration(
                              hintText: 'Rechercher demandes ou employes',
                              hintStyle: TextStyle(color: _muted),
                              border: InputBorder.none,
                            ),
                            onChanged: (_) => setState(() {}),
                          ),
                        ),
                        if (_searchCtrl.text.isNotEmpty)
                          IconButton(
                            onPressed: () =>
                                setState(() => _searchCtrl.clear()),
                            icon: const Icon(
                              Icons.close,
                              color: Colors.white70,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  _tabs(pending, approved, rejected),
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
                        'Aucune demande.',
                        style: TextStyle(
                          color: Colors.white70,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ...list.map((d) {
                    final name = _requesterDisplayName(d.requesterUserId);
                    final subtitle = _categoryLabel(d);

                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      decoration: BoxDecoration(
                        color: _card,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: Colors.white12),
                      ),
                      child: ListTile(
                        isThreeLine: true,
                        onTap: () async {
                          await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  AdminRequestDetailScreen(requestId: d.id),
                            ),
                          );
                          if (mounted) await _load();
                        },
                        leading: CircleAvatar(
                          backgroundColor: const Color(0xFF13243D),
                          child: Icon(
                            Icons.description_outlined,
                            color: _primary.withValues(alpha: 0.9),
                          ),
                        ),
                        title: Text(
                          d.titre,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              name,
                              style: const TextStyle(color: Colors.white70),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              subtitle,
                              style: const TextStyle(color: Colors.white70),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                        trailing: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF122B3A),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: Colors.white12),
                          ),
                          child: Text(
                            _prioLabel(d.priorite),
                            style: const TextStyle(
                              color: Colors.white70,
                              fontWeight: FontWeight.w800,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
    );
  }
}
