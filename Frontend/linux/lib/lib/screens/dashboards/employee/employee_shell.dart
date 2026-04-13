import 'package:flutter/material.dart';
import '../candidate/candidate_applications.dart';
import '../candidate/candidate_interviews.dart';
import '../candidate/candidate_profile.dart';
import '../candidate/candidate_offers_screen.dart';

class EmployeeShell extends StatefulWidget {
  const EmployeeShell({super.key});

  @override
  State<EmployeeShell> createState() => _EmployeeShellState();
}

class _EmployeeShellState extends State<EmployeeShell> {
  int _currentIndex = 0;

  final List<Widget> _screens = [
    const CandidateOffersScreen(),
    const CandidateApplications(),
    const CandidateInterviews(),
    const CandidateProfile(),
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
          BottomNavigationBarItem(icon: Icon(Icons.search), label: 'Offres'),
          BottomNavigationBarItem(icon: Icon(Icons.description), label: 'Candidatures'),
          BottomNavigationBarItem(icon: Icon(Icons.event), label: 'Entretiens'),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profil'),
        ],
      ),
    );
  }
}
