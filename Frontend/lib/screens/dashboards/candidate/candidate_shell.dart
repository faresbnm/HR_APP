import 'package:flutter/material.dart';

import '../../../core/notifications_store.dart';

import 'candidate_applications.dart';
import 'candidate_interviews.dart';
import 'candidate_profile.dart';
import 'candidate_offers_screen.dart';

class CandidateShell extends StatefulWidget {
  const CandidateShell({super.key});

  @override
  State<CandidateShell> createState() => _CandidateShellState();
}

class _CandidateShellState extends State<CandidateShell> {
  int _currentIndex = 0;

  final GlobalKey<CandidateApplicationsState> _appsKey =
      GlobalKey<CandidateApplicationsState>();

  late final List<Widget> _screens = [
    const CandidateOffersScreen(),
    CandidateApplications(key: _appsKey),
    const CandidateInterviewsScreen(),
    const CandidateProfile(),
  ];

  @override
  void initState() {
    super.initState();
    // Lance le polling des notifications dès l'entrée dans le dashboard.
    NotificationsStore.instance.init();
  }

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
        onTap: (index) {
          setState(() => _currentIndex = index);

          // Avec IndexedStack, l'onglet "Candidatures" ne se recrée pas,
          // donc on force un reload quand il devient actif.
          if (index == 1) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              _appsKey.currentState?.reload();
            });
          }
        },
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
