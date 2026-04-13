import 'package:flutter/material.dart';

import '../../../core/api_client.dart';
import '../../../models/entretien.dart';

class AdminInterviewCloseScreen extends StatefulWidget {
  final String interviewId;
  final bool readOnly;

  const AdminInterviewCloseScreen({
    super.key,
    required this.interviewId,
    this.readOnly = false,
  });

  @override
  State<AdminInterviewCloseScreen> createState() => _AdminInterviewCloseScreenState();
}

class _AdminInterviewCloseScreenState extends State<AdminInterviewCloseScreen> {
  double soft = 4.0;
  double tech = 4.0;
  double culture = 4.0;

  final _noteCtrl = TextEditingController();
  bool _saving = false;
  bool _initFromData = false;

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final api = ApiClient.instance;

    return Scaffold(
      appBar: AppBar(title: const Text('Mise à jour post-entretien')),
      body: FutureBuilder<Entretien?>(
        future: api.getInterviewById(widget.interviewId),
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snap.hasError) {
            return Padding(
              padding: const EdgeInsets.all(16),
              child: Text('Erreur: ${snap.error}'),
            );
          }

          final e = snap.data;
          if (e == null) {
            return const Center(child: Text('Entretien introuvable'));
          }

          if (!_initFromData) {
            _initFromData = true;
            soft = (e.scoreSoft ?? soft).clamp(0.0, 5.0).toDouble();
            tech = (e.scoreTech ?? tech).clamp(0.0, 5.0).toDouble();
            culture = (e.scoreCulture ?? culture).clamp(0.0, 5.0).toDouble();
            _noteCtrl.text = e.notesInterviewer ?? '';
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _scoreTile('Soft skills', soft, widget.readOnly ? null : (v) => setState(() => soft = v)),
              _scoreTile('Technique', tech, widget.readOnly ? null : (v) => setState(() => tech = v)),
              _scoreTile('Culture', culture, widget.readOnly ? null : (v) => setState(() => culture = v)),
              const SizedBox(height: 12),
              TextField(
                controller: _noteCtrl,
                maxLines: 4,
                readOnly: widget.readOnly,
                decoration: const InputDecoration(labelText: 'Notes intervieweur'),
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: _saving
                    ? null
                    : widget.readOnly
                        ? () => Navigator.of(context).pop(false)
                        : () async {
                            setState(() => _saving = true);
                            try {
                              await api.completeInterview(
                                interviewId: e.id,
                                scores: {
                                  'soft': soft,
                                  'tech': tech,
                                  'culture': culture,
                                },
                                note: _noteCtrl.text.trim(),
                              );

                              if (!mounted) return;
                              Navigator.of(context).pop(true);
                            } finally {
                              if (mounted) setState(() => _saving = false);
                            }
                          },
                child: _saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(widget.readOnly ? 'Retour' : 'Terminer & mettre à jour pipeline'),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _scoreTile(String label, double value, ValueChanged<double>? onChanged) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('$label: ${value.toStringAsFixed(1)}'),
            Slider(
              min: 0,
              max: 5,
              divisions: 50,
              value: value.clamp(0.0, 5.0).toDouble(),
              onChanged: onChanged,
            ),
          ],
        ),
      ),
    );
  }
}
