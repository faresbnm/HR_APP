import 'package:flutter/material.dart';

import '../../../core/api_client.dart';
import '../../../core/file_actions.dart';
import '../../../models/demande.dart';
import '../../../models/utilisateur.dart';
import 'employee_requests_screen.dart';

class EmployeeHomeScreen extends StatefulWidget {
  const EmployeeHomeScreen({super.key});

  @override
  State<EmployeeHomeScreen> createState() => _EmployeeHomeScreenState();
}

class _EmployeeHomeScreenState extends State<EmployeeHomeScreen> {
  static const _bg = Color(0xFF111821);
  static const _card = Color(0xFF162A31);
  static const _border = Color(0xFF233F48);
  static const _primary = Color(0xFF1978E5);

  final ApiClient _api = ApiClient.instance;

  bool _loading = true;
  Utilisateur? _me;
  List<Demande> _requests = const [];
  List<EmployeePayslipItem> _payslips = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final me = ApiClient.getMyProfile();
    final requests = await _api.fetchAllDemandes();
    final payslips = await _api.getEmployeePayslips();

    if (!mounted) return;
    setState(() {
      _me = me;
      _requests = requests;
      _payslips = payslips;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final name = _me == null ? 'Employe' : '${_me!.prenom} ${_me!.nom}'.trim();
    final title = (_me?.jobTitle ?? '').trim().isEmpty
        ? 'Collaborateur'
        : _me!.jobTitle!.trim();

    final recent = [..._requests]
      ..sort((a, b) {
        final da = a.historique.isEmpty
            ? DateTime(2000)
            : a.historique.first.date;
        final db = b.historique.isEmpty
            ? DateTime(2000)
            : b.historique.first.date;
        return db.compareTo(da);
      });
    final latestPayslip = _payslips.isEmpty ? null : _payslips.first;

    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator(color: _primary))
            : RefreshIndicator(
                onRefresh: _load,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
                  children: [
                    _header(name, title),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        _sectionTitle('Mes dernieres demandes'),
                        const Spacer(),
                        TextButton(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const EmployeeRequestsScreen(),
                              ),
                            );
                          },
                          child: const Text(
                            'Voir tout',
                            style: TextStyle(
                              color: _primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ...recent.take(2).map(_requestCard),
                    if (recent.isEmpty)
                      const _EmptyLabel(text: 'Aucune demande pour le moment.'),
                    const SizedBox(height: 16),
                    _payslipCard(latestPayslip),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _header(String name, String title) {
    return Row(
      children: [
        Stack(
          children: [
            CircleAvatar(
              radius: 28,
              backgroundColor: _primary.withValues(alpha: 0.15),
              child: const Icon(
                Icons.person_rounded,
                color: _primary,
                size: 30,
              ),
            ),
            Positioned(
              right: 0,
              bottom: 0,
              child: Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: const Color(0xFF22C55E),
                  shape: BoxShape.circle,
                  border: Border.all(color: _bg, width: 2),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                title,
                style: const TextStyle(
                  color: Color(0xB31978E5),
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _sectionTitle(String text) {
    return Text(
      text,
      style: const TextStyle(
        color: Colors.white,
        fontSize: 18,
        fontWeight: FontWeight.w700,
      ),
    );
  }

  Widget _requestCard(Demande d) {
    final icon = _requestIcon(d.type);
    final accent = _statusColor(d.statut);
    final subtitle = _requestDateLabel(d);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _border),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: accent),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  d.titre,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: Color(0xFF94A3B8),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              _statusLabel(d.statut),
              style: TextStyle(
                color: accent,
                fontSize: 10,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _payslipCard(EmployeePayslipItem? p) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1978E5), Color(0xFF0891B2)],
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Color(0x401978E5),
            blurRadius: 20,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Dernier bulletin de paie',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 19,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.receipt_long_rounded, color: Colors.white70, size: 28),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            p == null ? 'Aucun bulletin publie' : 'Periode : ${p.monthLabel}',
            style: const TextStyle(color: Colors.white70),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              const Spacer(),
              FilledButton.icon(
                onPressed: p == null ? null : () => _downloadPayslip(p),
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: _primary,
                ),
                icon: const Icon(Icons.download_rounded, size: 18),
                label: const Text(
                  'Telecharger',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _downloadPayslip(EmployeePayslipItem p) async {
    if (p.fileBytes == null || p.fileBytes!.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Aucun fichier associe a ce bulletin.')),
      );
      return;
    }
    await FileActions.download(
      ProfileDocument(
        id: p.id,
        name: p.fileName,
        updatedAt: p.issuedAt,
        bytes: p.fileBytes!,
        mimeType: p.fileMimeType ?? 'application/pdf',
      ),
    );
  }

  String _requestDateLabel(Demande d) {
    final start = d.dateDebut;
    final end = d.dateFin;
    if (start == null) return 'Date non precisee';
    if (end == null || end == start) return 'Le ${_fmtDate(start)}';
    return 'Du ${_fmtDate(start)} au ${_fmtDate(end)}';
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
    return '${d.day.toString().padLeft(2, '0')} ${m[d.month - 1]}';
  }

  String _statusLabel(DemandeStatut s) {
    switch (s) {
      case DemandeStatut.EN_ATTENTE:
        return 'En cours';
      case DemandeStatut.APPROUVEE:
        return 'Valide';
      case DemandeStatut.REJETEE:
        return 'Rejete';
      case DemandeStatut.CORRECTION_DEMANDEE:
        return 'Correction';
    }
  }

  Color _statusColor(DemandeStatut s) {
    switch (s) {
      case DemandeStatut.EN_ATTENTE:
        return const Color(0xFFFBBF24);
      case DemandeStatut.APPROUVEE:
        return const Color(0xFF22C55E);
      case DemandeStatut.REJETEE:
        return const Color(0xFFEF4444);
      case DemandeStatut.CORRECTION_DEMANDEE:
        return const Color(0xFF60A5FA);
    }
  }

  IconData _requestIcon(DemandeType t) {
    switch (t) {
      case DemandeType.CONGE:
      case DemandeType.REPLANIFICATION_ENTRETIEN:
        return Icons.beach_access_rounded;
      case DemandeType.ACCES_COMPTE_EMPLOYE:
        return Icons.verified_user_outlined;
      case DemandeType.CANDIDATURE:
        return Icons.assignment_ind_outlined;
      case DemandeType.NOTE_FRAIS:
      case DemandeType.CONTRAT:
        return Icons.receipt_long_rounded;
      case DemandeType.GENERAL:
      case DemandeType.AUTRE:
        return Icons.info_outline_rounded;
    }
  }
}

class _EmptyLabel extends StatelessWidget {
  final String text;

  const _EmptyLabel({required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: const TextStyle(color: Color(0xFF94A3B8)),
      ),
    );
  }
}
