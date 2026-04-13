import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../../core/api_client.dart';
import '../../../core/documents_api.dart';
import '../../../models/integration.dart';
import '../../../models/onboarding_config.dart';
import '../../../models/utilisateur.dart';

class EmployeeOnboardingScreen extends StatefulWidget {
  const EmployeeOnboardingScreen({super.key});

  @override
  State<EmployeeOnboardingScreen> createState() => _EmployeeOnboardingScreenState();
}

class _EmployeeOnboardingScreenState extends State<EmployeeOnboardingScreen> {
  static const Color _bg = Color(0xFF101922);
  static const Color _card = Color(0xFF122535);
  static const Color _primary = Color(0xFF137FEC);
  static const Color _muted = Color(0xFF94A3B8);

  final ApiClient _api = ApiClient.instance;

  bool _loading = true;
  int _tabIndex = 0; // 0 accueil, 1 checklist, 2 documents, 3 formations
  int _checklistFilter = 0; // 0 all, 1 todo/inprogress, 2 done

  Integration? _integration;
  OnboardingConfig? _config;
  List<EmployeeInboundDocument> _inboundDocs = const [];
  final Set<String> _trainingBusy = <String>{};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final integrations = await _api.getEmployeeIntegrations();
    final cfg = await _api.getOnboardingConfigScoped();
    final docs = await _api.getIncomingEmployeeDocuments();

    if (!mounted) return;
    setState(() {
      _integration = integrations.isNotEmpty ? integrations.first : null;
      _config = cfg;
      _inboundDocs = docs;
      _loading = false;
    });
  }

  Future<void> _toggleTask(IntegrationTask t, bool next) async {
    final it = _integration;
    if (it == null) return;
    final updated = await _api.updateIntegrationTaskStatus(
      integrationId: it.id,
      taskId: t.id,
      isDone: next,
    );
    if (!mounted) return;
    if (updated == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Action non autorisee sur cette tache.')),
      );
      return;
    }
    setState(() => _integration = updated);
  }

  Future<void> _setTrainingModuleDone({
    required IntegrationTraining training,
    required int moduleIndex,
    required bool isChecked,
  }) async {
    final it = _integration;
    if (it == null) return;
    if (_trainingBusy.contains(training.id)) return;
    final total = training.steps.length;
    if (total == 0) return;
    final current = training.doneSteps.clamp(0, total);
    final target = isChecked
        ? (moduleIndex + 1 > current ? moduleIndex + 1 : current)
        : (moduleIndex < current ? moduleIndex : current);
    if (target == current) return;

    setState(() => _trainingBusy.add(training.id));
    try {
      final updated = await _api.setIntegrationTrainingDoneSteps(
        integrationId: it.id,
        trainingId: training.id,
        doneSteps: target,
      );
      if (!mounted) return;
      if (updated != null) {
        setState(() => _integration = updated);
      }
    } finally {
      if (mounted) {
        setState(() => _trainingBusy.remove(training.id));
      }
    }
  }

  Future<void> _uploadRequiredDoc(OnboardingConfigDocument req) async {
    final res = await FilePicker.platform.pickFiles(
      allowMultiple: false,
      withData: true,
      type: FileType.any,
    );
    if (res == null || res.files.isEmpty) return;
    final f = res.files.first;
    final bytes = f.bytes;
    if (bytes == null || bytes.isEmpty) return;

    final ext = f.extension?.trim();
    final safeExt = (ext == null || ext.isEmpty) ? 'pdf' : ext;
    final fileName = '${req.label}_${DateTime.now().millisecondsSinceEpoch}.$safeExt';
    try {
      await DocumentsApi.instance.upload(
        bytes: Uint8List.fromList(bytes),
        filename: fileName,
        kind: 'onboarding_document',
      );
    } on DocumentsApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
      return;
    }

    await _load();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text("Document '${req.label}' envoyé avec succès.")),
    );
  }

  @override
  Widget build(BuildContext context) {
    final me = ApiClient.getMyProfile();
    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator(color: _primary))
            : (_integration == null
                ? const Center(
                    child: Text(
                      'Aucun onboarding actif.',
                      style: TextStyle(color: Colors.white70),
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: _load,
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 120),
                      children: [
                        _header(me),
                        const SizedBox(height: 16),
                        _tabs(),
                        const SizedBox(height: 14),
                        if (_tabIndex == 0) _homeTab(_integration!, me),
                        if (_tabIndex == 1) _checklistTab(_integration!, me),
                        if (_tabIndex == 2) _documentsTab(),
                        if (_tabIndex == 3) _trainingsTab(_integration!),
                      ],
                    ),
                  )),
      ),
    );
  }

  Widget _header(Utilisateur? me) {
    final firstName = (me?.prenom.trim().isNotEmpty ?? false) ? me!.prenom.trim() : 'Employé';
    return Row(
      children: [
        CircleAvatar(
          radius: 24,
          backgroundColor: _primary.withValues(alpha: 0.18),
          child: const Icon(Icons.person_rounded, color: _primary),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Bienvenue, $firstName !', style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
              const Text('Ravi de vous voir.', style: TextStyle(color: _muted, fontSize: 12)),
            ],
          ),
        ),
        IconButton(
          onPressed: _load,
          icon: const Icon(Icons.notifications_rounded, color: Colors.white70),
        ),
      ],
    );
  }

  Widget _tabs() {
    final tabs = const ['Accueil', 'Checklist', 'Documents', 'Formations'];
    return Row(
      children: List.generate(tabs.length, (i) {
        final selected = _tabIndex == i;
        return Expanded(
          child: InkWell(
            onTap: () => setState(() => _tabIndex = i),
            borderRadius: BorderRadius.circular(999),
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 3),
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(
                color: selected ? _primary : Colors.white10,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                tabs[i],
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: selected ? Colors.white : Colors.white70,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        );
      }),
    );
  }

  Widget _homeTab(Integration it, Utilisateur? me) {
    final nextTodo = it.tasks.where((t) => !t.isDone).cast<IntegrationTask?>().firstWhere((e) => e != null, orElse: () => null);
    final start = _fmtDate(it.startDate);
    final welcome = _config?.welcomeMessage.trim().isNotEmpty == true
        ? _config!.welcomeMessage.trim()
        : 'Bienvenue dans votre parcours d’intégration.';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _box(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(child: Text('Votre Poste', style: TextStyle(color: _primary, fontWeight: FontWeight.w700, fontSize: 12))),
                  _chip('ACTIF', const Color(0x1A137FEC), _primary),
                ],
              ),
              const SizedBox(height: 6),
              Text(it.jobTitle, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 20)),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(Icons.groups_rounded, color: _muted, size: 16),
                  const SizedBox(width: 6),
                  Text(it.department, style: const TextStyle(color: _muted)),
                  const SizedBox(width: 14),
                  const Icon(Icons.calendar_today_rounded, color: _muted, size: 16),
                  const SizedBox(width: 6),
                  Text('Début: $start', style: const TextStyle(color: _muted)),
                ],
              ),
              const SizedBox(height: 12),
              Text(welcome, style: const TextStyle(color: Colors.white70)),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _box(
          child: Row(
            children: [
              SizedBox(
                width: 92,
                height: 92,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    CircularProgressIndicator(
                      value: it.progress,
                      strokeWidth: 7,
                      backgroundColor: Colors.white12,
                      valueColor: const AlwaysStoppedAnimation<Color>(_primary),
                    ),
                    Text('${it.progressPercent}%', style: const TextStyle(color: _primary, fontWeight: FontWeight.w800, fontSize: 20)),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Progression globale', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Text(
                      nextTodo != null
                          ? 'Prochaine étape: ${nextTodo.title}'
                          : 'Toutes les étapes sont terminées.',
                      style: const TextStyle(color: _muted, fontSize: 12),
                    ),
                    const SizedBox(height: 8),
                    TextButton.icon(
                      onPressed: () => setState(() => _tabIndex = 1),
                      icon: const Icon(Icons.arrow_forward_rounded, color: _primary, size: 16),
                      label: const Text('Action requise', style: TextStyle(color: _primary, fontWeight: FontWeight.w700)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _checklistTab(Integration it, Utilisateur? me) {
    final all = it.tasks;
    final filtered = all.where((t) {
      if (_checklistFilter == 1) return !t.isDone;
      if (_checklistFilter == 2) return t.isDone;
      return true;
    }).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _box(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text('Bienvenue, ${me?.prenom ?? 'Employé'}', style: const TextStyle(color: _muted, fontSize: 12)),
                  const Spacer(),
                  Text('${it.progressPercent}%', style: const TextStyle(color: _primary, fontWeight: FontWeight.w800, fontSize: 20)),
                ],
              ),
              const SizedBox(height: 4),
              const Text('Progression globale', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 18)),
              const SizedBox(height: 8),
              LinearProgressIndicator(
                value: it.progress,
                minHeight: 10,
                borderRadius: BorderRadius.circular(999),
                backgroundColor: Colors.white12,
                valueColor: const AlwaysStoppedAnimation<Color>(_primary),
              ),
              const SizedBox(height: 8),
              Text('${it.completedTasksCount} sur ${it.totalTasksCount} tâches complétées', style: const TextStyle(color: _muted, fontSize: 12)),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            _filterChip('Toutes', 0),
            const SizedBox(width: 8),
            _filterChip('En cours', 1),
            const SizedBox(width: 8),
            _filterChip('Terminées', 2),
          ],
        ),
        const SizedBox(height: 10),
        ...filtered.map(
          (t) => _taskCard(t),
        ),
        if (filtered.isEmpty)
          const Padding(
            padding: EdgeInsets.only(top: 18),
            child: Center(child: Text('Aucune tâche dans ce filtre.', style: TextStyle(color: _muted))),
          ),
      ],
    );
  }

  Widget _taskCard(IntegrationTask t) {
    final isDone = t.isDone;
    final dueLabel = t.completedAt != null
        ? 'Complété le ${_fmtDate(t.completedAt!)}'
        : (t.dueDate != null ? 'Échéance: ${_fmtDate(t.dueDate!)}' : 'A faire');
    final accent = isDone ? const Color(0xFF22C55E) : _primary;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: isDone ? const Color(0x3322C55E) : Colors.white12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: () => _toggleTask(t, !isDone),
            child: Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isDone ? accent : Colors.transparent,
                border: Border.all(color: isDone ? accent : _primary, width: 2),
              ),
              child: isDone ? const Icon(Icons.check, color: Colors.white, size: 14) : null,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  t.title,
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    decoration: isDone ? TextDecoration.lineThrough : null,
                  ),
                ),
                const SizedBox(height: 4),
                Text(dueLabel, style: const TextStyle(color: _muted, fontSize: 12)),
              ],
            ),
          ),
          _chip(isDone ? 'Terminé' : 'En cours', accent.withValues(alpha: 0.18), accent),
        ],
      ),
    );
  }

  Widget _documentsTab() {
    final requiredDocs = _config?.requiredDocuments ?? const <OnboardingConfigDocument>[];

    final rows = requiredDocs.map((req) {
      EmployeeInboundDocument? matched;
      for (final d in _inboundDocs) {
        if (_api.doesUploadedDocMatchRequiredLabel(
          uploadedDocName: d.fileName,
          requiredLabel: req.label,
        )) {
          matched = d;
          break;
        }
      }
      return _requiredDocRow(req, matched);
    }).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Pièces requises', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        if (rows.isEmpty)
          const _SectionEmpty(text: 'Aucun document requis défini par l’admin.')
        else
          ...rows,
      ],
    );
  }

  Widget _requiredDocRow(OnboardingConfigDocument req, EmployeeInboundDocument? matched) {
    final s = matched?.status;
    final missing = matched == null;
    final hasUpload = matched != null;
    final approved = s == EmployeeInboundDocumentStatus.approved;
    final rejected = s == EmployeeInboundDocumentStatus.rejected;

    final color = approved
        ? const Color(0xFF22C55E)
        : (rejected ? const Color(0xFFEF4444) : _primary);
    final statusLabel = approved
        ? 'Validé'
        : rejected
            ? 'Rejeté'
            : 'Manquant';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: missing ? _primary.withValues(alpha: 0.5) : Colors.white12),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(_iconForRequired(req.label), color: color),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(req.label, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                if (approved || rejected || missing) ...[
                  const SizedBox(height: 2),
                  Text(statusLabel, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w700)),
                ],
              ],
            ),
          ),
          if (approved)
            OutlinedButton(
              onPressed: () {},
              child: const Text('Voir'),
            )
          else
            FilledButton.icon(
              onPressed: () => _uploadRequiredDoc(req),
              icon: Icon(hasUpload ? Icons.autorenew_rounded : Icons.upload_rounded, size: 16),
              label: Text(hasUpload ? 'Remplacer' : 'Uploader'),
            ),
        ],
      ),
    );
  }

  Widget _trainingsTab(Integration it) {
    final items = it.trainings;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Formations attribuées', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        if (items.isEmpty)
          const _SectionEmpty(text: 'Aucune formation attribuée par l’admin.')
        else
          ...items.map((t) {
            final statusColor = switch (t.status) {
              IntegrationTrainingStatus.notStarted => const Color(0xFF94A3B8),
              IntegrationTrainingStatus.inProgress => _primary,
              IntegrationTrainingStatus.completed => const Color(0xFF22C55E),
            };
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
                      Expanded(
                        child: Text(t.title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                      ),
                      _chip(t.status.label, statusColor.withValues(alpha: 0.16), statusColor),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text('${t.progressPercent}% complété', style: const TextStyle(color: _muted, fontSize: 12)),
                  const SizedBox(height: 6),
                  LinearProgressIndicator(
                    value: t.progress,
                    minHeight: 7,
                    borderRadius: BorderRadius.circular(999),
                    backgroundColor: Colors.white12,
                    valueColor: const AlwaysStoppedAnimation<Color>(_primary),
                  ),                  const SizedBox(height: 8),
                  if (t.steps.isEmpty)
                    const Text(
                      'Aucune �tape d�finie.',
                      style: TextStyle(color: Colors.white70, fontSize: 12),
                    )
                  else
                    ...t.steps.asMap().entries.map((entry) {
                      final idx = entry.key;
                      final done = idx < t.doneSteps;
                      return CheckboxListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        controlAffinity: ListTileControlAffinity.leading,
                        value: done,
                        onChanged: _trainingBusy.contains(t.id)
                            ? null
                            : (v) => _setTrainingModuleDone(
                                  training: t,
                                  moduleIndex: idx,
                                  isChecked: v ?? false,
                                ),
                        title: Text(
                          entry.value,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                          ),
                        ),
                      );
                    }),
                ],
              ),
            );
          }),
      ],
    );
  }

  Widget _filterChip(String label, int v) {
    final selected = _checklistFilter == v;
    return InkWell(
      onTap: () => setState(() => _checklistFilter = v),
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? _primary : Colors.white12,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : Colors.white70,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  Widget _box({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white12),
      ),
      child: child,
    );
  }

  Widget _chip(String label, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
      child: Text(label, style: TextStyle(color: fg, fontWeight: FontWeight.w700, fontSize: 11)),
    );
  }

  IconData _iconForRequired(String label) {
    final n = label.toLowerCase();
    if (n.contains('identit')) return Icons.badge_rounded;
    if (n.contains('dipl')) return Icons.school_rounded;
    if (n.contains('rib') || n.contains('iban')) return Icons.account_balance_rounded;
    if (n.contains('contrat')) return Icons.description_rounded;
    return Icons.folder_rounded;
  }

  String _fmtDate(DateTime d) {
    const months = [
      'Jan',
      'Fév',
      'Mar',
      'Avr',
      'Mai',
      'Juin',
      'Juil',
      'Aoû',
      'Sep',
      'Oct',
      'Nov',
      'Déc'
    ];
    return '${d.day.toString().padLeft(2, '0')} ${months[d.month - 1]} ${d.year}';
  }
}

class _SectionEmpty extends StatelessWidget {
  final String text;
  const _SectionEmpty({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF122535),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white12),
      ),
      child: Text(text, style: const TextStyle(color: Color(0xFF94A3B8))),
    );
  }
}





