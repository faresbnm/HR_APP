import 'dart:async';
import 'package:flutter/material.dart';

import 'auth_storage.dart';
import 'auth_api.dart';
import 'security_settings_store.dart';

class SessionTimeoutService {
  SessionTimeoutService._();
  static final SessionTimeoutService instance = SessionTimeoutService._();

  final SecuritySettingsStore _store = const SecuritySettingsStore();
  Timer? _timer;
  int _minutes = 15;

  GlobalKey<NavigatorState>? _navKey;

  /// À appeler une fois au démarrage (main.dart)
  Future<void> init({required GlobalKey<NavigatorState> navigatorKey}) async {
    _navKey = navigatorKey;
    _minutes = await _store.getSessionTimeoutMinutes();
    _restartTimer();
  }

  /// À appeler après changement du timeout
  Future<void> refreshSettings() async {
    _minutes = await _store.getSessionTimeoutMinutes();
    _restartTimer();
  }

  /// À appeler à chaque interaction utilisateur
  void registerUserActivity() {
    _restartTimer();
  }

  void _restartTimer() {
    _timer?.cancel();
    if (_minutes <= 0) return;

    _timer = Timer(Duration(minutes: _minutes), _onTimeout);
  }

  void _onTimeout() {
    // Si pas connecté => rien
    if (AuthStorage.currentUser == null) return;

    AuthApi.instance.logout();
    // Navigation vers /login (sans contexte)
    final nav = _navKey?.currentState;
    if (nav == null) return;
    nav.pushNamedAndRemoveUntil('/login', (route) => false);
  }

  void dispose() {
    _timer?.cancel();
  }
}

/// Wrapper global à mettre autour de ton app
class SessionTimeoutListener extends StatelessWidget {
  final Widget child;
  const SessionTimeoutListener({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => SessionTimeoutService.instance.registerUserActivity(),
      onPointerMove: (_) => SessionTimeoutService.instance.registerUserActivity(),
      onPointerUp: (_) => SessionTimeoutService.instance.registerUserActivity(),
      child: child,
    );
  }
}
