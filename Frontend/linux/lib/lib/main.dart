import 'package:flutter/material.dart';

import 'core/auth_storage.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/register_screen.dart';
import 'screens/common/offer_detail_screen.dart';
import 'screens/dashboards/admin/admin_offers.dart';
import 'screens/dashboards/admin/admin_shell.dart';
import 'screens/dashboards/candidate/candidate_shell.dart';
import 'screens/dashboards/employee/employee_shell.dart';
import 'screens/dashboards/manager/manager_offers.dart';
import 'screens/dashboards/manager/manager_shell.dart';

void main() {
  runApp(const RecruitRoleApp());
}

class RecruitRoleApp extends StatelessWidget {
  const RecruitRoleApp({super.key});

  @override
  Widget build(BuildContext context) {
    final initialRoute = AuthStorage.isAuthenticated ? '/candidate' : '/login';

    return MaterialApp(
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

        '/candidate': (_) => const CandidateShell(),
        '/employee': (_) => const EmployeeShell(),
        '/manager': (_) => const ManagerShell(),
        '/admin': (_) => const AdminShell(),

        // candidat (détails public)
        '/offer-detail': (_) => const OfferDetailScreen(),

        // admin/manager (offres + CRUD)
        '/admin-offers': (_) => const AdminOffersScreen(),
        '/manager-offers': (_) => const ManagerOffersScreen(),
      },
    );
  }
}
