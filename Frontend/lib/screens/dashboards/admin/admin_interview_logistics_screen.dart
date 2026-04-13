import 'package:flutter/material.dart';

import '../../../core/api_client.dart';
import '../../../models/entretien.dart';

class AdminInterviewLogisticsScreen extends StatefulWidget {
  final String interviewId;

  const AdminInterviewLogisticsScreen({super.key, required this.interviewId});

  @override
  State<AdminInterviewLogisticsScreen> createState() =>
      _AdminInterviewLogisticsScreenState();
}

class _AdminInterviewLogisticsScreenState
    extends State<AdminInterviewLogisticsScreen> {
  final _linkCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();

  bool _saving = false;
  bool _init = false;
  EntretienMode _mode = EntretienMode.VISIO;

  @override
  void dispose() {
    _linkCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final api = ApiClient.instance;

    return Scaffold(
      appBar: AppBar(title: const Text("Logistique")),
      body: FutureBuilder<Entretien?>(
        future: api.getInterviewById(widget.interviewId),
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snap.hasError) {
            return Center(child: Text("Erreur: ${snap.error}"));
          }

          final e = snap.data;
          if (e == null) {
            return const Center(child: Text("Entretien introuvable"));
          }

          if (!_init) {
            _init = true;
            _mode = e.mode;
            _linkCtrl.text = e.lienOuLieu;
            _noteCtrl.text = e.notesInterviewer ?? '';
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _headerCard(e),
              const SizedBox(height: 16),

              const Text(
                "TYPE D'ENTRETIEN",
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 10),

              _modeSelector(),

              const SizedBox(height: 20),

              _linkField(),

              const SizedBox(height: 20),

              TextField(
                controller: _noteCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: "Notes logistiques (Optionnel)",
                  hintText: "Ex: Appelez le candidat en cas de retard...",
                  border: OutlineInputBorder(),
                ),
              ),

              const SizedBox(height: 20),

              _mapPlaceholder(),

              const SizedBox(height: 24),

              FilledButton.icon(
                icon: const Icon(Icons.save),
                onPressed: _saving
                    ? null
                    : () async {
                        setState(() => _saving = true);
                        try {
                          await api.saveLogistics(
                            interviewId: e.id,
                            lienOuLieu: _linkCtrl.text.trim(),
                          );
                          if (!mounted) return;
                          Navigator.pop(context, true);
                        } finally {
                          if (mounted) setState(() => _saving = false);
                        }
                      },
                label: const Text("Enregistrer les modifications"),
              ),
            ],
          );
        },
      ),
    );
  }

  // ---------------------------------------------------
  // UI widgets
  // ---------------------------------------------------

  Widget _headerCard(Entretien e) {
    return Card(
      child: ListTile(
        leading: const CircleAvatar(child: Icon(Icons.person)),
        title: const Text("Entretien"),
        subtitle: Text("${e.debut}"),
        trailing: const Icon(Icons.event),
      ),
    );
  }

  Widget _modeSelector() {
    Widget btn(EntretienMode m, IconData icon, String label) {
      final selected = _mode == m;

      return Expanded(
        child: GestureDetector(
          onTap: _saving ? null : () => setState(() => _mode = m),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              color: selected ? Colors.blue : Colors.white10,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white12),
            ),
            child: Column(
              children: [
                Icon(icon, color: selected ? Colors.white : Colors.white70),
                const SizedBox(height: 6),
                Text(
                  label,
                  style: TextStyle(
                    color: selected ? Colors.white : Colors.white70,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Row(
      children: [
        btn(EntretienMode.VISIO, Icons.videocam, "Vidéo"),
        const SizedBox(width: 10),
        btn(EntretienMode.PRESENTIEL, Icons.location_on, "Bureau"),
        const SizedBox(width: 10),
        btn(EntretienMode.TELEPHONE, Icons.phone, "Appel"),
      ],
    );
  }

  Widget _linkField() {
    String label;
    String hint;

    switch (_mode) {
      case EntretienMode.VISIO:
        label = "Lien Visio (Zoom/Meet)";
        hint = "https://...";
        break;
      case EntretienMode.PRESENTIEL:
        label = "Lieu / Adresse";
        hint = "Ex: Bureau 402, Paris";
        break;
      case EntretienMode.TELEPHONE:
        label = "Numéro de téléphone";
        hint = "Ex: +33 6 00 00 00 00";
        break;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _linkCtrl,
                decoration: InputDecoration(
                  border: const OutlineInputBorder(),
                  hintText: hint,
                ),
              ),
            ),
            const SizedBox(width: 10),
            if (_mode == EntretienMode.VISIO)
              FilledButton(
                onPressed: _saving
                    ? null
                    : () {
                        final link = ApiClient.generateVideoLink();
                        setState(() => _linkCtrl.text = link);
                      },
                child: const Text("Générer"),
              ),
          ],
        ),
      ],
    );
  }

  Widget _mapPlaceholder() {
    return Container(
      height: 120,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        color: Colors.white10,
        border: Border.all(color: Colors.white12),
      ),
      alignment: Alignment.center,
      child: const Text("Carte disponible pour l’option Bureau"),
    );
  }
}
