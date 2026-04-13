import 'package:flutter/material.dart';

import '../../../core/notifications_store.dart';

import 'admin_pipeline.dart';
import 'admin_interviews.dart';
import 'admin_offers_screen.dart';
import 'admin_integrations_screen.dart';
import 'admin_profile_settings_screen.dart';

class AdminShell extends StatefulWidget {
  const AdminShell({super.key});

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  int _currentIndex = 0;

  final List<Widget> _screens = [
    const AdminPipelineScreen(),
    const AdminInterviewsScreen(),
    const AdminOffersScreen(),
    const AdminIntegrationsScreen(),
    const AdminProfileSettingsScreen(),
  ];

  @override
  void initState() {
    super.initState();
    NotificationsStore.instance.init();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _currentIndex, children: _screens),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        type: BottomNavigationBarType.fixed,
        onTap: (i) => setState(() => _currentIndex = i),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.how_to_reg), label: 'Pipeline'),
          BottomNavigationBarItem(icon: Icon(Icons.event), label: 'Entretiens'),
          BottomNavigationBarItem(icon: Icon(Icons.work_outline), label: 'Offres'),
          BottomNavigationBarItem(icon: Icon(Icons.rocket_launch_rounded), label: 'Integration'),
          BottomNavigationBarItem(icon: Icon(Icons.person_outline), label: 'Profil'),
        ],
      ),
    );
  }
}
