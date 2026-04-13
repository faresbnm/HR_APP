import 'package:flutter/material.dart';
import 'auth_storage.dart';
import '../models/utilisateur.dart';

class RoleGuard {
  static bool hasRole(UserRole role) {
    return AuthStorage.currentUser?.role == role;
  }

  static bool canAccessDashboard(UserRole role) {
    if (!AuthStorage.isAuthenticated) return false;
    return AuthStorage.currentUser?.role == role;
  }

  static Widget guard(Widget screen, UserRole requiredRole) {
    if (!AuthStorage.isAuthenticated) {
      // In a real app, this would redirect
      return const Center(child: Text('Accès refusé: Non authentifié'));
    }
    if (AuthStorage.currentUser?.role != requiredRole) {
      return const Center(child: Text('Accès refusé: Rôle insuffisant'));
    }
    return screen;
  }
}
