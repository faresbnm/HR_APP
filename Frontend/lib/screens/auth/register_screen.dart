import 'package:flutter/material.dart';

import '../../core/auth_api.dart';
import '../../core/role_guard.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _nom = TextEditingController();
  final _prenom = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _telephone = TextEditingController();
  final _age = TextEditingController();
  final _jobTitle = TextEditingController();
  final _experiences = TextEditingController(); // lignes ou séparées par virgule

  String _gender = 'M'; // default
  String _situation = 'single'; // default
  bool _children = false;
  final _nbrChildren = TextEditingController(text: '0');

  bool _loading = false;

  @override
  void dispose() {
    _nom.dispose();
    _prenom.dispose();
    _email.dispose();
    _password.dispose();
    _telephone.dispose();
    _age.dispose();
    _jobTitle.dispose();
    _experiences.dispose();
    _nbrChildren.dispose();
    super.dispose();
  }

  List<String> _parseExperiences(String raw) {
    return raw
        .split(RegExp(r'[\n,]+'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }

  Future<void> _register() async {
    setState(() => _loading = true);

    final nom = _nom.text.trim();
    final prenom = _prenom.text.trim();
    final email = _email.text.trim().toLowerCase();
    final password = _password.text.trim();
    final telephone = _telephone.text.trim().replaceAll(' ', '');
    final age = int.tryParse(_age.text.trim());
    final nbr = int.tryParse(_nbrChildren.text.trim()) ?? 0;

    // Validations UI minimales (le backend revalide aussi)
    if (nom.isEmpty ||
        prenom.isEmpty ||
        email.isEmpty ||
        password.isEmpty ||
        telephone.isEmpty ||
        age == null) {
      setState(() => _loading = false);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Veuillez remplir tous les champs requis')),
      );
      return;
    }

    if (_children && nbr < 1) {
      setState(() => _loading = false);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("nbr_children doit être >= 1 si children=true")),
      );
      return;
    }

    try {
      final user = await AuthApi.instance.register(
        nom: nom,
        prenom: prenom,
        email: email,
        password: password,
        telephone: telephone,
        age: age,
        gender: _gender, // "M"/"F"
        situationFamilial: _situation, // "single"/...
        children: _children,
        nbrChildren: _children ? nbr : 0,
        jobTitle: _jobTitle.text.trim().isEmpty ? null : _jobTitle.text.trim(),
        experiences: _parseExperiences(_experiences.text),
      );

      if (!mounted) return;
      setState(() => _loading = false);

      final route = RoleGuard.dashboardRouteFor(user.role);
      Navigator.pushNamedAndRemoveUntil(context, route, (_) => false);
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);

      final msg = e.toString(); // contient le message backend
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Inscription')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            children: [
              TextField(
                controller: _nom,
                decoration: const InputDecoration(
                  labelText: 'Nom *',
                  border: OutlineInputBorder(),
                ),
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _prenom,
                decoration: const InputDecoration(
                  labelText: 'Prénom *',
                  border: OutlineInputBorder(),
                ),
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _email,
                decoration: const InputDecoration(
                  labelText: 'Email *',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _password,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Mot de passe *',
                  border: OutlineInputBorder(),
                ),
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _telephone,
                decoration: const InputDecoration(
                  labelText: 'Téléphone *',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _age,
                decoration: const InputDecoration(
                  labelText: 'Âge *',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: 12),

              DropdownButtonFormField<String>(
                value: _gender,
                decoration: const InputDecoration(
                  labelText: 'Gender *',
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(value: 'M', child: Text('M')),
                  DropdownMenuItem(value: 'F', child: Text('F')),
                ],
                onChanged: (v) => setState(() => _gender = v ?? 'M'),
              ),
              const SizedBox(height: 12),

              DropdownButtonFormField<String>(
                value: _situation,
                decoration: const InputDecoration(
                  labelText: 'Situation familial *',
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(value: 'single', child: Text('Single')),
                  DropdownMenuItem(value: 'married', child: Text('Married')),
                  DropdownMenuItem(value: 'divorced', child: Text('Divorced')),
                  DropdownMenuItem(value: 'widowed', child: Text('Widowed')),
                ],
                onChanged: (v) => setState(() => _situation = v ?? 'single'),
              ),
              const SizedBox(height: 12),

              SwitchListTile(
                title: const Text('Children'),
                value: _children,
                onChanged: (v) {
                  setState(() {
                    _children = v;
                    if (!v) _nbrChildren.text = '0';
                  });
                },
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _nbrChildren,
                enabled: _children,
                decoration: const InputDecoration(
                  labelText: 'Nbr children',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 12),

              TextField(
                controller: _jobTitle,
                decoration: const InputDecoration(
                  labelText: 'Job title (optionnel)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),

              TextField(
                controller: _experiences,
                decoration: const InputDecoration(
                  labelText: 'Experiences (optionnel) - une par ligne ou séparées par virgule',
                  border: OutlineInputBorder(),
                ),
                minLines: 3,
                maxLines: 6,
              ),
              const SizedBox(height: 20),

              if (_loading)
                const CircularProgressIndicator()
              else
                ElevatedButton(
                  onPressed: _register,
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size.fromHeight(50),
                  ),
                  child: const Text("S'inscrire"),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
