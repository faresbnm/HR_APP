import 'package:flutter/material.dart';

import '../../core/notification_settings_store.dart';

class NotificationPreferencesScreen extends StatefulWidget {
  const NotificationPreferencesScreen({super.key});

  @override
  State<NotificationPreferencesScreen> createState() => _NotificationPreferencesScreenState();
}

class _NotificationPreferencesScreenState extends State<NotificationPreferencesScreen> {
  static const _bg = Color(0xFF0B141B);
  static const _card = Color(0xFF101F2A);
  static const _stroke = Color(0x1AFFFFFF);
  static const _muted = Color(0xFF9AA6B2);
  static const _accent = Color(0xFF1FB6FF);

  final _settings = NotificationSettingsStore.instance;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    await _settings.init();
    if (!mounted) return;
    setState(() => _loading = false);
    _settings.addListener(_onChange);
  }

  void _onChange() {
    if (!mounted) return;
    setState(() {});
  }

  @override
  void dispose() {
    _settings.removeListener(_onChange);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        elevation: 0,
        title: const Text('Préférences'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 22),
              children: [
                _section('GÉNÉRAL'),
                const SizedBox(height: 10),
                _switchTile(
                  icon: Icons.notifications_active_outlined,
                  title: 'Activer les notifications',
                  subtitle: 'Autoriser les alertes système',
                  value: _settings.enabled,
                  onChanged: (v) => _settings.setEnabled(v),
                ),
                const SizedBox(height: 18),
                _section('CATÉGORIES'),
                const SizedBox(height: 10),
                _switchTile(
                  icon: Icons.check_circle_outline,
                  title: 'Approbat​ions',
                  subtitle: 'Nouveaux dossiers à valider',
                  value: _settings.approvalsEnabled,
                  onChanged: _settings.enabled ? (v) => _settings.setApprovalsEnabled(v) : null,
                ),
                const SizedBox(height: 12),
                _switchTile(
                  icon: Icons.refresh,
                  title: 'Mises à jour',
                  subtitle: 'Statuts, changements, suivi',
                  value: _settings.updatesEnabled,
                  onChanged: _settings.enabled ? (v) => _settings.setUpdatesEnabled(v) : null,
                ),
                const SizedBox(height: 16),
                Text(
                  'Ces préférences sont enregistrées localement sur votre appareil.',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.35),
                    fontWeight: FontWeight.w700,
                    height: 1.25,
                  ),
                ),
              ],
            ),
    );
  }

  Widget _section(String t) {
    return Text(
      t,
      style: TextStyle(
        color: Colors.white.withOpacity(0.35),
        fontWeight: FontWeight.w900,
        letterSpacing: 0.4,
        fontSize: 12,
      ),
    );
  }

  Widget _switchTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool>? onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _stroke),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.06),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white.withOpacity(0.08)),
            ),
            child: Icon(icon, color: Colors.white.withOpacity(0.85), size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: _muted,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                    height: 1.25,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: value,
            activeColor: _accent,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}
