import 'package:flutter/material.dart';
import '../../common/offer_list_screen.dart';
import '../manager/manager_pipeline.dart';
import '../manager/manager_interviews.dart';
import 'admin_users.dart';

class AdminShell extends StatefulWidget {
  const AdminShell({super.key});

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  int _currentIndex = 0;

  final List<Widget> _screens = [
    const OfferListScreen(showCreateButton: true),
    const AdminUsersScreen(),
    const ManagerPipeline(),
    const ManagerInterviews(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: _screens,
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        type: BottomNavigationBarType.fixed,
        onTap: (index) => setState(() => _currentIndex = index),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.list), label: 'Offres'),
          BottomNavigationBarItem(icon: Icon(Icons.people), label: 'Utilisateurs'),
          BottomNavigationBarItem(icon: Icon(Icons.account_tree), label: 'Pipeline'),
          BottomNavigationBarItem(icon: Icon(Icons.event), label: 'Entretiens'),
        ],
      ),
    );
  }
}
