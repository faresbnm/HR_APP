import 'package:flutter/material.dart';

import '../../../core/api_client.dart';
import '../../../core/users_management_api.dart';
import '../../../models/demande.dart';
import '../../../models/utilisateur.dart';

class AdminRequestsManagementScreen extends StatefulWidget {
  const AdminRequestsManagementScreen({super.key});

  @override
  State<AdminRequestsManagementScreen> createState() =>
      _AdminRequestsManagementScreenState();
}

class _AdminRequestsManagementScreenState
    extends State<AdminRequestsManagementScreen> {
  static const _bg = Color(0xFF0B1220);
  static const _card = Color(0xFF0F1B2E);
  static const _muted = Color(0xFF8FA3BF);
  static const _accent = Color(0xFF4DA3FF);

  final ApiClient _api = ApiClient.instance;
  final TextEditingController _searchCtrl = TextEditingController();
  bool _loading = true;
  String? _processingId;
  List<Demande> _all = const [];
  Map<String, Utilisateur> _usersById = const {};
  String _selectedType = 'Tous';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (mounted) setState(() => _loading = true);
    try {
      final demandes = await _api.fetchAllDemandes();
      List<Utilisateur> users = const [];
      try {
        users = await UsersManagementApi.adminFetchUsers();
      } catch (_) {}
      final sorted = [...demandes]
        ..sort((a, b) {
          final da = a.historique.isEmpty
              ? DateTime(2000)
              : a.historique.first.date;
          final db = b.historique.isEmpty
              ? DateTime(2000)
              : b.historique.first.date;
          return db.compareTo(da);
        });
      if (!mounted) return;
      setState(() {
        _all = sorted;
        _usersById = {for (final u in users) u.id: u};
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<String> get _typeFilters {
    final set = <String>{'Tous'};
    for (final d in _all) {
      set.add(_categoryLabel(d));
    }
    final out = set.toList();
    if (out.length > 1) {
      final rest = out.where((x) => x != 'Tous').toList()..sort();
      return ['Tous', ...rest];
    }
    return out;
  }

  List<Demande> get _items {
    var list = _all;
    if (_selectedType != 'Tous') {
      list = list.where((d) => _categoryLabel(d) == _selectedType).toList();
    }
    final query = _searchCtrl.text.trim().toLowerCase();
    if (query.isNotEmpty) {
      list = list.where((d) {
        final name = _requesterDisplayName(d.requesterUserId).toLowerCase();
        final email = _usersById[d.requesterUserId]?.email.toLowerCase() ?? '';
        final username = _usernameFromEmail(email);
        return d.titre.toLowerCase().contains(query) ||
            d.description.toLowerCase().contains(query) ||
            name.contains(query) ||
            email.contains(query) ||
            username.contains(query);
      }).toList();
    }
    return list;
  }

  String _requesterDisplayName(String requesterUserId) {
    final requester = _usersById[requesterUserId];
    if (requester == null) return 'Utilisateur';
    final fullName = '${requester.prenom} ${requester.nom}'.trim();
    if (fullName.isNotEmpty) return fullName;
    final email = requester.email.trim();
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        title: const Text('Gestion des demandes'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: _accent))
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                children: [
                  const Text(
                    'Types de demandes',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _typeFilters
                        .map(
                          (f) => ChoiceChip(
                            label: Text(f),
                            selected: _selectedType == f,
                            showCheckmark: false,
                            selectedColor: _accent,
                            backgroundColor: _card,
                            side: const BorderSide(color: Colors.white12),
                            labelStyle: TextStyle(
                              color: _selectedType == f
                                  ? Colors.white
                                  : const Color(0xFFD1D5DB),
                              fontWeight: _selectedType == f
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                            ),
                            onSelected: (_) =>
                                setState(() => _selectedType = f),
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: _card,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.white12),
                    ),
                    child: TextField(
                      controller: _searchCtrl,
                      style: const TextStyle(color: Colors.white),
                      decoration: const InputDecoration(
                        icon: Icon(Icons.search, color: _muted),
                        hintText: 'Rechercher par titre ou employe',
                        hintStyle: TextStyle(color: _muted),
                        border: InputBorder.none,
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                  const SizedBox(height: 14),
                  if (_items.isEmpty)
                    const Padding(
                      padding: EdgeInsets.only(top: 24),
                      child: Center(
                        child: Text(
                          'Aucune demande pour ce type.',
                          style: TextStyle(color: _muted),
                        ),
                      ),
                    )
                  else
                    ..._items.map(_requestCard),
                ],
              ),
            ),
    );
  }

  Widget _requestCard(Demande d) {
    final requesterName = _requesterDisplayName(d.requesterUserId);
    final canReview =
        d.statut == DemandeStatut.EN_ATTENTE ||
        d.statut == DemandeStatut.CORRECTION_DEMANDEE;
    final busy = _processingId == d.id;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      d.titre,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${_categoryLabel(d)} • ${_prioLabel(d.priorite)}',
                      style: const TextStyle(color: _muted, fontSize: 12),
                    ),
                  ],
                ),
              ),
              _statusPill(d.statut),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            d.description,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Color(0xFFD1D5DB), height: 1.35),
          ),
          const SizedBox(height: 10),
          Text(
            'Employe: $requesterName',
            style: const TextStyle(color: _muted, fontSize: 12),
          ),
          Text(
            _dateLabel(d),
            style: const TextStyle(color: _muted, fontSize: 12),
          ),
          if (canReview) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: busy
                        ? null
                        : () => _review(d, DemandeStatut.REJETEE),
                    icon: const Icon(Icons.close_rounded),
                    label: const Text('Refuser'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFFF87171),
                      side: const BorderSide(color: Color(0xFFF87171)),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: busy
                        ? null
                        : () => _review(d, DemandeStatut.APPROUVEE),
                    icon: const Icon(Icons.check_rounded),
                    label: const Text('Approuver'),
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF22C55E),
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _review(Demande d, DemandeStatut target) async {
    setState(() => _processingId = d.id);
    try {
      await _api.reviewDemandeAsync(demandeId: d.id, statut: target);
      await _load();
      if (!mounted) return;
      final msg = target == DemandeStatut.APPROUVEE
          ? 'Demande approuvee.'
          : 'Demande rejetee.';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Action impossible: $e')));
    } finally {
      if (mounted) setState(() => _processingId = null);
    }
  }

  Widget _statusPill(DemandeStatut s) {
    final (Color bg, Color fg, String label) = switch (s) {
      DemandeStatut.EN_ATTENTE => (
        const Color(0xFF17212B),
        const Color(0xFFFBBF24),
        'En attente',
      ),
      DemandeStatut.APPROUVEE => (
        const Color(0xFF132C27),
        const Color(0xFF34D399),
        'Approuvee',
      ),
      DemandeStatut.REJETEE => (
        const Color(0xFF3F1D24),
        const Color(0xFFF87171),
        'Rejetee',
      ),
      DemandeStatut.CORRECTION_DEMANDEE => (
        const Color(0xFF1E293B),
        const Color(0xFF93C5FD),
        'Correction',
      ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(color: fg, fontSize: 11, fontWeight: FontWeight.w700),
      ),
    );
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
        return 'Priorite basse';
      case DemandePriorite.NORMALE:
        return 'Priorite normale';
      case DemandePriorite.HAUTE:
        return 'Priorite haute';
    }
  }

  String _dateLabel(Demande d) {
    final start = d.dateDebut;
    final end = d.dateFin;
    if (start == null) return 'Date non precisee';
    if (end == null || end == start) return 'Date: ${_fmtDate(start)}';
    return 'Periode: ${_fmtDate(start)} - ${_fmtDate(end)}';
  }

  String _fmtDate(DateTime d) {
    const m = [
      'Jan',
      'Fev',
      'Mar',
      'Avr',
      'Mai',
      'Juin',
      'Juil',
      'Aou',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${d.day.toString().padLeft(2, '0')} ${m[d.month - 1]} ${d.year}';
  }
}
