import 'package:flutter/material.dart';
import '../../core/security_settings_store.dart';
import '../../core/auth_api.dart';


class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  static const _bg = Color(0xFF0B141B);
  static const _card = Color(0xFF101F2A);
  static const _stroke = Color(0x1AFFFFFF);
  static const _accent = Color(0xFF1FB6FF);
  static const _error = Color(0xFFFF5C5C);

  final _formKey = GlobalKey<FormState>();
  final _oldCtrl = TextEditingController();
  final _newCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();

  bool _hideOld = true;
  bool _hideNew = true;
  bool _hideConfirm = true;
  bool _saving = false;

  final SecuritySettingsStore _store = const SecuritySettingsStore();

  @override
  void dispose() {
    _oldCtrl.dispose();
    _newCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

Future<void> _save() async {
  if (!_formKey.currentState!.validate()) return;

  setState(() => _saving = true);
  try {
    await AuthApi.instance.changePassword(
      oldPassword: _oldCtrl.text.trim(),
      newPassword: _newCtrl.text,
    );

    // optionnel: garder ton flag local si tu l’utilises ailleurs
    await _store.setHasPasswordChangedMock(true);

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Mot de passe mis à jour')),
    );
    Navigator.pop(context);
  } on AuthApiException catch (e) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(e.message)),
    );
  } finally {
    if (mounted) setState(() => _saving = false);
  }
}


  InputDecoration _dec({
    required String label,
    required bool hasError,
    required bool obscured,
    required VoidCallback onToggle,
  }) {
    return InputDecoration(
      labelText: label,
      labelStyle: TextStyle(color: Colors.white.withOpacity(0.75), fontWeight: FontWeight.w700),
      filled: true,
      fillColor: _card,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.white.withOpacity(0.08)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: _accent),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: _error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: _error),
      ),
      suffixIcon: IconButton(
        onPressed: onToggle,
        icon: Icon(obscured ? Icons.visibility_off_outlined : Icons.visibility_outlined,
            color: Colors.white.withOpacity(0.7)),
      ),
      errorStyle: const TextStyle(color: _error, fontWeight: FontWeight.w700),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        elevation: 0,
        title: const Text('Changer le mot de passe'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
          children: [
            const SizedBox(height: 6),
            const Text(
              'Sécurité',
              style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 8),
            Text(
              'Veuillez entrer vos informations pour mettre à jour votre mot de passe.',
              style: TextStyle(color: Colors.white.withOpacity(0.55), fontWeight: FontWeight.w700, height: 1.25),
            ),
            const SizedBox(height: 18),

            TextFormField(
              controller: _oldCtrl,
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
              obscureText: _hideOld,
              decoration: _dec(
                label: 'Ancien mot de passe',
                hasError: false,
                obscured: _hideOld,
                onToggle: () => setState(() => _hideOld = !_hideOld),
              ),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Champ obligatoire' : null,
            ),
            const SizedBox(height: 14),

            TextFormField(
              controller: _newCtrl,
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
              obscureText: _hideNew,
              decoration: _dec(
                label: 'Nouveau mot de passe',
                hasError: false,
                obscured: _hideNew,
                onToggle: () => setState(() => _hideNew = !_hideNew),
              ),
              validator: (v) {
                final s = (v ?? '').trim();
                if (s.isEmpty) return 'Champ obligatoire';
                if (s.length < 8) return 'Le mot de passe doit contenir au moins 8 caractères.';
                return null;
              },
            ),
            const SizedBox(height: 14),

            TextFormField(
              controller: _confirmCtrl,
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
              obscureText: _hideConfirm,
              decoration: _dec(
                label: 'Confirmer le mot de passe',
                hasError: false,
                obscured: _hideConfirm,
                onToggle: () => setState(() => _hideConfirm = !_hideConfirm),
              ),
              validator: (v) {
                final s = (v ?? '').trim();
                if (s.isEmpty) return 'Champ obligatoire';
                if (s != _newCtrl.text.trim()) return 'Les mots de passe ne correspondent pas.';
                return null;
              },
            ),

            const SizedBox(height: 22),
            Opacity(
              opacity: 0.10,
              child: Container(
                height: 160,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: _stroke),
                ),
                child: const Center(
                  child: Icon(Icons.shield_outlined, size: 88),
                ),
              ),
            ),
            const SizedBox(height: 18),

            SizedBox(
              height: 54,
              child: ElevatedButton(
                onPressed: _saving ? null : _save,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _accent,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                child: _saving
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Text(
                        'ENREGISTRER LE NOUVEAU MOT DE PASSE',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontWeight: FontWeight.w900),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
