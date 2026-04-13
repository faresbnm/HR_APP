import 'package:flutter/material.dart';
import '../../../core/file_actions.dart';
import '../../../models/utilisateur.dart';

class EmployeeDocumentsListScreen extends StatelessWidget {
  final String title;
  final List<ProfileDocument> documents;

  const EmployeeDocumentsListScreen({
    super.key,
    required this.title,
    required this.documents,
  });

  static const _bg = Color(0xFF0B141B);
  static const _card = Color(0xFF101F2A);
  static const _textMuted = Color(0xFF94A3B8);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        title: Text(title),
      ),
      body: documents.isEmpty
          ? const Center(
              child: Text(
                'Aucun document.',
                style: TextStyle(color: _textMuted),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: documents.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (_, i) {
                final d = documents[i];
                return Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: _card,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.white12),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: const Color(0xFF1E293B),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(Icons.description_rounded, color: Color(0xFF38BDF8), size: 18),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          d.name,
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Ouvrir',
                        onPressed: () => FileActions.open(d),
                        icon: const Icon(Icons.visibility_rounded, color: _textMuted),
                      ),
                      IconButton(
                        tooltip: 'Télécharger',
                        onPressed: () => FileActions.download(d),
                        icon: const Icon(Icons.download_rounded, color: _textMuted),
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}
