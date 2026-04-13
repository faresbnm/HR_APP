import 'package:flutter/material.dart';
import '../../core/auth_api.dart';
import '../../core/role_guard.dart';

class GoogleCompleteScreen extends StatefulWidget {
  const GoogleCompleteScreen({super.key});

  @override
  State<GoogleCompleteScreen> createState() => _GoogleCompleteScreenState();
}

class _GoogleCompleteScreenState extends State<GoogleCompleteScreen> {
  final _formKey = GlobalKey<FormState>();

  final _nom = TextEditingController();
  final _prenom = TextEditingController();
  final _telephone = TextEditingController();
  final _age = TextEditingController();
  final _jobTitle = TextEditingController();
  final _password = TextEditingController();

  String _gender = 'M'; // adapt to your backend choices
  String _situationFamilial = 'single'; // adapt to your backend choices
  bool _children = false;
  final _nbrChildren = TextEditingController(text: '0');

  bool _loading = false;

  @override
  void dispose() {
    _nom.dispose();
    _prenom.dispose();
    _telephone.dispose();
    _age.dispose();
    _jobTitle.dispose();
    _password.dispose();
    _nbrChildren.dispose();
    super.dispose();
  }

  String _extractSignupToken(BuildContext context) {
    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is Map && args['signup_token'] is String) {
      return args['signup_token'] as String;
    }
    throw Exception("signup_token manquant. Reviens à la page login et refais Google.");
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _loading = true);
    try {
      final signupToken = _extractSignupToken(context);

      final age = int.parse(_age.text.trim());
      final nbrChildren = int.tryParse(_nbrChildren.text.trim()) ?? 0;

      final user = await AuthApi.instance.googleComplete(
        signupToken: signupToken,
        nom: _nom.text.trim(),
        prenom: _prenom.text.trim(),
        telephone: _telephone.text.trim(),
        age: age,
        gender: _gender,
        situationFamilial: _situationFamilial,
        children: _children,
        nbrChildren: _children ? nbrChildren : 0,
        jobTitle: _jobTitle.text.trim().isEmpty ? null : _jobTitle.text.trim(),
        experiences: const [], // add UI later if needed
        password: _password.text.trim().isEmpty ? null : _password.text.trim(),
      );

      if (!mounted) return;
      final route = RoleGuard.dashboardRouteFor(user.role);
      Navigator.pushNamedAndRemoveUntil(context, route, (_) => false);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Will throw if missing token; that’s fine so you see it early
    _extractSignupToken(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Complete your profile')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              TextFormField(
                controller: _nom,
                decoration: const InputDecoration(labelText: 'Nom'),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Nom requis' : null,
              ),
              TextFormField(
                controller: _prenom,
                decoration: const InputDecoration(labelText: 'Prénom'),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Prénom requis' : null,
              ),
              TextFormField(
                controller: _telephone,
                decoration: const InputDecoration(labelText: 'Téléphone'),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Téléphone requis' : null,
              ),
              TextFormField(
                controller: _age,
                decoration: const InputDecoration(labelText: 'Âge'),
                keyboardType: TextInputType.number,
                validator: (v) {
                  final n = int.tryParse(v?.trim() ?? '');
                  if (n == null) return 'Âge invalide';
                  if (n < 0) return 'Âge invalide';
                  return null;
                },
              ),

              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: _gender,
                items: const [
                  DropdownMenuItem(value: 'M', child: Text('M')),
                  DropdownMenuItem(value: 'F', child: Text('F')),
                ],
                onChanged: (v) => setState(() => _gender = v ?? 'M'),
                decoration: const InputDecoration(labelText: 'Gender'),
              ),

              DropdownButtonFormField<String>(
                value: _situationFamilial,
                items: const [
                  DropdownMenuItem(value: 'single', child: Text('Single')),
                  DropdownMenuItem(value: 'married', child: Text('Married')),
                ],
                onChanged: (v) => setState(() => _situationFamilial = v ?? 'single'),
                decoration: const InputDecoration(labelText: 'Situation familial'),
              ),

              SwitchListTile(
                title: const Text('Children'),
                value: _children,
                onChanged: (v) => setState(() => _children = v),
              ),

              if (_children)
                TextFormField(
                  controller: _nbrChildren,
                  decoration: const InputDecoration(labelText: 'Nombre d’enfants'),
                  keyboardType: TextInputType.number,
                  validator: (v) {
                    if (!_children) return null;
                    final n = int.tryParse(v?.trim() ?? '');
                    if (n == null || n < 0) return 'Nombre invalide';
                    return null;
                  },
                ),

              TextFormField(
                controller: _jobTitle,
                decoration: const InputDecoration(labelText: 'Job title (optionnel)'),
              ),

              TextFormField(
                controller: _password,
                decoration: const InputDecoration(labelText: 'Password (optionnel)'),
                obscureText: true,
              ),

              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: _loading ? null : _submit,
                child: Text(_loading ? '...' : 'Finish'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
