import 'package:flutter/material.dart';

import 'core/auth_storage.dart';
import 'core/local_notifications_service.dart';
import 'core/role_guard.dart';
import 'core/session_timeout_service.dart';
import 'models/utilisateur.dart';

import 'screens/auth/login_screen.dart';
import 'screens/auth/register_screen.dart';
import 'screens/auth/google_complete_screen.dart';
import 'screens/common/offer_detail_screen.dart';

import 'screens/dashboards/candidate/candidate_shell.dart';
import 'screens/dashboards/employee/employee_shell.dart';

import 'screens/dashboards/admin/admin_shell.dart';
import 'screens/dashboards/admin/admin_candidate_detail_screen.dart';
import 'screens/dashboards/admin/admin_interviews.dart';

// ✅ AJOUT: notifications dans settings (pas de dossier notifications)
import 'screens/settings/notifications_screen.dart';
import 'screens/settings/notification_preferences_screen.dart';

final GlobalKey<NavigatorState> _navKey = GlobalKey<NavigatorState>();
final RouteObserver<PageRoute<dynamic>> routeObserver =
    RouteObserver<PageRoute<dynamic>>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await LocalNotificationsService.instance.init();
  await SessionTimeoutService.instance.init(navigatorKey: _navKey);

  runApp(const RecruitRoleApp());
}

class RecruitRoleApp extends StatelessWidget {
  const RecruitRoleApp({super.key});

  @override
  Widget build(BuildContext context) {
    final role = AuthStorage.currentUser?.role;

    final String initialRoute = AuthStorage.isAuthenticated
        ? RoleGuard.dashboardRouteFor(role)
        : '/login';

    return MaterialApp(
      navigatorObservers: [routeObserver],
      navigatorKey: _navKey,
      debugShowCheckedModeBanner: false,
      title: 'RecruitRole MVP',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.indigo,
          brightness: Brightness.dark,
        ),
        inputDecorationTheme: const InputDecorationTheme(
          border: OutlineInputBorder(),
        ),
      ),
      initialRoute: initialRoute,
      routes: {
        '/login': (_) => const LoginScreen(),
        '/register': (_) => const RegisterScreen(),
        '/google-complete': (_) => const GoogleCompleteScreen(),

        '/candidate': (_) =>
            RoleGuard.guard(const CandidateShell(), UserRole.CANDIDAT),

        '/employee': (_) =>
            RoleGuard.guard(const EmployeeShell(), UserRole.EMPLOYE),
        '/manager': (_) =>
            RoleGuard.guardAny(const AdminShell(), {UserRole.MANAGER}),

        '/admin': (_) => RoleGuard.guard(const AdminShell(), UserRole.ADMIN),

        '/admin-interviews': (_) =>
            RoleGuard.guard(const AdminInterviewsScreen(), UserRole.ADMIN),
        '/manager-offers': (_) =>
            RoleGuard.guardAny(const AdminShell(), {UserRole.MANAGER}),

        '/offer-detail': (_) => RoleGuard.authOnly(const OfferDetailScreen()),

        '/notifications': (_) =>
            RoleGuard.authOnly(const NotificationsScreen()),
        '/notification-preferences': (_) =>
            RoleGuard.authOnly(const NotificationPreferencesScreen()),
      },

      builder: (context, child) {
        return SessionTimeoutListener(child: child ?? const SizedBox.shrink());
      },

      onGenerateRoute: (settings) {
        if (settings.name == '/admin-candidate-detail') {
          final args = settings.arguments;
          if (args is AdminCandidateDetailArgs) {
            return MaterialPageRoute(
              builder: (_) => RoleGuard.guard(
                AdminCandidateDetailScreen(args: args),
                UserRole.ADMIN,
              ),
            );
          }
        }
        return null;
      },

      onUnknownRoute: (_) =>
          MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
  }
}
