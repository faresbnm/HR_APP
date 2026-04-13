import 'package:flutter/material.dart';
import '../../../core/api_client.dart';
import '../../../models/offre.dart';

class CandidateAlertsScreen extends StatefulWidget {
  const CandidateAlertsScreen({super.key});

  @override
  State<CandidateAlertsScreen> createState() => _CandidateAlertsScreenState();
}

class _CandidateAlertsScreenState extends State<CandidateAlertsScreen> {
  static const _bg = Color(0xFF0B141B);
  static const _card = Color(0xFF101F2A);
  static const _accent = Color(0xFF1FB6FF);

  @override
  Widget build(BuildContext context) {
    final alerts = ApiClient.getMyAlerts();

    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        elevation: 0,
        title: const Text('Alertes'),
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: _accent,
        onPressed: _createAlert,
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        itemCount: alerts.length,
        itemBuilder: (context, i) {
          final a = alerts[i];

          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: _card,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(a.name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 6),
                      Text(
                        _summary(a),
                        style: const TextStyle(color: Colors.white60, fontSize: 12.5),
                      ),
                    ],
                  ),
                ),
                Switch(
                  value: a.enabled,
                  onChanged: (_) => setState(() => ApiClient.toggleAlert(a.id)),
                ),
                IconButton(
                  onPressed: () => setState(() => ApiClient.deleteAlert(a.id)),
                  icon: const Icon(Icons.delete_outline),
                  color: Colors.white70,
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  String _summary(OfferAlert a) {
    final parts = <String>[];
    if (a.query != null && a.query!.trim().isNotEmpty) parts.add('Recherche: ${a.query}');
    if (a.categorie != null) parts.add('Cat: ${a.categorie}');
    if (a.typeContrat != null) parts.add('Contrat: ${a.typeContrat.toString().split('.').last}');
    if (a.modeTravail != null) parts.add('Mode: ${a.modeTravail.toString().split('.').last}');
    if (a.lieu != null && a.lieu!.trim().isNotEmpty) parts.add('Lieu: ${a.lieu}');
    if (a.minSalaireK != null) parts.add('Min: ${a.minSalaireK}k€');
    if (parts.isEmpty) return 'Aucun filtre';
    return parts.join(' • ');
  }

  void _createAlert() {
    final nameCtrl = TextEditingController(text: 'Alerte Digiwevs');

    String query = '';
    String lieu = '';
    String? categorie;
    TypeContrat? contrat;
    ModeTravail? mode;
    int? minSalaire;

    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF0F1B24),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      isScrollControlled: true,
      builder: (ctx) {
        return StatefulBuilder(builder: (ctx, setModal) {
          return Padding(
            padding: EdgeInsets.fromLTRB(16, 14, 16, MediaQuery.of(ctx).viewInsets.bottom + 16),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Créer une alerte', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 12),

                  _field(ctx, 'Nom', nameCtrl),
                  const SizedBox(height: 10),

                  _simpleInput(
                    label: 'Recherche',
                    hint: 'Ex: Flutter, Designer...',
                    onChanged: (v) => setModal(() => query = v),
                  ),
                  const SizedBox(height: 10),

                  _simpleInput(
                    label: 'Lieu',
                    hint: 'Ex: Alger, Remote...',
                    onChanged: (v) => setModal(() => lieu = v),
                  ),
                  const SizedBox(height: 10),

                  _dropdown<String?>(
                    label: 'Catégorie',
                    value: categorie,
                    items: const {null: 'Toutes', 'Tech': 'Tech', 'Design': 'Design', 'Marketing': 'Marketing'},
                    onChanged: (v) => setModal(() => categorie = v),
                  ),
                  const SizedBox(height: 10),

                  _dropdown<TypeContrat?>(
                    label: 'Contrat',
                    value: contrat,
                    items: const {
                      null: 'Tous',
                      TypeContrat.CDI: 'CDI',
                      TypeContrat.CDD: 'CDD',
                      TypeContrat.STAGE: 'Stage',
                      TypeContrat.FREELANCE: 'Freelance'
                    },
                    onChanged: (v) => setModal(() => contrat = v),
                  ),
                  const SizedBox(height: 10),

                  _dropdown<ModeTravail?>(
                    label: 'Mode de travail',
                    value: mode,
                    items: const {
                      null: 'Tous',
                      ModeTravail.REMOTE: 'Remote',
                      ModeTravail.HYBRIDE: 'Hybride',
                      ModeTravail.PRESENTIEL: 'Présentiel',
                    },
                    onChanged: (v) => setModal(() => mode = v),
                  ),
                  const SizedBox(height: 10),

                  _dropdown<int?>(
                    label: 'Salaire minimum (k€)',
                    value: minSalaire,
                    items: const {null: 'Peu importe', 30: '30k€', 40: '40k€', 50: '50k€', 60: '60k€', 70: '70k€'},
                    onChanged: (v) => setModal(() => minSalaire = v),
                  ),

                  const SizedBox(height: 16),

                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        ApiClient.addAlert(
                          name: nameCtrl.text.trim().isEmpty ? 'Alerte' : nameCtrl.text.trim(),
                          query: query.trim().isEmpty ? null : query.trim(),
                          lieu: lieu.trim().isEmpty ? null : lieu.trim(),
                          categorie: categorie,
                          typeContrat: contrat,
                          modeTravail: mode,
                          minSalaireK: minSalaire,
                        );
                        Navigator.pop(ctx);
                        setState(() {});
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _accent,
                        foregroundColor: Colors.white,
                        minimumSize: const Size.fromHeight(48),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      child: const Text('Créer'),
                    ),
                  ),
                ],
              ),
            ),
          );
        });
      },
    );
  }

  Widget _field(BuildContext context, String label, TextEditingController ctrl) {
    return Container(
      decoration: BoxDecoration(color: Colors.white10, borderRadius: BorderRadius.circular(14)),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: TextField(
        controller: ctrl,
        style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(
          border: InputBorder.none,
          labelText: label,
          labelStyle: const TextStyle(color: Colors.white60),
        ),
      ),
    );
  }

  Widget _simpleInput({required String label, required String hint, required ValueChanged<String> onChanged}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        Container(
          decoration: BoxDecoration(color: Colors.white10, borderRadius: BorderRadius.circular(14)),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: TextField(
            onChanged: onChanged,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              border: InputBorder.none,
              hintText: hint,
              hintStyle: const TextStyle(color: Colors.white38, fontSize: 13),
            ),
          ),
        ),
      ],
    );
  }

  Widget _dropdown<T>({
    required String label,
    required T value,
    required Map<T, String> items,
    required ValueChanged<T?> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        Container(
          decoration: BoxDecoration(color: Colors.white10, borderRadius: BorderRadius.circular(14)),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: DropdownButton<T>(
            value: value,
            isExpanded: true,
            dropdownColor: const Color(0xFF0F1B24),
            iconEnabledColor: Colors.white70,
            underline: const SizedBox.shrink(),
            items: items.entries
                .map((e) => DropdownMenuItem<T>(
                      value: e.key,
                      child: Text(e.value, style: const TextStyle(color: Colors.white)),
                    ))
                .toList(),
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }
}
