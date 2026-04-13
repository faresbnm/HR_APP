import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../core/auth_api.dart';
import '../../core/role_guard.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  static const String kWebClientId =
      '699538012989-dehv1pgo2i2n4kbhnhklnp71u41bq7pg.apps.googleusercontent.com';

  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();

  bool _isLoading = false;
  bool _obscurePassword = true;

  late final GoogleSignIn _google;

  @override
  void initState() {
    super.initState();

    _google = GoogleSignIn(
      clientId: kIsWeb ? kWebClientId : null,
      serverClientId: kIsWeb ? null : kWebClientId,
      scopes: const ['openid', 'email', 'profile'],
    );
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _loginEmailPassword() async {
    setState(() => _isLoading = true);
    try {
      final email = _emailCtrl.text.trim();
      final password = _passwordCtrl.text;

      if (email.isEmpty || password.isEmpty) {
        throw Exception('Email et mot de passe requis.');
      }

      final user = await AuthApi.instance.login(email: email, password: password);

      final route = RoleGuard.dashboardRouteFor(user.role);
      if (!mounted) return;
      Navigator.pushNamedAndRemoveUntil(context, route, (_) => false);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _loginWithGoogle() async {
    setState(() => _isLoading = true);
    try {
      final acc = await _google.signIn();
      if (acc == null) {
        setState(() => _isLoading = false);
        return;
      }

      final auth = await acc.authentication;
      final idToken = auth.idToken;
      final accessToken = auth.accessToken;

      final res = await AuthApi.instance.googleStart(
        idToken: idToken,
        accessToken: accessToken,
      );

      if (!mounted) return;

      if (res.status == 'LOGIN' && res.user != null) {
        final route = RoleGuard.dashboardRouteFor(res.user!.role);
        Navigator.pushNamedAndRemoveUntil(context, route, (_) => false);
        return;
      }

      if (res.status == 'SIGNUP_REQUIRED' && res.signupToken != null) {
        Navigator.pushNamed(
          context,
          '/google-complete',
          arguments: {'signup_token': res.signupToken!},
        );
        return;
      }

      throw Exception("État OAuth inattendu: ${res.status}");
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _goToRegister() {
    Navigator.pushNamed(context, '/register');
  }

  @override
  Widget build(BuildContext context) {
    final isBusy = _isLoading;

    return Scaffold(
      appBar: AppBar(
        title: const Text('RecruitRole - Connexion'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 700),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                TextField(
                  controller: _emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Email',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _passwordCtrl,
                  obscureText: _obscurePassword,
                  decoration: InputDecoration(
                    labelText: 'Mot de passe',
                    border: const OutlineInputBorder(),
                    suffixIcon: IconButton(
                      onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                      icon: Icon(_obscurePassword ? Icons.visibility : Icons.visibility_off),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: isBusy ? null : _loginEmailPassword,
                    child: Text(isBusy ? '...' : 'Se connecter'),
                  ),
                ),
                const SizedBox(height: 10),
                TextButton(
                  onPressed: isBusy ? null : _goToRegister,
                  child: const Text("Pas encore de compte ? S'inscrire"),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: OutlinedButton(
                    onPressed: isBusy ? null : _loginWithGoogle,
                    child: const Text('Continuer avec Google'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}