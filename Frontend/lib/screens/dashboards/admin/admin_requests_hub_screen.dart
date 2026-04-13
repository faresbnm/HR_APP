import 'package:flutter/material.dart';

import 'admin_requests_list_screen.dart';

class AdminRequestsHubScreen extends StatelessWidget {
  const AdminRequestsHubScreen({super.key});

  static const _bg = Color(0xFF0B1220);
  static const _card = Color(0xFF0F1B2E);
  static const _accent = Color(0xFF4DA3FF);
  static const _employeeRequestTypes = [
    ('Note de frais', Icons.receipt_long_outlined, 'Depenses et justificatifs'),
    ('Conges', Icons.event_busy_outlined, 'Absences et conges'),
    ('General', Icons.info_outline, 'Demandes generales RH'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        title: const Text('Gestion des demandes'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ..._employeeRequestTypes.map(
            (it) => _ReqTile(
              icon: it.$2,
              title: it.$1,
              subtitle: it.$3,
              onTap: () => _openList(context, category: it.$1),
            ),
          ),
          _ReqTile(
            icon: Icons.list_alt_outlined,
            title: 'Toutes les demandes',
            subtitle: 'Vue globale avec filtres',
            onTap: () => _openList(context),
          ),
        ],
      ),
    );
  }

  void _openList(BuildContext context, {String? category}) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AdminRequestsListScreen(initialCategory: category),
      ),
    );
  }
}

class _ReqTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _ReqTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: AdminRequestsHubScreen._card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white12),
      ),
      child: ListTile(
        onTap: onTap,
        leading: Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: AdminRequestsHubScreen._accent),
        ),
        title: Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w700,
          ),
        ),
        subtitle: Text(subtitle, style: const TextStyle(color: Colors.white54)),
        trailing: const Icon(Icons.chevron_right, color: Colors.white38),
      ),
    );
  }
}
