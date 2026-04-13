import 'package:flutter/material.dart';

import '../../../core/api_client.dart';
import '../../../core/file_actions.dart';
import '../../../models/utilisateur.dart';

class EmployeeDocumentsScreen extends StatefulWidget {
  const EmployeeDocumentsScreen({super.key});

  @override
  State<EmployeeDocumentsScreen> createState() =>
      _EmployeeDocumentsScreenState();
}

class _EmployeeDocumentsScreenState extends State<EmployeeDocumentsScreen> {
  static const _bg = Color(0xFF0B141B);
  static const _card = Color(0xFF101F2A);
  static const _primary = Color(0xFF137FEC);
  static const _muted = Color(0xFF94A3B8);

  final ApiClient _api = ApiClient.instance;

  bool _loading = true;
  int _tabIndex = 0; // 0 paie, 1 docs partages
  List<EmployeePayslipItem> _payslips = const [];
  List<ProfileDocument> _sharedDocs = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final payslips = await _api.getEmployeePayslips();
    final folders = await _api.getEmployeeDocumentFolders();
    final docs = <ProfileDocument>[];
    for (final f in folders) {
      final d = await _api.getEmployeeFolderDocuments(folderLabel: f.label);
      docs.addAll(d);
    }
    final unique = <String, ProfileDocument>{};
    for (final d in docs) {
      unique['${d.id}|${d.name}'] = d;
    }

    if (!mounted) return;
    setState(() {
      _payslips = payslips;
      _sharedDocs = unique.values.toList()
        ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      _loading = false;
    });
  }

  Future<void> _viewPayslip(EmployeePayslipItem p) async {
    if (p.fileBytes != null && p.fileBytes!.isNotEmpty) {
      await FileActions.open(
        ProfileDocument(
          id: p.id,
          name: p.fileName,
          updatedAt: p.issuedAt,
          bytes: p.fileBytes!,
          mimeType: p.fileMimeType ?? 'application/pdf',
        ),
      );
      return;
    }

    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: _card,
      builder: (_) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Detail bulletin',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 10),
            _kv('Periode', p.monthLabel),
            _kv('Statut', p.status.name),
            _kv('Fichier', p.fileName),
            const SizedBox(height: 6),
            const Text(
              'Aucun fichier binaire disponible. Affichage metadonnees.',
              style: TextStyle(color: _muted, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _downloadPayslip(EmployeePayslipItem p) async {
    if (p.fileBytes == null || p.fileBytes!.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Aucun fichier associe a ce bulletin')),
      );
      return;
    }
    await FileActions.download(
      ProfileDocument(
        id: p.id,
        name: p.fileName,
        updatedAt: p.issuedAt,
        bytes: p.fileBytes!,
        mimeType: p.fileMimeType ?? 'application/pdf',
      ),
    );
  }

  Future<void> _viewDoc(ProfileDocument d) async {
    if (d.bytes.isEmpty) {
      if (!mounted) return;
      await showModalBottomSheet<void>(
        context: context,
        backgroundColor: _card,
        builder: (_) => Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Detail document',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              _kv('Nom', d.name),
              _kv('Date', _fmtDate(d.updatedAt)),
              const SizedBox(height: 6),
              const Text(
                'Aucun fichier binaire disponible.',
                style: TextStyle(color: _muted, fontSize: 12),
              ),
            ],
          ),
        ),
      );
      return;
    }
    await FileActions.open(d);
  }

  Future<void> _downloadDoc(ProfileDocument d) async {
    if (d.bytes.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Aucun fichier associe a ce document')),
      );
      return;
    }
    await FileActions.download(d);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: Column(
          children: [
            _header(),
            Expanded(
              child: _loading
                  ? const Center(
                      child: CircularProgressIndicator(color: _primary),
                    )
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                        children: [
                          if (_tabIndex == 0) _payslipSection(),
                          if (_tabIndex == 1) _sharedDocsSection(),
                        ],
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _header() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Colors.white12)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFF1E293B),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.folder_shared_rounded, color: _primary),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Mes Documents',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              IconButton(
                onPressed: _load,
                icon: const Icon(Icons.search_rounded, color: Colors.white70),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _tabButton('Bulletins de Paie', 0),
              _tabButton('Documents Partages', 1),
            ],
          ),
        ],
      ),
    );
  }

  Widget _tabButton(String label, int index) {
    final selected = _tabIndex == index;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _tabIndex = index),
        child: Container(
          padding: const EdgeInsets.only(bottom: 10, top: 4),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: selected ? _primary : Colors.transparent,
                width: 3,
              ),
            ),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: selected ? _primary : Colors.white60,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }

  Widget _payslipSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.payments_rounded, color: _primary),
            const SizedBox(width: 6),
            const Expanded(
              child: Text(
                'Bulletins de Paie',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Text(
              '${DateTime.now().year}',
              style: const TextStyle(
                color: _muted,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        ..._payslips.map(
          (p) => Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _card,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white12),
            ),
            child: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: const Color(0xFF7F1D1D).withValues(alpha: 0.25),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFF7F1D1D)),
                  ),
                  child: const Icon(
                    Icons.picture_as_pdf_rounded,
                    color: Color(0xFFEF4444),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        p.monthLabel,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Bulletin disponible',
                        style: const TextStyle(
                          color: _primary,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => _viewPayslip(p),
                  icon: const Icon(
                    Icons.visibility_rounded,
                    color: Colors.white70,
                  ),
                ),
                IconButton(
                  onPressed: () => _downloadPayslip(p),
                  icon: const Icon(Icons.download_rounded, color: _primary),
                ),
              ],
            ),
          ),
        ),
        if (_payslips.isEmpty)
          const Padding(
            padding: EdgeInsets.only(top: 20),
            child: Center(
              child: Text(
                'Aucun bulletin publie pour le moment.',
                style: TextStyle(color: _muted),
              ),
            ),
          ),
      ],
    );
  }

  Widget _sharedDocsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: const [
            Icon(Icons.admin_panel_settings_rounded, color: _primary),
            SizedBox(width: 6),
            Expanded(
              child: Text(
                'Documents Partages',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        ..._sharedDocs.map((d) {
          final icon = _docIcon(d.name);
          final signed = d.name.toLowerCase().contains('contrat');
          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _card,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: _primary.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(icon, color: _primary),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            d.name,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Recu le ${_fmtDate(d.updatedAt)}',
                            style: const TextStyle(color: _muted, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    if (signed)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(
                            0xFF22C55E,
                          ).withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: const Text(
                          'Signe',
                          style: TextStyle(
                            color: Color(0xFF22C55E),
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _viewDoc(d),
                        icon: const Icon(Icons.visibility_rounded, size: 16),
                        label: const Text('Voir'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white70,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () => _downloadDoc(d),
                        style: FilledButton.styleFrom(
                          backgroundColor: _primary,
                        ),
                        icon: const Icon(Icons.download_rounded, size: 16),
                        label: const Text('Telecharger'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        }),
        if (_sharedDocs.isEmpty)
          const Padding(
            padding: EdgeInsets.only(top: 20),
            child: Center(
              child: Text(
                'Aucun document partage pour le moment.',
                style: TextStyle(color: _muted),
              ),
            ),
          ),
      ],
    );
  }

  IconData _docIcon(String name) {
    final n = name.toLowerCase();
    if (n.contains('contrat')) return Icons.description_rounded;
    if (n.contains('reglement') || n.contains('legal'))
      return Icons.gavel_rounded;
    if (n.contains('attestation')) return Icons.assignment_ind_rounded;
    if (n.endsWith('.pdf')) return Icons.picture_as_pdf_rounded;
    return Icons.description_rounded;
  }

  String _fmtDate(DateTime d) {
    final dd = d.day.toString().padLeft(2, '0');
    final mm = d.month.toString().padLeft(2, '0');
    return '$dd/$mm/${d.year}';
  }

  Widget _kv(String k, String v) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(k, style: const TextStyle(color: _muted, fontSize: 12)),
          const SizedBox(height: 2),
          Text(
            v,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
