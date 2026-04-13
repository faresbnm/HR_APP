import 'package:flutter/material.dart';

import 'employee_documents_screen.dart';
import 'employee_home_screen.dart';
import 'employee_onboarding_screen.dart';
import 'employee_requests_screen.dart';
import 'employee_profile.dart';

class EmployeeShell extends StatefulWidget {
  const EmployeeShell({super.key});

  @override
  State<EmployeeShell> createState() => _EmployeeShellState();
}

class _EmployeeShellState extends State<EmployeeShell> {
  int _currentIndex = 0;
  int _homeRefreshTick = 0;
  int _requestsRefreshTick = 0;
  int _documentsRefreshTick = 0;

  List<Widget> _screens() => [
        EmployeeHomeScreen(key: ValueKey('employee_home_$_homeRefreshTick')),
        EmployeeRequestsScreen(key: ValueKey('employee_requests_$_requestsRefreshTick')),
        EmployeeDocumentsScreen(key: ValueKey('employee_docs_$_documentsRefreshTick')),
        const EmployeeOnboardingScreen(),
        const EmployeeProfile(),
      ];

  @override
  Widget build(BuildContext context) {
    const pageBg = Color(0xFF0B141B);
    const actionBlue = Color(0xFF1FB6FF);

    return Scaffold(
      backgroundColor: pageBg,
      extendBody: true,
      body: IndexedStack(index: _currentIndex, children: _screens()),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        type: BottomNavigationBarType.fixed,
        onTap: (index) {
          setState(() {
            if (index == 0) _homeRefreshTick++;
            if (index == 1) _requestsRefreshTick++;
            if (index == 2) _documentsRefreshTick++;
            _currentIndex = index;
          });
        },
        backgroundColor: pageBg,
        elevation: 0,
        selectedItemColor: actionBlue,
        unselectedItemColor: Colors.white.withValues(alpha: 0.65),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home_rounded), label: 'Accueil'),
          BottomNavigationBarItem(icon: Icon(Icons.description_rounded), label: 'Requêtes'),
          BottomNavigationBarItem(icon: Icon(Icons.folder_rounded), label: 'Documents'),
          BottomNavigationBarItem(icon: Icon(Icons.rocket_launch_rounded), label: 'Onboarding'),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profil'),
        ],
      ),
    );
  }
}
