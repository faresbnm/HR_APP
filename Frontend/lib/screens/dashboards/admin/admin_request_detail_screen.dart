import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/api_client.dart';
import '../../../core/api_config.dart';
import '../../../core/documents_api.dart';
import '../../../core/file_actions.dart';
import '../../../models/demande.dart';
import '../../../models/utilisateur.dart';

class AdminRequestDetailScreen extends StatefulWidget {
  final String requestId;

  const AdminRequestDetailScreen({super.key, required this.requestId});

  @override
  State<AdminRequestDetailScreen> createState() =>
      _AdminRequestDetailScreenState();
}

class _AdminRequestDetailScreenState extends State<AdminRequestDetailScreen> {
  static const _bg = Color(0xFF0B141B);
  static const _card = Color(0xFF0E1B24);
  static const _muted = Color(0xFF7D8A97);
  static const _primary = Color(0xFF1FB6FF);

  final _api = ApiClient.instance;
  final _commentCtrl = TextEditingController();

  bool _loading = true;
  bool _submitting = false;
  Demande? _demande;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _commentCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (mounted) {
      setState(() {
        _loading = true;
      });
    }
    try {
      await _api.fetchAllDemandes();
      final current = ApiClient.getDemandeById(widget.requestId);
      if (!mounted) return;
      setState(() {
        _demande = current;
        _commentCtrl.text = current?.managerComment ?? _commentCtrl.text;
      });
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  String _fmt(DateTime d) {
    final day = d.day.toString().padLeft(2, '0');
    final month = d.month.toString().padLeft(2, '0');
    return '$day/$month/${d.year}';
  }

  String _typeLabel(DemandeType type) {
    switch (type) {
      case DemandeType.CONGE:
      case DemandeType.REPLANIFICATION_ENTRETIEN:
        return 'Conges';
      case DemandeType.ACCES_COMPTE_EMPLOYE:
        return 'Acces compte employe';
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

  String _statusLabel(DemandeStatut status) {
    switch (status) {
      case DemandeStatut.EN_ATTENTE:
        return 'EN ATTENTE';
      case DemandeStatut.APPROUVEE:
        return 'APPROUVEE';
      case DemandeStatut.REJETEE:
        return 'REJETEE';
      case DemandeStatut.CORRECTION_DEMANDEE:
        return 'CORRECTION DEMANDEE';
    }
  }

  Color _statusColor(DemandeStatut status) {
    switch (status) {
      case DemandeStatut.EN_ATTENTE:
        return const Color(0xFFF0A500);
      case DemandeStatut.APPROUVEE:
        return const Color(0xFF39D98A);
      case DemandeStatut.REJETEE:
        return const Color(0xFFFF5A7A);
      case DemandeStatut.CORRECTION_DEMANDEE:
        return const Color(0xFF4DA3FF);
    }
  }

  Widget _section(String title, Widget child) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }

  Uri? _pieceUri(DemandePieceJointe piece) {
    final url = piece.url?.trim() ?? '';
    if (url.isNotEmpty) {
      return Uri.tryParse(url);
    }
    final localPath = piece.localPath?.trim() ?? '';
    if (localPath.isNotEmpty) {
      return Uri.file(localPath);
    }
    return null;
  }

  String? _documentIdFromPiece(DemandePieceJointe piece) {
    final direct = piece.documentId?.trim() ?? '';
    if (direct.isNotEmpty) return direct;

    String? pickFromRaw(String? raw) {
      final value = raw?.trim() ?? '';
      if (value.isEmpty) return null;
      final uri = Uri.tryParse(value);
      final path = uri?.path ?? value;
      final match = RegExp(r'/documents/([^/]+)/').firstMatch(path);
      return match?.group(1);
    }

    return pickFromRaw(piece.url) ?? pickFromRaw(piece.localPath);
  }

  Future<ProfileDocument?> _resolvePieceAsDocument(
    DemandePieceJointe piece,
    Demande demande,
  ) async {
    final docId = _documentIdFromPiece(piece);
    if (docId != null && docId.isNotEmpty) {
      final bytes = await DocumentsApi.instance.downloadBytes(docId);
      return ProfileDocument(
        id: docId,
        name: piece.name,
        updatedAt: DateTime.now(),
        bytes: bytes,
        kind: 'demande_attachment',
      );
    }

    final docs = await DocumentsApi.instance.list(
      kind: 'demande_attachment',
      demandeId: demande.id,
    );
    final match = docs
        .where((d) => d.name.trim() == piece.name.trim())
        .toList();
    if (match.isEmpty) return null;

    final doc = match.first;
    final bytes = await DocumentsApi.instance.downloadBytes(doc.id);
    return doc.copyWith(bytes: bytes);
  }

  Uri? _absolutePieceUri(DemandePieceJointe piece) {
    final uri = _pieceUri(piece);
    if (uri == null) return null;
    if (uri.hasScheme) return uri;
    final base = Uri.tryParse(ApiConfig.baseUrl);
    if (base == null) return uri;
    return base.resolveUri(uri);
  }

  Future<void> _downloadPiece(DemandePieceJointe piece) async {
    final demande = _demande;
    if (demande == null) return;
    try {
      final doc = await _resolvePieceAsDocument(piece, demande);
      if (doc != null) {
        await FileActions.download(doc);
        return;
      }
    } catch (_) {}

    final uri = _absolutePieceUri(piece);
    if (uri != null) {
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (ok) return;
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Impossible de telecharger ce fichier.')),
      );
    }
  }

  Future<void> _review(DemandeStatut status) async {
    final current = _demande;
    if (current == null || _submitting) return;

    setState(() => _submitting = true);
    try {
      await _api.reviewDemandeAsync(
        demandeId: current.id,
        statut: status,
        managerComment: _commentCtrl.text.trim().isEmpty
            ? null
            : _commentCtrl.text.trim(),
      );
      await _load();
      if (!mounted) return;
      final message = switch (status) {
        DemandeStatut.APPROUVEE => 'Demande approuvee.',
        DemandeStatut.REJETEE => 'Demande rejetee.',
        DemandeStatut.CORRECTION_DEMANDEE => 'Correction demandee.',
        _ => 'Mise a jour effectuee.',
      };
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Action impossible: $e')));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = _demande;

    if (_loading) {
      return const Scaffold(
        backgroundColor: _bg,
        body: Center(child: CircularProgressIndicator(color: _primary)),
      );
    }

    if (d == null) {
      return Scaffold(
        backgroundColor: _bg,
        appBar: AppBar(backgroundColor: _bg, title: const Text('Details')),
        body: const Center(
          child: Text(
            'Demande introuvable',
            style: TextStyle(color: Colors.white),
          ),
        ),
      );
    }

    final canManage =
        d.statut == DemandeStatut.EN_ATTENTE ||
        d.statut == DemandeStatut.CORRECTION_DEMANDEE;
    final user = ApiClient.getUserById(d.requesterUserId);
    final name = user == null
        ? 'Utilisateur'
        : '${user.prenom} ${user.nom}'.trim();

    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        title: const Text(
          'Details de la demande',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 20),
        children: [
          Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: _statusColor(d.statut).withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: _statusColor(d.statut).withValues(alpha: 0.35),
                ),
              ),
              child: Text(
                _statusLabel(d.statut),
                style: TextStyle(
                  color: _statusColor(d.statut),
                  fontWeight: FontWeight.w900,
                  fontSize: 12,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: _card,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.white12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const CircleAvatar(
                      backgroundColor: Color(0xFF13243D),
                      child: Icon(Icons.person, color: Colors.white70),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(d.id, style: const TextStyle(color: _muted)),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  'Type de demande',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.5),
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _typeLabel(d.type),
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                if (d.dateDebut != null || d.dateFin != null)
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Date debut',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.5),
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              d.dateDebut == null ? '-' : _fmt(d.dateDebut!),
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Date fin',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.5),
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              d.dateFin == null ? '-' : _fmt(d.dateFin!),
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _section(
            'Motif de la demande',
            Text(
              d.description,
              style: const TextStyle(color: Colors.white70, height: 1.35),
            ),
          ),
          const SizedBox(height: 12),
          _section(
            'Commentaire manager (optionnel)',
            TextField(
              controller: _commentCtrl,
              maxLines: 4,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'Ajouter une raison ou un feedback...',
                hintStyle: const TextStyle(color: _muted),
                filled: true,
                fillColor: _bg,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          _section(
            'Pieces jointes',
            d.piecesJointes.isEmpty
                ? const Text(
                    'Aucune piece jointe',
                    style: TextStyle(color: Colors.white54),
                  )
                : Column(
                    children: [
                      for (final piece in d.piecesJointes)
                        Container(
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
                                  piece.name,
                                  style: const TextStyle(
                                    color: Color(0xFFD1D5DB),
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              IconButton(
                                tooltip: 'Telecharger',
                                onPressed: () => _downloadPiece(piece),
                                icon: const Icon(
                                  Icons.download_rounded,
                                  color: Color(0xFF93C5FD),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
          ),
          const SizedBox(height: 12),
          _section(
            'Historique',
            d.historique.isEmpty
                ? const Text(
                    'Aucun historique',
                    style: TextStyle(color: Colors.white54),
                  )
                : Column(
                    children: [
                      for (final item in d.historique)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              color: _primary,
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ),
                          title: Text(
                            item.titre,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          subtitle: Text(
                            '${_fmt(item.date)} - ${item.date.hour.toString().padLeft(2, '0')}:${item.date.minute.toString().padLeft(2, '0')}'
                            '${item.details == null ? '' : ' - ${item.details}'}',
                            style: const TextStyle(color: _muted),
                          ),
                        ),
                    ],
                  ),
          ),
          const SizedBox(height: 14),
          if (canManage) ...[
            SizedBox(
              height: 52,
              child: ElevatedButton.icon(
                onPressed: _submitting
                    ? null
                    : () => _review(DemandeStatut.APPROUVEE),
                icon: const Icon(Icons.check_circle_outline),
                label: const Text(
                  'Approuver',
                  style: TextStyle(fontWeight: FontWeight.w900),
                ),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 52,
              child: OutlinedButton.icon(
                onPressed: _submitting
                    ? null
                    : () => _review(DemandeStatut.REJETEE),
                icon: const Icon(Icons.close),
                label: const Text(
                  'Rejeter',
                  style: TextStyle(fontWeight: FontWeight.w900),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
