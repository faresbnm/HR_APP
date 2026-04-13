import 'package:flutter/material.dart';
import '../../../core/api_client.dart';
import '../../../models/candidature.dart';

class ManagerPipeline extends StatefulWidget {
  const ManagerPipeline({super.key});

  @override
  State<ManagerPipeline> createState() => _ManagerPipelineState();
}

class _ManagerPipelineState extends State<ManagerPipeline> {
  late List<Candidature> _applications;

  @override
  void initState() {
    super.initState();
    _applications = ApiClient.getAllApplications();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pipeline Candidatures')),
      body: ListView.builder(
        itemCount: _applications.length,
        itemBuilder: (context, index) {
          final app = _applications[index];
          return Card(
            margin: const EdgeInsets.all(8),
            child: ExpansionTile(
              title: Text('Offre: ${app.offreId}'),
              subtitle: Text('Candidat ID: ${app.candidatId}'),
              trailing: Chip(label: Text(app.statut.toString().split('.').last)),
              children: [
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Changer le statut:', style: TextStyle(fontWeight: FontWeight.bold)),
                      Wrap(
                        spacing: 8,
                        children: CandidatureStatut.values.map((status) {
                          return ChoiceChip(
                            label: Text(status.toString().split('.').last),
                            selected: app.statut == status,
                            onSelected: (selected) {
                              if (selected) {
                                ApiClient.updateApplicationStatus(app.id, status);
                                setState(() => _applications = ApiClient.getAllApplications());
                              }
                            },
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
