import 'package:flutter/material.dart';
import '../../../core/api_client.dart';
import '../../../core/documents_api.dart';
import '../../../core/file_actions.dart';
import '../../../models/demande.dart';

class EmployeeRequestDetailScreen extends StatefulWidget {
  final String requestId;
  const EmployeeRequestDetailScreen({super.key, required this.requestId});

  @override
  State<EmployeeRequestDetailScreen> createState() =>
      _EmployeeRequestDetailScreenState();
}

class _EmployeeRequestDetailScreenState
    extends State<EmployeeRequestDetailScreen> {
  static const _bg = Color(0xFF0B141B);
  static const _card = Color(0xFF101922);
  static const _muted = Color(0xFF94A3B8);
  static const _primary = Color(0xFF137FEC);

  Demande? _d;
  bool _hasChanges = false;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    setState(() => _d = ApiClient.getDemandeById(widget.requestId));
  }

  bool get _canEditOrDelete {
    final d = _d;
    final me = ApiClient.getMyProfile();
    if (d == null || me == null) return false;
    final own = d.requesterUserId == me.id;
    final editable =
        d.statut == DemandeStatut.EN_ATTENTE ||
        d.statut == DemandeStatut.CORRECTION_DEMANDEE;
    return own && editable;
  }

  @override
  Widget build(BuildContext context) {
    final d = _d;
    if (d == null) {
      return const Scaffold(
        backgroundColor: _bg,
        body: Center(
          child: Text(
            'Demande introuvable',
            style: TextStyle(color: Colors.white70),
          ),
        ),
      );
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        Navigator.pop(context, _hasChanges);
      },
      child: Scaffold(
        backgroundColor: _bg,
        appBar: AppBar(
          backgroundColor: _bg,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => Navigator.pop(context, _hasChanges),
          ),
          title: const Text('Detail de la requete'),
          actions: [
            if (_canEditOrDelete)
              IconButton(
                tooltip: 'Modifier',
                onPressed: _openEditSheet,
                icon: const Icon(Icons.edit_outlined),
              ),
            if (_canEditOrDelete)
              IconButton(
                tooltip: 'Supprimer',
                onPressed: _confirmDelete,
                icon: const Icon(Icons.delete_outline),
              ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 120),
          children: [
            _buildSummaryCard(d),
            const SizedBox(height: 14),
            _buildTimelineCard(d),
            const SizedBox(height: 14),
            _buildJustificationsCard(d),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryCard(Demande d) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _typeLabel(d.type),
                      style: const TextStyle(
                        color: _primary,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.4,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      d.titre,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Ref: ${d.id}',
                      style: const TextStyle(color: _muted, fontSize: 12),
                    ),
                  ],
                ),
              ),
              _chip(
                _statusLabel(d.statut).toUpperCase(),
                _statusColor(d.statut),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(height: 1, color: Colors.white12),
          const SizedBox(height: 14),
          const Text(
            'Description',
            style: TextStyle(
              color: _muted,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            d.description,
            style: const TextStyle(color: Color(0xFFD1D5DB), height: 1.35),
          ),
        ],
      ),
    );
  }

  Widget _buildTimelineCard(Demande d) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Statut de validation',
            style: TextStyle(
              color: _muted,
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.4,
            ),
          ),
          const SizedBox(height: 12),
          ..._buildTimeline(d),
        ],
      ),
    );
  }

  Widget _buildJustificationsCard(Demande d) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Justificatifs',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: _openJustificationPicker,
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Ajouter'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (d.piecesJointes.isEmpty)
            const Text(
              'Aucun justificatif ajoute.',
              style: TextStyle(color: _muted),
            )
          else
            ...d.piecesJointes.map(
              (p) => Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF0B141B),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.white12),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.attach_file_rounded,
                      color: _muted,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        p.name,
                        style: const TextStyle(color: Color(0xFFD1D5DB)),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (_canEditOrDelete)
                      IconButton(
                        tooltip: 'Supprimer',
                        onPressed: () => _confirmRemoveAttachment(p),
                        icon: const Icon(
                          Icons.delete_outline_rounded,
                          color: Color(0xFFF87171),
                          size: 18,
                        ),
                      ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _chip(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w700,
          fontSize: 12,
        ),
      ),
    );
  }

  String _statusLabel(DemandeStatut s) {
    switch (s) {
      case DemandeStatut.EN_ATTENTE:
        return 'En attente';
      case DemandeStatut.APPROUVEE:
        return 'Approuvee';
      case DemandeStatut.REJETEE:
        return 'Rejetee';
      case DemandeStatut.CORRECTION_DEMANDEE:
        return 'Correction demandee';
    }
  }

  Color _statusColor(DemandeStatut s) {
    switch (s) {
      case DemandeStatut.EN_ATTENTE:
        return const Color(0xFFFBBF24);
      case DemandeStatut.APPROUVEE:
        return const Color(0xFF34D399);
      case DemandeStatut.REJETEE:
        return const Color(0xFFF87171);
      case DemandeStatut.CORRECTION_DEMANDEE:
        return const Color(0xFF93C5FD);
    }
  }

  String _typeLabel(DemandeType t) {
    switch (t) {
      case DemandeType.CONGE:
      case DemandeType.REPLANIFICATION_ENTRETIEN:
        return 'Conges';
      case DemandeType.ACCES_COMPTE_EMPLOYE:
        return 'Acces compte';
      case DemandeType.CANDIDATURE:
        return 'Candidature';
      case DemandeType.NOTE_FRAIS:
      case DemandeType.CONTRAT:
        return 'Note de frais';
      case DemandeType.GENERAL:
      case DemandeType.AUTRE:
        return 'General';
    }
  }

  List<Widget> _buildTimeline(Demande d) {
    final s = d.statut;
    final firstDate = d.historique.isNotEmpty
        ? d.historique.first.date
        : DateTime.now();

    final steps = <_StepData>[
      _StepData(
        title: 'Soumis',
        subtitle: '${_fmtDateTime(firstDate)} - Demande employee envoyee',
        state: _StepState.done,
        icon: Icons.check_rounded,
      ),
      _StepData(
        title: s == DemandeStatut.CORRECTION_DEMANDEE
            ? 'Correction demandee'
            : 'En cours de validation',
        subtitle: s == DemandeStatut.EN_ATTENTE
            ? 'En attente du manager'
            : s == DemandeStatut.CORRECTION_DEMANDEE
            ? 'Action employee requise'
            : 'Validation manager terminee',
        state: _StepState.done,
        icon: s == DemandeStatut.CORRECTION_DEMANDEE
            ? Icons.edit_note_rounded
            : Icons.hourglass_empty_rounded,
      ),
      _StepData(
        title: s == DemandeStatut.REJETEE ? 'Rejetee' : 'Approuvee',
        subtitle: s == DemandeStatut.REJETEE
            ? 'Decision finale: rejet'
            : 'Etape finale apres validation RH',
        state: s == DemandeStatut.APPROUVEE || s == DemandeStatut.REJETEE
            ? _StepState.done
            : _StepState.todo,
        icon: s == DemandeStatut.REJETEE
            ? Icons.close_rounded
            : Icons.check_circle_rounded,
      ),
    ];

    final out = <Widget>[];
    for (var i = 0; i < steps.length; i++) {
      final step = steps[i];
      out.add(
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Column(
              children: [
                Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    color: step.state == _StepState.done
                        ? _primary
                        : const Color(0xFF1E293B),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    step.icon,
                    size: 14,
                    color: step.state == _StepState.done
                        ? Colors.white
                        : const Color(0xFF64748B),
                  ),
                ),
                if (i < steps.length - 1)
                  Container(
                    width: 2,
                    height: 32,
                    color: const Color(0xFF1E293B),
                    margin: const EdgeInsets.symmetric(vertical: 4),
                  ),
              ],
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      step.title,
                      style: TextStyle(
                        color: step.state == _StepState.done
                            ? Colors.white
                            : const Color(0xFF64748B),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      step.subtitle,
                      style: TextStyle(
                        color: step.state == _StepState.done
                            ? _muted
                            : const Color(0xFF475569),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    }
    return out;
  }

  String _fmtDateTime(DateTime d) {
    String two(int v) => v.toString().padLeft(2, '0');
    return '${two(d.day)}/${two(d.month)}/${d.year} ${two(d.hour)}:${two(d.minute)}';
  }

  Future<void> _openJustificationPicker() async {
    final d = _d;
    if (d == null) return;
    if (!_canEditOrDelete) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Upload autorise seulement en attente/correction.'),
        ),
      );
      return;
    }

    final picked = await FileActions.pickDocument();
    if (picked == null) return;

    final name = picked.name.trim();
    if (name.isEmpty) return;

    try {
      String? uploadedUrl;
      String? uploadedDocumentId;
      try {
        final uploaded = await DocumentsApi.instance.upload(
          bytes: picked.bytes,
          filename: picked.name,
          kind: 'demande_attachment',
          demandeId: d.id,
        );
        uploadedUrl = uploaded.url;
        uploadedDocumentId = uploaded.id;
      } catch (_) {}

      final ok = await ApiClient.instance.addJustificationToMyDemandeAsync(
        id: d.id,
        piece: DemandePieceJointe(
          name: name,
          url: uploadedUrl,
          documentId: uploadedDocumentId,
        ),
      );

      if (!mounted) return;
      if (ok) {
        _hasChanges = true;
        _reload();
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Justificatif ajoute: $name')));
      } else {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Ajout refuse.')));
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Ajout impossible: $e')));
    }
  }

  Future<void> _confirmRemoveAttachment(DemandePieceJointe piece) async {
    final d = _d;
    if (d == null || !_canEditOrDelete) return;

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Supprimer le justificatif ?'),
        content: Text(piece.name),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );

    if (ok != true) return;

    try {
      final removed = await ApiClient.instance
          .removeJustificationFromMyDemandeAsync(
            demandeId: d.id,
            documentId: piece.documentId,
            name: piece.name,
          );
      if (!mounted) return;
      if (removed) {
        _hasChanges = true;
        _reload();
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Justificatif supprime.')));
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Suppression impossible: $e')));
    }
  }

  Future<void> _openEditSheet() async {
    final d = _d;
    if (d == null) return;
    final titleCtrl = TextEditingController(text: d.titre);
    final descCtrl = TextEditingController(text: d.description);
    DemandePriorite prio = d.priorite;

    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: _card,
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.fromLTRB(
            16,
            16,
            16,
            16 + MediaQuery.of(ctx).viewInsets.bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleCtrl,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(labelText: 'Titre'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: descCtrl,
                minLines: 3,
                maxLines: 5,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(labelText: 'Description'),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<DemandePriorite>(
                initialValue: prio,
                dropdownColor: _card,
                items: const [
                  DropdownMenuItem(
                    value: DemandePriorite.BASSE,
                    child: Text('Basse'),
                  ),
                  DropdownMenuItem(
                    value: DemandePriorite.NORMALE,
                    child: Text('Normale'),
                  ),
                  DropdownMenuItem(
                    value: DemandePriorite.HAUTE,
                    child: Text('Haute'),
                  ),
                ],
                onChanged: (v) => prio = v ?? prio,
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Enregistrer'),
              ),
            ],
          ),
        );
      },
    );

    if (ok != true) return;
    final done = await ApiClient.instance.updateMyDemandeAsync(
      id: d.id,
      titre: titleCtrl.text.trim(),
      description: descCtrl.text.trim(),
      priorite: prio,
    );
    if (!mounted) return;
    if (done) {
      _hasChanges = true;
      _reload();
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Demande modifiee.')));
    } else {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Modification refusee.')));
    }
  }

  Future<void> _confirmDelete() async {
    final d = _d;
    if (d == null) return;
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Supprimer la demande ?'),
        content: const Text('Cette action est definitive.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (yes != true) return;
    final done = await ApiClient.instance.deleteMyDemandeAsync(d.id);
    if (!mounted) return;
    if (done) {
      Navigator.pop(context, true);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Demande supprimee.')));
    } else {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Suppression refusee.')));
    }
  }
}

enum _StepState { done, todo }

class _StepData {
  final String title;
  final String subtitle;
  final _StepState state;
  final IconData icon;

  const _StepData({
    required this.title,
    required this.subtitle,
    required this.state,
    required this.icon,
  });
}
