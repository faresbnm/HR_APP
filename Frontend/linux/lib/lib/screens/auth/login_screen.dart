import 'package:flutter/material.dart';
import '../../core/api_client.dart';
import '../../models/utilisateur.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _login() async {
    setState(() => _isLoading = true);

    final email = _emailController.text.trim().toLowerCase();
    final password = _passwordController.text.trim();

    final user = await ApiClient.login(email, password);

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (user != null) {
      String route = '/candidate';
      switch (user.role) {
        case UserRole.CANDIDAT:
          route = '/candidate';
          break;
        case UserRole.EMPLOYE:
          route = '/employee';
          break;
        case UserRole.MANAGER:
          route = '/manager';
          break;
        case UserRole.ADMIN:
          route = '/admin';
          break;
      }
      Navigator.pushReplacementNamed(context, route);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Identifiants invalides')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('RecruitRole - Connexion')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            TextField(
              controller: _emailController,
              decoration: const InputDecoration(
                labelText: 'Email',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _passwordController,
              decoration: const InputDecoration(
                labelText: 'Mot de passe',
                border: OutlineInputBorder(),
              ),
              obscureText: true,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _login(),
            ),
            const SizedBox(height: 24),
            if (_isLoading)
              const CircularProgressIndicator()
            else
              ElevatedButton(
                onPressed: _login,
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size.fromHeight(50),
                ),
                child: const Text('Se connecter'),
              ),
            TextButton(
              onPressed: () => Navigator.pushNamed(context, '/register'),
              child: const Text("Pas encore de compte ? S'inscrire"),
            ),
            const Divider(height: 40),
            const Text('Comptes de test (password: Test1234):'),
            TextButton(
              onPressed: () => _emailController.text = 'candidat@test.com',
              child: const Text('candidat@test.com'),
            ),
            TextButton(
              onPressed: () => _emailController.text = 'employe@test.com',
              child: const Text('employe@test.com'),
            ),
            TextButton(
              onPressed: () => _emailController.text = 'manager@test.com',
              child: const Text('manager@test.com'),
            ),
            TextButton(
              onPressed: () => _emailController.text = 'admin@test.com',
              child: const Text('admin@test.com'),
            ),
          ],
        ),
      ),
    );
  }
}
