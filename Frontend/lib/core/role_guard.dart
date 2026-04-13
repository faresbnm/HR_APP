import 'package:flutter/material.dart';
import 'auth_storage.dart';
import '../models/utilisateur.dart';

class RoleGuard {
  static bool get isAuth => AuthStorage.isAuthenticated;
  static UserRole? get role => AuthStorage.currentUser?.role;

  /// Juste "auth obligatoire"
  static Widget authOnly(Widget screen) {
    if (!isAuth) {
      return const Scaffold(
        body: Center(child: Text('Accès refusé: Non authentifié')),
      );
    }
    return screen;
  }

  /// Autorise un rôle (Admin bypass)
  static Widget guard(Widget screen, UserRole requiredRole) {
    return guardAny(screen, {requiredRole});
  }

  /// Autorise plusieurs rôles (Admin bypass)
  static Widget guardAny(Widget screen, Set<UserRole> allowedRoles) {
    if (!isAuth) {
      return const Scaffold(
        body: Center(child: Text('Accès refusé: Non authentifié')),
      );
    }

    // Admin a accès partout
    if (role == UserRole.ADMIN) return screen;

    if (role == null || !allowedRoles.contains(role)) {
      return const Scaffold(
        body: Center(child: Text('Accès refusé: Rôle insuffisant')),
      );
    }

    return screen;
  }

  /// Dashboard initial selon rôle
  static String dashboardRouteFor(UserRole? r) {
    switch (r) {
      case UserRole.ADMIN:
        return '/admin';
      case UserRole.MANAGER:
        return '/manager';
      case UserRole.EMPLOYE:
        return '/employee';
      case UserRole.CANDIDAT:
      default:
        return '/candidate';
    }
  }
}

class OnboardingPermissions {
  static UserRole? get _role => AuthStorage.currentUser?.role;

  static bool get isAdmin => _role == UserRole.ADMIN || _role == UserRole.MANAGER;
  static bool get canCreateOnboarding =>
      _role == UserRole.ADMIN || _role == UserRole.MANAGER;
  static bool get canManageOnboarding =>
      _role == UserRole.ADMIN || _role == UserRole.MANAGER;
}
