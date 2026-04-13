import 'package:flutter/material.dart';
import '../../../core/api_client.dart';
import '../../../core/documents_api.dart';
import '../../../core/file_actions.dart';
import '../../../models/demande.dart';
import '../../../models/utilisateur.dart';

class EmployeeRequestCreateScreen extends StatefulWidget {
  const EmployeeRequestCreateScreen({super.key});

  @override
  State<EmployeeRequestCreateScreen> createState() =>
      _EmployeeRequestCreateScreenState();
}

class _EmployeeRequestCreateScreenState
    extends State<EmployeeRequestCreateScreen> {
  static const _bg = Color(0xFF0B141B);
  static const _card = Color(0xFF101F2A);

  final _formKey = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();

  String _type = 'Note de frais';
  String _priority = 'Moyenne';
  List<ProfileDocument> _uploadedDocs = const [];

  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    _amountCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final prio = switch (_priority) {
      'Haute' => DemandePriorite.HAUTE,
      'Basse' => DemandePriorite.BASSE,
      _ => DemandePriorite.NORMALE,
    };

    final type = switch (_type) {
      'Conges' => DemandeType.CONGE,
      'General' => DemandeType.GENERAL,
      'Note de frais' => DemandeType.NOTE_FRAIS,
      _ => DemandeType.GENERAL,
    };

    final descBase = _descCtrl.text.trim();
    final amountText = _amountCtrl.text.trim();
    final descWithAmount = _type == 'Note de frais' && amountText.isNotEmpty
        ? '$descBase\n\nMontant declare: $amountText EUR'
        : descBase;

    final created = await ApiClient.instance.createMyDemandeAsync(
      type: type,
      titre: _titleCtrl.text.trim(),
      description: descWithAmount,
      priorite: prio,
      piecesJointes: const [],
    );

    if (created != null && _uploadedDocs.isNotEmpty) {
      await _attachUploadedDocsToDemande(created.id);
    }

    if (!mounted) return;
    Navigator.pop(context, created != null);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          created != null ? 'Requete creee.' : 'Creation impossible.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        title: const Text('Nouvelle Requete'),
        backgroundColor: _bg,
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _fieldCard(
              child: DropdownButtonFormField<String>(
                initialValue: _type,
                decoration: _decoration('Type de requete'),
                dropdownColor: _card,
                items: const [
                  DropdownMenuItem(
                    value: 'Note de frais',
                    child: Text('Note de frais'),
                  ),
                  DropdownMenuItem(value: 'Conges', child: Text('Conges')),
                  DropdownMenuItem(value: 'General', child: Text('General')),
                ],
                onChanged: (v) {
                  setState(() {
                    _type = v ?? _type;
                    if (_type != 'Note de frais') {
                      _amountCtrl.clear();
                    }
                  });
                },
              ),
            ),
            const SizedBox(height: 10),
            _fieldCard(
              child: TextFormField(
                controller: _titleCtrl,
                style: const TextStyle(color: Colors.white),
                decoration: _decoration('Titre'),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Titre obligatoire'
                    : null,
              ),
            ),
            const SizedBox(height: 10),
            if (_type == 'Note de frais') ...[
              _fieldCard(
                child: TextFormField(
                  controller: _amountCtrl,
                  style: const TextStyle(color: Colors.white),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: _decoration('Montant (EUR) - optionnel'),
                ),
              ),
              const SizedBox(height: 10),
            ],
            _fieldCard(
              child: DropdownButtonFormField<String>(
                initialValue: _priority,
                decoration: _decoration('Priorite'),
                dropdownColor: _card,
                items: const [
                  DropdownMenuItem(value: 'Basse', child: Text('Basse')),
                  DropdownMenuItem(value: 'Moyenne', child: Text('Moyenne')),
                  DropdownMenuItem(value: 'Haute', child: Text('Haute')),
                ],
                onChanged: (v) => setState(() => _priority = v ?? _priority),
              ),
            ),
            const SizedBox(height: 10),
            _fieldCard(
              child: TextFormField(
                controller: _descCtrl,
                minLines: 4,
                maxLines: 6,
                style: const TextStyle(color: Colors.white),
                decoration: _decoration('Description'),
                validator: (v) => (v == null || v.trim().length < 10)
                    ? 'Description trop courte'
                    : null,
              ),
            ),
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: _uploadJustificatifForRequest,
              icon: const Icon(Icons.upload_file_rounded),
              label: const Text('Telecharger justificatif'),
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFF93C5FD),
                side: const BorderSide(color: Color(0xFF334155)),
              ),
            ),
            if (_uploadedDocs.isNotEmpty) ...[
              const SizedBox(height: 10),
              ..._uploadedDocs.map(
                (d) => Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.attach_file_rounded,
                        color: Color(0xFF94A3B8),
                        size: 16,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          d.name,
                          style: const TextStyle(
                            color: Color(0xFFCBD5E1),
                            fontSize: 12,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: _submit,
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF1FB6FF),
                foregroundColor: Colors.white,
                minimumSize: const Size.fromHeight(48),
              ),
              icon: const Icon(Icons.send_rounded),
              label: const Text('Soumettre la requete'),
            ),
          ],
        ),
      ),
    );
  }

  static InputDecoration _decoration(String label) => InputDecoration(
    labelText: label,
    labelStyle: const TextStyle(color: Color(0xFF94A3B8)),
    enabledBorder: const OutlineInputBorder(
      borderSide: BorderSide(color: Color(0xFF334155)),
    ),
    focusedBorder: const OutlineInputBorder(
      borderSide: BorderSide(color: Color(0xFF1FB6FF)),
    ),
  );

  static Widget _fieldCard({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF1E293B)),
      ),
      child: child,
    );
  }

  Future<void> _uploadJustificatifForRequest() async {
    final picked = await FileActions.pickDocument();
    if (picked == null || !mounted) return;
    setState(() {
      _uploadedDocs = [..._uploadedDocs, picked];
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Justificatif telecharge: ${picked.name}')),
    );
  }

  Future<void> _attachUploadedDocsToDemande(String demandeId) async {
    for (final doc in _uploadedDocs) {
      try {
        final uploaded = await DocumentsApi.instance.upload(
          bytes: doc.bytes,
          filename: doc.name,
          kind: 'demande_attachment',
          demandeId: demandeId,
        );
        await ApiClient.instance.addJustificationToMyDemandeAsync(
          id: demandeId,
          piece: DemandePieceJointe(
            name: uploaded.name,
            url: uploaded.url,
            documentId: uploaded.id,
          ),
        );
      } catch (_) {
        await ApiClient.instance.addJustificationToMyDemandeAsync(
          id: demandeId,
          piece: DemandePieceJointe(name: doc.name),
        );
      }
    }
  }
}
