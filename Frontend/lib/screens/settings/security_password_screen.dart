import 'package:flutter/material.dart';

import '../../core/security_settings_store.dart';
import '../../core/session_timeout_service.dart';
import 'change_password_screen.dart';
import 'session_timeout_screen.dart';

class SecurityPasswordScreen extends StatefulWidget {
  const SecurityPasswordScreen({super.key});

  @override
  State<SecurityPasswordScreen> createState() => _SecurityPasswordScreenState();
}

class _SecurityPasswordScreenState extends State<SecurityPasswordScreen> {
  static const _bg = Color(0xFF0B141B);
  static const _cardColor = Color(0xFF101F2A);
  static const _stroke = Color(0x1AFFFFFF);
  static const _muted = Color(0xFF9AA6B2);

  final SecuritySettingsStore _store = const SecuritySettingsStore();

  int _timeoutMinutes = 15;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final t = await _store.getSessionTimeoutMinutes();
    if (!mounted) return;

    setState(() {
      _timeoutMinutes = t;
      _loading = false;
    });
  }

  Future<void> _openChangePassword() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const ChangePasswordScreen()),
    );
  }

  Future<void> _openTimeout() async {
    final res = await Navigator.of(context).push<int>(
      MaterialPageRoute(builder: (_) => const SessionTimeoutScreen()),
    );
    if (res == null) return;

    await _store.setSessionTimeoutMinutes(res);
    await SessionTimeoutService.instance.refreshSettings();

    if (!mounted) return;
    setState(() => _timeoutMinutes = res);
  }

  String _timeoutLabel(int m) {
    if (m == 1) return '1 min';
    if (m == 5) return '5 min';
    return '15 min';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        elevation: 0,
        title: const Text('Sécurité & Mot de passe'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 22),
              children: [
                _tileChevron(
                  icon: Icons.lock_outline,
                  title: 'Mot de passe',
                  subtitle: 'Modifier votre clé d’accès',
                  onTap: _openChangePassword,
                ),
                const SizedBox(height: 12),
                _tileChevron(
                  icon: Icons.timer_outlined,
                  title: 'Timeout session',
                  subtitle: _timeoutLabel(_timeoutMinutes),
                  onTap: _openTimeout,
                ),
                const SizedBox(height: 14),
                Text(
                  'Ces paramètres renforcent la sécurité de vos données RH sensibles au sein de l’application.',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.45),
                    fontWeight: FontWeight.w700,
                    height: 1.25,
                  ),
                ),
              ],
            ),
    );
  }

  Widget _card({required Widget child}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: _cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _stroke),
      ),
      child: child,
    );
  }

  Widget _iconBox(IconData icon) {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.06),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
      ),
      child: Icon(icon, color: Colors.white.withOpacity(0.85), size: 18),
    );
  }

  Widget _tileChevron({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: _card(
        child: Row(
          children: [
            _iconBox(icon),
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
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: _muted,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right, color: Colors.white.withOpacity(0.55)),
          ],
        ),
      ),
    );
  }
}
