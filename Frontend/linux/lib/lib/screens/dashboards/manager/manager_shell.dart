import 'package:flutter/material.dart';
import '../../common/offer_list_screen.dart';
import 'manager_pipeline.dart';
import 'manager_interviews.dart';

class ManagerShell extends StatefulWidget {
  const ManagerShell({super.key});

  @override
  State<ManagerShell> createState() => _ManagerShellState();
}

class _ManagerShellState extends State<ManagerShell> {
  int _currentIndex = 0;

  final List<Widget> _screens = [
    const OfferListScreen(showCreateButton: true),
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
        onTap: (index) => setState(() => _currentIndex = index),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.list), label: 'Offres'),
          BottomNavigationBarItem(icon: Icon(Icons.account_tree), label: 'Pipeline'),
          BottomNavigationBarItem(icon: Icon(Icons.event), label: 'Entretiens'),
        ],
      ),
    );
  }
}
