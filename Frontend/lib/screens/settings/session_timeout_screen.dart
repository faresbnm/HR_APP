import 'package:flutter/material.dart';
import '../../core/security_settings_store.dart';

class SessionTimeoutScreen extends StatefulWidget {
  const SessionTimeoutScreen({super.key});

  @override
  State<SessionTimeoutScreen> createState() => _SessionTimeoutScreenState();
}

class _SessionTimeoutScreenState extends State<SessionTimeoutScreen> {
  static const _bg = Color(0xFF0B141B);
  static const _card = Color(0xFF101F2A);
  static const _stroke = Color(0x1AFFFFFF);
  static const _accent = Color(0xFF1FB6FF);
  static const _muted = Color(0xFF9AA6B2);

  final SecuritySettingsStore _store = const SecuritySettingsStore();

  int _selected = 15;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final v = await _store.getSessionTimeoutMinutes();
    if (!mounted) return;
    setState(() {
      _selected = v;
      _loading = false;
    });
  }

  void _validate() {
    Navigator.pop(context, _selected);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        elevation: 0,
        title: const Text('Expiration de session'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                    children: [
                      Text(
                        'PARAMÈTRES DE SÉCURITÉ',
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.35),
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.4,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 10),

                      _optionCard(
                        minutes: 1,
                        title: '1 minute',
                        subtitle: 'Sécurité maximale. Déconnexion après 60 secondes d’inactivité.',
                      ),
                      const SizedBox(height: 12),

                      _optionCard(
                        minutes: 5,
                        title: '5 minutes',
                        subtitle: 'Équilibre recommandé entre sécurité et confort d’utilisation.',
                      ),
                      const SizedBox(height: 12),

                      _optionCard(
                        minutes: 15,
                        title: '15 minutes',
                        subtitle: 'Moins sécurisé. Recommandé uniquement pour les environnements de bureau privés.',
                      ),

                      const SizedBox(height: 14),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.info_outline, color: Colors.white.withOpacity(0.55), size: 18),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'L’application se verrouillera automatiquement après la période d’inactivité sélectionnée. '
                              'Vous devrez vous authentifier à nouveau pour accéder aux données RH.',
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.55),
                                fontWeight: FontWeight.w700,
                                height: 1.25,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: SizedBox(
                    height: 54,
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _validate,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _accent,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      child: const Text('VALIDER', style: TextStyle(fontWeight: FontWeight.w900)),
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _optionCard({
    required int minutes,
    required String title,
    required String subtitle,
  }) {
    final selected = _selected == minutes;

    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => setState(() => _selected = minutes),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: _card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: selected ? _accent : _stroke, width: selected ? 1.4 : 1.0),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 15,
                      )),
                  const SizedBox(height: 6),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: _muted,
                      fontWeight: FontWeight.w700,
                      height: 1.25,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Container(
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: selected ? _accent : Colors.white.withOpacity(0.35), width: 2),
              ),
              child: selected
                  ? Center(
                      child: Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(shape: BoxShape.circle, color: _accent),
                      ),
                    )
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}
