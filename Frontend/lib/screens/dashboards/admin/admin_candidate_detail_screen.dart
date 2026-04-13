import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../core/candidatures_api.dart';
import '../../../core/documents_api.dart';
import '../../../core/file_actions.dart';
import '../../../core/http_client.dart';
import '../../../models/candidature.dart';
import '../../../models/offre.dart';
import '../../../models/utilisateur.dart';

class AdminCandidateDetailArgs {
  final String candidatureId;
  const AdminCandidateDetailArgs({required this.candidatureId});
}

class AdminCandidateDetailScreen extends StatefulWidget {
  final AdminCandidateDetailArgs args;
  const AdminCandidateDetailScreen({super.key, required this.args});

  @override
  State<AdminCandidateDetailScreen> createState() => _AdminCandidateDetailScreenState();
}

class _AdminCandidateDetailScreenState extends State<AdminCandidateDetailScreen> {
  static const _bg = Color(0xFF0B141B);
  static const _card = Color(0xFF101F2A);
  static const _muted = Color(0xFF7D8A97);
  static const _accent = Color(0xFF1FB6FF);

  late Future<_DetailData> _future;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<_DetailData> _load() async {
    final c = await CandidaturesApi.instance.getById(widget.args.candidatureId);

    // Offer (mini inclus la plupart du temps)
    Offre? offer = c.offer;
    if (offer == null) {
      try {
        final res = await HttpClient.instance.dio.get('/api/offers/${c.offreId}/');
        offer = Offre.fromJson(Map<String, dynamic>.from(res.data));
      } catch (_) {}
    }

    // Candidate
    Utilisateur? u;
    try {
      final res = await HttpClient.instance.dio.get('/users/${c.candidatId}/');
      u = Utilisateur.fromJson(Map<String, dynamic>.from(res.data));
    } catch (_) {}

    // CVs du profil (utile si candidat a plusieurs CV)
    List<ProfileDocument> profileCvs = const [];
    try {
      profileCvs = await DocumentsApi.instance.list(ownerId: c.candidatId, kind: 'cv');
    } catch (_) {}

    return _DetailData(candidature: c, candidate: u, offer: offer, profileCvs: profileCvs);
  }

  Future<void> _refresh() async {
    setState(() => _future = _load());
  }

  Future<ProfileDocument?> _fetchCandidatureCv(Candidature c) async {
    // 1) CV venant du profil (Document)
    final docId = (c.cvDocumentId ?? '').trim();
    final name = (c.cvName ?? 'cv.pdf').trim().isEmpty ? 'cv.pdf' : (c.cvName ?? 'cv.pdf').trim();
    try {
      Uint8List bytes;
      if (docId.isNotEmpty) {
        bytes = await DocumentsApi.instance.downloadBytes(docId);
        if (bytes.isEmpty) return null;
        return ProfileDocument(
          id: docId,
          name: name,
          updatedAt: DateTime.now(),
          bytes: bytes,
          mimeType: _mimeFromName(name),
          kind: 'cv',
          size: bytes.length,
          ownerId: c.candidatId,
        );
      }

      // 2) CV uploadé dans la candidature
      bytes = await CandidaturesApi.instance.downloadCvBytes(c.id);
      if (bytes.isEmpty) return null;
      return ProfileDocument(
        id: c.id,
        name: name,
        updatedAt: DateTime.now(),
        bytes: bytes,
        mimeType: _mimeFromName(name),
        kind: 'cv',
        size: bytes.length,
        ownerId: c.candidatId,
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> _openCv(Candidature c) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final doc = await _fetchCandidatureCv(c);
      if (!mounted) return;

      if (doc == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('CV introuvable pour cette candidature.')),
        );
        return;
      }
      await FileActions.open(doc);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _downloadCv(Candidature c) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final doc = await _fetchCandidatureCv(c);
      if (!mounted) return;

      if (doc == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('CV introuvable pour cette candidature.')),
        );
        return;
      }
      await FileActions.download(doc);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openProfileCv(ProfileDocument meta) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final bytes = await DocumentsApi.instance.downloadBytes(meta.id);
      final doc = meta.copyWith(
        bytes: bytes,
        mimeType: meta.mimeType ?? _mimeFromName(meta.name),
      );
      await FileActions.open(doc);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _downloadProfileCv(ProfileDocument meta) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final bytes = await DocumentsApi.instance.downloadBytes(meta.id);
      final doc = meta.copyWith(
        bytes: bytes,
        mimeType: meta.mimeType ?? _mimeFromName(meta.name),
      );
      await FileActions.download(doc);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        title: const Text('Détails candidature'),
        actions: [
          IconButton(
            onPressed: _busy ? null : _refresh,
            icon: const Icon(Icons.refresh),
            tooltip: 'Rafraîchir',
          ),
        ],
      ),
      body: FutureBuilder<_DetailData>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  'Erreur: ${snap.error}',
                  style: const TextStyle(color: Colors.white70),
                ),
              ),
            );
          }
          final data = snap.data;
          if (data == null) {
            return const Center(child: Text('Candidature introuvable'));
          }

          final c = data.candidature;
          final u = data.candidate;
          final o = data.offer;

          final name = (c.userFullName ?? '').trim().isNotEmpty
              ? (c.userFullName ?? '').trim()
              : '${u?.prenom ?? 'Candidat'} ${u?.nom ?? ''}'.trim();

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            children: [
              _headerCard(name: name, email: c.userEmail ?? u?.email, phone: c.userPhone ?? u?.telephone),
              const SizedBox(height: 12),
              _offerCard(o),
              const SizedBox(height: 12),
              _sectionTitle('CV de la candidature'),
              _cvCard(
                cvName: c.cvName,
                onOpen: _busy ? null : () => _openCv(c),
                onDownload: _busy ? null : () => _downloadCv(c),
              ),
              const SizedBox(height: 12),
              _sectionTitle('CVs du profil'),
              _profileCvsCard(data.profileCvs),
            ],
          );
        },
      ),
    );
  }

  Widget _sectionTitle(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: Colors.white70),
      ),
    );
  }

  Widget _headerCard({required String name, String? email, String? phone}) {
    return Container(
      decoration: BoxDecoration(color: _card, borderRadius: BorderRadius.circular(22)),
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: Colors.white12,
            child: Text(_initials(name), style: const TextStyle(fontWeight: FontWeight.w800)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
                const SizedBox(height: 4),
                if (email != null && email.trim().isNotEmpty)
                  Text(email, style: const TextStyle(color: _muted)),
                if (phone != null && phone.trim().isNotEmpty)
                  Text(phone, style: const TextStyle(color: _muted)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _offerCard(Offre? offer) {
    return Container(
      decoration: BoxDecoration(color: _card, borderRadius: BorderRadius.circular(22)),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(offer?.titre ?? 'Offre', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
          const SizedBox(height: 4),
          Text(
            [offer?.entreprise, offer?.lieu].where((e) => (e ?? '').trim().isNotEmpty).join(' • '),
            style: const TextStyle(color: _muted),
          ),
        ],
      ),
    );
  }

  Widget _cvCard({String? cvName, VoidCallback? onOpen, VoidCallback? onDownload}) {
    final hasName = (cvName ?? '').trim().isNotEmpty;
    return Container(
      decoration: BoxDecoration(color: _card, borderRadius: BorderRadius.circular(22)),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(hasName ? cvName!.trim() : 'CV', style: const TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onOpen,
                  icon: const Icon(Icons.visibility_outlined, size: 18),
                  label: const Text('Voir'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _accent,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: onDownload,
                  icon: const Icon(Icons.download, size: 18),
                  label: const Text('Télécharger'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _profileCvsCard(List<ProfileDocument> docs) {
    if (docs.isEmpty) {
      return Container(
        decoration: BoxDecoration(color: _card, borderRadius: BorderRadius.circular(22)),
        padding: const EdgeInsets.all(14),
        child: const Text('Aucun CV dans le profil.', style: TextStyle(color: Colors.white70)),
      );
    }

    return Container(
      decoration: BoxDecoration(color: _card, borderRadius: BorderRadius.circular(22)),
      padding: const EdgeInsets.all(6),
      child: Column(
        children: docs.map((d) {
          return ListTile(
            dense: true,
            title: Text(d.name, style: const TextStyle(fontWeight: FontWeight.w700)),
            subtitle: Text('Taille: ${d.size} octets', style: const TextStyle(color: _muted)),
            trailing: Wrap(
              spacing: 8,
              children: [
                IconButton(
                  onPressed: _busy ? null : () => _openProfileCv(d),
                  icon: const Icon(Icons.visibility_outlined),
                  tooltip: 'Voir',
                ),
                IconButton(
                  onPressed: _busy ? null : () => _downloadProfileCv(d),
                  icon: const Icon(Icons.download),
                  tooltip: 'Télécharger',
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  static String _mimeFromName(String name) {
    final n = name.toLowerCase();
    if (n.endsWith('.pdf')) return 'application/pdf';
    if (n.endsWith('.doc')) return 'application/msword';
    if (n.endsWith('.docx')) return 'application/vnd.openxmlformats-officedocument.wordprocessingml.document';
    if (n.endsWith('.png')) return 'image/png';
    if (n.endsWith('.jpg') || n.endsWith('.jpeg')) return 'image/jpeg';
    return 'application/octet-stream';
  }

  static String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return 'C';
    final a = parts.first.isNotEmpty ? parts.first[0] : 'C';
    final b = parts.length > 1 && parts.last.isNotEmpty ? parts.last[0] : '';
    return (a + b).toUpperCase();
  }
}

class _DetailData {
  final Candidature candidature;
  final Utilisateur? candidate;
  final Offre? offer;
  final List<ProfileDocument> profileCvs;

  const _DetailData({
    required this.candidature,
    required this.candidate,
    required this.offer,
    required this.profileCvs,
  });
}

