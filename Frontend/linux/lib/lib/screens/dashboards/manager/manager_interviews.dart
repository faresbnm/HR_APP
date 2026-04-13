import 'package:flutter/material.dart';
import '../../../core/api_client.dart';
import '../../../models/entretien.dart';

class ManagerInterviews extends StatefulWidget {
  const ManagerInterviews({super.key});

  @override
  State<ManagerInterviews> createState() => _ManagerInterviewsState();
}

class _ManagerInterviewsState extends State<ManagerInterviews> {
  late List<Entretien> _interviews;

  @override
  void initState() {
    super.initState();
    _interviews = ApiClient.getAllInterviews();
  }

  void _showPlanDialog() {
    final candIdController = TextEditingController();
    final locationController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Planifier un entretien'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: candIdController, decoration: const InputDecoration(labelText: 'ID Candidature')),
            TextField(controller: locationController, decoration: const InputDecoration(labelText: 'Lien ou Lieu')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annuler')),
          ElevatedButton(
            onPressed: () {
              final newInterview = Entretien(
                id: 'e${_interviews.length + 1}',
                candidatureId: candIdController.text,
                debut: DateTime.now().add(const Duration(days: 7)),
                fin: DateTime.now().add(const Duration(days: 7, hours: 1)),
                mode: EntretienMode.VISIO,
                lienOuLieu: locationController.text,
                statut: EntretienStatut.PLANIFIE,
              );
              ApiClient.addInterview(newInterview);
              setState(() => _interviews = ApiClient.getAllInterviews());
              Navigator.pop(context);
            },
            child: const Text('Planifier'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Gestion Entretiens'),
        actions: [
          IconButton(onPressed: _showPlanDialog, icon: const Icon(Icons.add_alarm)),
        ],
      ),
      body: ListView.builder(
        itemCount: _interviews.length,
        itemBuilder: (context, index) {
          final interview = _interviews[index];
          return ListTile(
            leading: const Icon(Icons.event),
            title: Text('Candidature: ${interview.candidatureId}'),
            subtitle: Text('${interview.debut.toString().split('.')[0]} - ${interview.mode.toString().split('.').last}'),
            trailing: Chip(label: Text(interview.statut.toString().split('.').last)),
          );
        },
      ),
    );
  }
}
