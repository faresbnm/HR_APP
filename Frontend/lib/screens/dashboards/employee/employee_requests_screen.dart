import 'package:flutter/material.dart';
import '../../../core/api_client.dart';
import '../../../core/time_ago.dart';
import '../../../models/demande.dart';
import 'employee_request_create_screen.dart';
import 'employee_request_detail_screen.dart';

class EmployeeRequestsScreen extends StatefulWidget {
  const EmployeeRequestsScreen({super.key});

  @override
  State<EmployeeRequestsScreen> createState() => _EmployeeRequestsScreenState();
}

class _EmployeeRequestsScreenState extends State<EmployeeRequestsScreen> {
  static const _bg = Color(0xFF0B141B);
  static const _card = Color(0xFF101F2A);
  static const _textMuted = Color(0xFF7D8A97);
  static const _accent = Color(0xFF1FB6FF);
  final ApiClient _api = ApiClient.instance;
  int _filterIndex = 0;
  bool _loading = true;

  static const List<String> _filters = ['Tous', 'En attente', 'Approuvées'];

  List<Demande> _filtered(List<Demande> all) {
    switch (_filterIndex) {
      case 1:
        return all.where((e) => e.statut == DemandeStatut.EN_ATTENTE).toList();
      case 2:
        return all.where((e) => e.statut == DemandeStatut.APPROUVEE).toList();
      default:
        return all;
    }
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (mounted) {
      setState(() => _loading = true);
    }
    try {
      await _api.fetchAllDemandes();
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = _filtered(ApiClient.getAllDemandes());

    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 14),
              decoration: const BoxDecoration(
                color: _bg,
                border: Border(bottom: BorderSide(color: Colors.white12)),
              ),
              child: Row(
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Mes Requêtes',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 24,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Gérez vos demandes RH',
                          style: TextStyle(color: _textMuted, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                  InkWell(
                    borderRadius: BorderRadius.circular(24),
                    onTap: () async {
                      final created = await Navigator.of(context).push<bool>(
                        MaterialPageRoute(
                          builder: (_) => const EmployeeRequestCreateScreen(),
                        ),
                      );
                      if (!mounted) return;
                      if (created == true) {
                        await _load();
                      }
                    },
                    child: Container(
                      width: 48,
                      height: 48,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: _accent,
                      ),
                      child: const Icon(Icons.add_rounded, color: Colors.white),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(
              height: 60,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                scrollDirection: Axis.horizontal,
                itemCount: _filters.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final selected = _filterIndex == index;
                  return ChoiceChip(
                    selected: selected,
                    showCheckmark: false,
                    label: Text(_filters[index]),
                    labelStyle: TextStyle(
                      color: selected ? Colors.white : Colors.white70,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    ),
                    selectedColor: _accent,
                    backgroundColor: _card,
                    side: const BorderSide(color: Colors.white12),
                    onSelected: (_) => setState(() => _filterIndex = index),
                  );
                },
              ),
            ),
            Expanded(
              child: _loading
                  ? const Center(
                      child: CircularProgressIndicator(color: _accent),
                    )
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: items.isEmpty
                          ? ListView(
                              padding: const EdgeInsets.fromLTRB(
                                16,
                                32,
                                16,
                                16,
                              ),
                              children: const [
                                Center(
                                  child: Text(
                                    'Aucune demande.',
                                    style: TextStyle(color: _textMuted),
                                  ),
                                ),
                              ],
                            )
                          : ListView.separated(
                              padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                              itemCount: items.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(height: 12),
                              itemBuilder: (_, index) => _RequestCard(
                                item: items[index],
                                onOpen: () async {
                                  final changed = await Navigator.of(context)
                                      .push<bool>(
                                        MaterialPageRoute(
                                          builder: (_) =>
                                              EmployeeRequestDetailScreen(
                                                requestId: items[index].id,
                                              ),
                                        ),
                                      );
                                  if (!mounted) return;
                                  if (changed == true) {
                                    await _load();
                                  }
                                },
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

class _RequestCard extends StatelessWidget {
  static const _card = Color(0xFF101F2A);
  static const _textMuted = Color(0xFF7D8A97);
  final Demande item;
  final VoidCallback onOpen;

  const _RequestCard({required this.item, required this.onOpen});

  @override
  Widget build(BuildContext context) {
    final d0 = item.dateDebut ?? item.historique.first.date;
    final d1 = item.dateFin ?? d0;
    final dateLabel = d0 == d1 ? _fDate(d0) : '${_fDate(d0)} - ${_fDate(d1)}';
    final age = TimeAgo.format(d0);
    final accent = _typeColor(item.type);

    return Container(
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white12),
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(_typeIcon(item.type), color: accent, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _typeLabel(item.type),
                      style: TextStyle(
                        color: accent,
                        fontSize: 11,
                        letterSpacing: 0.4,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      item.titre,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              _StatusPill(status: item.statut),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(Icons.event_rounded, size: 16, color: _textMuted),
              const SizedBox(width: 6),
              Text(
                dateLabel,
                style: const TextStyle(color: _textMuted, fontSize: 13),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              const Icon(
                Icons.priority_high_rounded,
                size: 16,
                color: _textMuted,
              ),
              const SizedBox(width: 6),
              Text(
                'Priorité: ${_prioLabel(item.priorite)}',
                style: const TextStyle(color: Colors.white70, fontSize: 13),
              ),
              const Spacer(),
              Text(
                age,
                style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 12),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(height: 1, color: Colors.white12),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: onOpen,
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFF1FB6FF),
              ),
              icon: const Icon(Icons.chevron_right_rounded, size: 18),
              label: const Text('Détails'),
            ),
          ),
        ],
      ),
    );
  }

  static String _typeLabel(DemandeType t) {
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

  static IconData _typeIcon(DemandeType t) {
    switch (t) {
      case DemandeType.CONGE:
      case DemandeType.REPLANIFICATION_ENTRETIEN:
        return Icons.beach_access_rounded;
      case DemandeType.ACCES_COMPTE_EMPLOYE:
        return Icons.vpn_key_rounded;
      case DemandeType.CANDIDATURE:
        return Icons.badge_rounded;
      case DemandeType.NOTE_FRAIS:
      case DemandeType.CONTRAT:
        return Icons.receipt_long_rounded;
      case DemandeType.GENERAL:
      case DemandeType.AUTRE:
        return Icons.info_outline_rounded;
    }
  }

  static Color _typeColor(DemandeType t) {
    switch (t) {
      case DemandeType.CONGE:
      case DemandeType.REPLANIFICATION_ENTRETIEN:
        return const Color(0xFF60A5FA);
      case DemandeType.ACCES_COMPTE_EMPLOYE:
        return const Color(0xFFA78BFA);
      case DemandeType.CANDIDATURE:
        return const Color(0xFF34D399);
      case DemandeType.NOTE_FRAIS:
      case DemandeType.CONTRAT:
        return const Color(0xFF22C55E);
      case DemandeType.GENERAL:
      case DemandeType.AUTRE:
        return const Color(0xFFFBBF24);
    }
  }

  static String _prioLabel(DemandePriorite p) {
    switch (p) {
      case DemandePriorite.BASSE:
        return 'Basse';
      case DemandePriorite.NORMALE:
        return 'Normale';
      case DemandePriorite.HAUTE:
        return 'Haute';
    }
  }

  static String _fDate(DateTime d) {
    const months = [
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
    return '${d.day.toString().padLeft(2, '0')} ${months[d.month - 1]} ${d.year}';
  }
}

class _StatusPill extends StatelessWidget {
  final DemandeStatut status;

  const _StatusPill({required this.status});

  @override
  Widget build(BuildContext context) {
    final (Color bg, Color fg, String label) = switch (status) {
      DemandeStatut.EN_ATTENTE => (
        const Color(0xFF17212B),
        const Color(0xFFFBBF24),
        'En attente',
      ),
      DemandeStatut.APPROUVEE => (
        const Color(0xFF132C27),
        const Color(0xFF34D399),
        'Approuvée',
      ),
      DemandeStatut.REJETEE => (
        const Color(0xFF3F1D24),
        const Color(0xFFF87171),
        'Rejetée',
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
        style: TextStyle(color: fg, fontSize: 11, fontWeight: FontWeight.w600),
      ),
    );
  }
}
