import 'package:flutter/material.dart';

import 'admin_candidate_detail_screen.dart';

class AdminCandidaturesEntryScreen extends StatefulWidget {
  const AdminCandidaturesEntryScreen({super.key});

  @override
  State<AdminCandidaturesEntryScreen> createState() => _AdminCandidaturesEntryScreenState();
}

class _AdminCandidaturesEntryScreenState extends State<AdminCandidaturesEntryScreen> {
  static const _bg = Color(0xFF0B141B);

  final TextEditingController _idCtrl = TextEditingController(text: 'c1'); // mets un id existant dans ton mock

  @override
  void dispose() {
    _idCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        title: const Text('Candidatures (Admin)'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            const Text(
              "Tu n'as pas de page liste. Entre l'ID d'une candidature pour ouvrir la page détail.",
              style: TextStyle(color: Colors.white70),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _idCtrl,
              decoration: InputDecoration(
                hintText: 'Ex: c1',
                filled: true,
                fillColor: Colors.white10,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton.icon(
                onPressed: () {
                  final id = _idCtrl.text.trim();
                  if (id.isEmpty) return;
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => AdminCandidateDetailScreen(
                        args: AdminCandidateDetailArgs(candidatureId: id),
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.open_in_new),
                label: const Text('Ouvrir la candidature'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
