import 'package:flutter/material.dart';
import '../../../core/api_client.dart';
import '../../../core/documents_api.dart';
import '../../../core/file_actions.dart';
import '../../../core/role_guard.dart';
import '../../../models/integration.dart';
import '../../../models/onboarding_config.dart';
import '../../../models/utilisateur.dart';

class AdminIntegrationDetailScreen extends StatefulWidget {
  final String integrationId;

  const AdminIntegrationDetailScreen({
    super.key,
    required this.integrationId,
  });

  @override
  State<AdminIntegrationDetailScreen> createState() => _AdminIntegrationDetailScreenState();
}

class _AdminIntegrationDetailScreenState extends State<AdminIntegrationDetailScreen> {
  static const Color _bg = Color(0xFF101D22);
  static const Color _card = Color(0xFF13232A);
  static const Color _primary = Color(0xFF13B6EC);
  static const Color _muted = Color(0xFF94A3B8);

  final ApiClient _api = ApiClient.instance;

  bool _loading = true;
  bool _savingWelcome = false;
  int _tabIndex = 0;
  Integration? _integration;
  OnboardingConfig? _onboardingConfig;
  List<EmployeeInboundDocument> _incomingEmployeeDocs = const [];

  final _welcomeCtrl = TextEditingController(
    text: 'Bienvenue dans l\'�quipe ! Nous sommes ravis de t\'accueillir.',
  );

  List<IntegrationTraining> get _trainings => _integration?.trainings ?? const [];
  List<IntegrationObjective> get _objectives => _integration?.objectives ?? const [];
  List<OnboardingConfigDocument> get _requestedDocs =>
      _onboardingConfig?.requiredDocuments ?? const <OnboardingConfigDocument>[];
  List<OnboardingDepartmentTraining> get _trainingCatalog =>
      _onboardingConfig?.departmentTrainings ??
      const <OnboardingDepartmentTraining>[];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _welcomeCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (!OnboardingPermissions.isAdmin) {
      if (!mounted) return;
      setState(() {
        _integration = null;
        _loading = false;
      });
      return;
    }

    setState(() => _loading = true);
    final it = await _api.getIntegrationById(widget.integrationId);
    final cfg = await _api.getOnboardingConfig();

    List<EmployeeInboundDocument> docs = const [];
    if (it != null) {
      final employeeId = _resolveEmployeeId(it);
      if (employeeId != null) {
        docs = await _api.getIncomingEmployeeDocuments(employeeId: employeeId);
      }
    }

    if (!mounted) return;
    setState(() {
      _integration = it;
      _onboardingConfig = cfg;
      _welcomeCtrl.text = cfg.welcomeMessage.trim().isEmpty
          ? _welcomeCtrl.text
          : cfg.welcomeMessage;
      _incomingEmployeeDocs = docs;
      _loading = false;
    });
  }

  Future<void> _saveWelcomeMessage() async {
    if (_savingWelcome) return;
    final value = _welcomeCtrl.text.trim();
    setState(() => _savingWelcome = true);
    try {
      final cfg = await _api.updateOnboardingWelcomeMessage(value);
      if (!mounted) return;
      if (cfg != null) {
        setState(() => _onboardingConfig = cfg);
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Message de bienvenue mis a jour.')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Mise a jour impossible.')),
      );
    } finally {
      if (mounted) setState(() => _savingWelcome = false);
    }
  }

  String? _resolveEmployeeId(Integration integration) {
    final direct = (integration.employeeId ?? '').trim();
    if (direct.isNotEmpty) return direct;
    final name = integration.employeeName;
    final n = name.trim().toLowerCase();
    for (final u in ApiClient.getAllUsers()) {
      if (u.role != UserRole.EMPLOYE) continue;
      final full = '${u.prenom} ${u.nom}'.trim().toLowerCase();
      if (full == n) return u.id;
    }
    return null;
  }

  Future<void> _toggleTask(IntegrationTask task, bool value) async {
    final it = _integration;
    if (it == null) return;
    final updated = await _api.updateIntegrationTaskStatus(
      integrationId: it.id,
      taskId: task.id,
      isDone: value,
    );
    if (!mounted) return;
    if (updated == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Action non autorisee.')),
      );
      return;
    }
    setState(() => _integration = updated);
  }

  Future<void> _addChecklistStep() async {
    final it = _integration;
    if (it == null) return;

    final titleCtrl = TextEditingController();
    String tag = 'RH';
    DateTime? dueDate;

    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: _card,
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + MediaQuery.of(ctx).viewInsets.bottom),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleCtrl,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(labelText: 'Titre de l etape'),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: tag,
                dropdownColor: _card,
                items: const [
                  DropdownMenuItem(value: 'RH', child: Text('RH')),
                  DropdownMenuItem(value: 'IT', child: Text('IT')),
                  DropdownMenuItem(value: 'MANAGER', child: Text('MANAGER')),
                  DropdownMenuItem(value: 'EMPLOYEE', child: Text('EMPLOYEE')),
                ],
                onChanged: (v) => tag = v ?? tag,
              ),
              const SizedBox(height: 10),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Date limite', style: TextStyle(color: Colors.white70)),
                subtitle: Text(
                  dueDate == null ? 'Aucune' : _fmtDate(dueDate!),
                  style: const TextStyle(color: Colors.white),
                ),
                trailing: const Icon(Icons.calendar_today_rounded, color: _muted),
                onTap: () async {
                  final picked = await showDatePicker(
                    context: ctx,
                    initialDate: DateTime.now(),
                    firstDate: DateTime(2020),
                    lastDate: DateTime(2100),
                  );
                  if (picked != null) {
                    dueDate = picked;
                    (ctx as Element).markNeedsBuild();
                  }
                },
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  child: const Text('Ajouter'),
                ),
              ),
            ],
          ),
        );
      },
    );

    if (ok != true) return;
    final title = titleCtrl.text.trim();
    if (title.isEmpty) return;

    final updated = await _api.addIntegrationTask(
      integrationId: it.id,
      title: title,
      tag: tag,
      dueDate: dueDate,
    );
    if (!mounted) return;
    if (updated == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ajout etape refuse.')),
      );
      return;
    }
    setState(() => _integration = updated);
  }

  Future<void> _removeChecklistStep(IntegrationTask task) async {
    final it = _integration;
    if (it == null) return;
    final yes = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Supprimer cette etape ?'),
        content: Text(task.title),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Annuler')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Supprimer')),
        ],
      ),
    );
    if (yes != true) return;

    final updated = await _api.removeIntegrationTask(
      integrationId: it.id,
      taskId: task.id,
    );
    if (!mounted) return;
    if (updated == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Suppression etape refusee.')),
      );
      return;
    }
    setState(() => _integration = updated);
  }

  Future<void> _downloadInboundDoc(EmployeeInboundDocument doc) async {
    try {
      final bytes = await DocumentsApi.instance.downloadBytes(doc.id);
      await FileActions.download(
        ProfileDocument(
          id: doc.id,
          name: doc.fileName,
          updatedAt: doc.submittedAt,
          bytes: bytes,
          ownerId: doc.employeeId,
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Impossible de telecharger ce fichier.')),
      );
    }
  }
  Future<void> _addRequestedDocType() async {
    final ctrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Ajouter un type de document'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(hintText: 'Ex: Attestation mutuelle'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Annuler')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Ajouter')),
        ],
      ),
    );
    if (ok != true) return;
    final value = ctrl.text.trim();
    if (value.isEmpty) return;
    final exists =
        _requestedDocs.any((e) => e.label.toLowerCase() == value.toLowerCase());
    if (exists) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ce type existe deja.')),
      );
      return;
    }
    final cfg = await _api.addOnboardingRequiredDocument(label: value);
    if (!mounted) return;
    if (cfg != null) setState(() => _onboardingConfig = cfg);
  }

  Future<void> _editRequestedDocType(int index) async {
    final item = _requestedDocs[index];
    final ctrl = TextEditingController(text: item.label);
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Modifier le type'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(hintText: 'Type de document'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Annuler')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Enregistrer')),
        ],
      ),
    );
    if (ok != true) return;
    final value = ctrl.text.trim();
    if (value.isEmpty) return;
    final cfg = await _api.updateOnboardingRequiredDocument(
      item.copyWith(label: value),
    );
    if (!mounted) return;
    if (cfg != null) setState(() => _onboardingConfig = cfg);
  }

  Future<void> _removeRequestedDocType(int index) async {
    final item = _requestedDocs[index];
    final yes = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Supprimer ce type ?'),
        content: Text(item.label),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Annuler')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Supprimer')),
        ],
      ),
    );
    if (yes != true) return;
    final cfg = await _api.removeOnboardingRequiredDocument(item.id);
    if (!mounted) return;
    if (cfg != null) setState(() => _onboardingConfig = cfg);
  }

  Future<void> _assignTraining() async {
    final it = _integration;
    if (it == null) return;
    final catalog = _trainingCatalog;
    if (catalog.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ajoutez d abord une formation dans le catalogue.')),
      );
      return;
    }
    OnboardingDepartmentTraining? selected = catalog.first;

    final ok = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: _card,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) {
          return Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Attribuer une formation', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: selected?.id,
                  dropdownColor: _card,
                  decoration: const InputDecoration(labelText: 'Formations disponibles'),
                  items: catalog
                      .map((t) => DropdownMenuItem(value: t.id, child: Text('${t.department} (${t.modules} modules)')))
                      .toList(),
                  onChanged: (v) {
                    final next = catalog.where((t) => t.id == v).cast<OnboardingDepartmentTraining?>().firstWhere(
                          (e) => e != null,
                          orElse: () => null,
                        );
                    setLocal(() => selected = next);
                  },
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () => Navigator.pop(ctx, true),
                    child: const Text('Confirmer'),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
    if (ok == true && selected != null) {
      final modules = selected!.modules <= 0 ? 1 : selected!.modules;
      final steps = [for (int i = 1; i <= modules; i++) 'Module $i'];
      final updated = await _api.addIntegrationTraining(
        integrationId: it.id,
        title: selected!.department,
        steps: steps,
      );
      if (!mounted) return;
      if (updated != null) {
        setState(() => _integration = updated);
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Formation attribuee: ${selected!.department}')),
      );
    }
  }

  Future<void> _addTrainingTemplate() async {
    final titleCtrl = TextEditingController();
    final modulesCtrl = TextEditingController(text: '4');
    bool highlighted = false;
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('Nouvelle formation'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(hintText: 'Titre de formation'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: modulesCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(hintText: 'Nombre de modules'),
              ),
              const SizedBox(height: 8),
              CheckboxListTile(
                value: highlighted,
                onChanged: (v) => setLocal(() => highlighted = v ?? false),
                title: const Text('Mettre en avant'),
                contentPadding: EdgeInsets.zero,
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),
            TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Ajouter')),
          ],
        ),
      ),
    );
    if (ok != true) return;
    final title = titleCtrl.text.trim();
    final modules = int.tryParse(modulesCtrl.text.trim()) ?? 0;
    if (title.isEmpty || modules <= 0) return;
    final cfg = await _api.addOnboardingDepartmentTraining(
      department: title,
      modules: modules,
      highlighted: highlighted,
    );
    if (!mounted) return;
    if (cfg != null) setState(() => _onboardingConfig = cfg);
  }

  Future<void> _editTrainingTemplate(OnboardingDepartmentTraining item) async {
    final titleCtrl = TextEditingController(text: item.department);
    final modulesCtrl = TextEditingController(text: item.modules.toString());
    bool highlighted = item.highlighted;
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('Modifier formation'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(hintText: 'Titre de formation'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: modulesCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(hintText: 'Nombre de modules'),
              ),
              const SizedBox(height: 8),
              CheckboxListTile(
                value: highlighted,
                onChanged: (v) => setLocal(() => highlighted = v ?? false),
                title: const Text('Mettre en avant'),
                contentPadding: EdgeInsets.zero,
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),
            TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Enregistrer')),
          ],
        ),
      ),
    );
    if (ok != true) return;
    final title = titleCtrl.text.trim();
    final modules = int.tryParse(modulesCtrl.text.trim()) ?? 0;
    if (title.isEmpty || modules <= 0) return;
    final cfg = await _api.updateOnboardingDepartmentTraining(
      item.copyWith(
        department: title,
        modules: modules,
        highlighted: highlighted,
      ),
    );
    if (!mounted) return;
    if (cfg != null) setState(() => _onboardingConfig = cfg);
  }

  Future<void> _removeTrainingTemplate(OnboardingDepartmentTraining item) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Supprimer cette formation ?'),
        content: Text(item.department),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Annuler')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Supprimer')),
        ],
      ),
    );
    if (yes != true) return;
    final cfg = await _api.removeOnboardingDepartmentTraining(item.id);
    if (!mounted) return;
    if (cfg != null) setState(() => _onboardingConfig = cfg);
  }

  Future<void> _addTrainingStep(IntegrationTraining training) async {
    final it = _integration;
    if (it == null) return;
    final ctrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Ajouter une etape'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(hintText: 'Ex: Module pratique'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Annuler')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Ajouter')),
        ],
      ),
    );
    if (ok != true) return;
    final value = ctrl.text.trim();
    if (value.isEmpty) return;
    final updated = await _api.addIntegrationTrainingStep(
      integrationId: it.id,
      trainingId: training.id,
      step: value,
    );
    if (!mounted) return;
    if (updated != null) setState(() => _integration = updated);
  }

  Future<void> _editTrainingStep(IntegrationTraining training, int index) async {
    final it = _integration;
    if (it == null) return;
    final ctrl = TextEditingController(text: training.steps[index]);
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Modifier letape'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(hintText: 'Etape'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Annuler')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Enregistrer')),
        ],
      ),
    );
    if (ok != true) return;
    final value = ctrl.text.trim();
    if (value.isEmpty) return;
    final updated = await _api.updateIntegrationTrainingStep(
      integrationId: it.id,
      trainingId: training.id,
      stepIndex: index,
      step: value,
    );
    if (!mounted) return;
    if (updated != null) setState(() => _integration = updated);
  }

  Future<void> _removeTrainingStep(IntegrationTraining training, int index) async {
    final it = _integration;
    if (it == null) return;
    if (training.steps.length <= 1) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Une formation doit garder au moins 1 etape.')),
      );
      return;
    }
    final yes = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Supprimer cette etape ?'),
        content: Text(training.steps[index]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Annuler')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Supprimer')),
        ],
      ),
    );
    if (yes != true) return;
    final updated = await _api.removeIntegrationTrainingStep(
      integrationId: it.id,
      trainingId: training.id,
      stepIndex: index,
    );
    if (!mounted) return;
    if (updated != null) {
      setState(() => _integration = updated);
    }
  }

  Future<void> _removeTrainingStepByPicker(IntegrationTraining training) async {
    if (training.steps.length <= 1) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Une formation doit garder au moins 1 etape.')),
      );
      return;
    }

    int selectedIndex = 0;
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('Supprimer une etape'),
          content: DropdownButtonFormField<int>(
            initialValue: selectedIndex,
            items: [
              for (int i = 0; i < training.steps.length; i++)
                DropdownMenuItem(value: i, child: Text(training.steps[i])),
            ],
            onChanged: (v) => setLocal(() => selectedIndex = v ?? selectedIndex),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),
            TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Supprimer')),
          ],
        ),
      ),
    );
    if (ok != true) return;
    await _removeTrainingStep(training, selectedIndex);
  }

  Future<void> _editTrainingStepsModal(IntegrationTraining training) async {
    final stepCtrl = TextEditingController();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: _card,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) {
          return Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + MediaQuery.of(ctx).viewInsets.bottom),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Modifier �tapes - ${training.title}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                const SizedBox(height: 10),
                SizedBox(
                  height: 180,
                  child: ListView.builder(
                    itemCount: training.steps.length,
                    itemBuilder: (_, i) => ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(training.steps[i], style: const TextStyle(color: Colors.white)),
                      trailing: Wrap(
                        spacing: 4,
                        children: [
                          IconButton(
                            tooltip: 'Modifier',
                            onPressed: () async {
                              Navigator.pop(ctx);
                              await _editTrainingStep(training, i);
                              if (mounted) _editTrainingStepsModal(training);
                            },
                            icon: const Icon(Icons.edit_outlined, color: Colors.white70, size: 18),
                          ),
                          IconButton(
                            tooltip: 'Supprimer',
                            onPressed: () async {
                              Navigator.pop(ctx);
                              await _removeTrainingStep(training, i);
                              if (mounted) _editTrainingStepsModal(training);
                            },
                            icon: const Icon(Icons.delete_outline_rounded, color: Colors.white54, size: 18),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: stepCtrl,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(hintText: 'Nouvelle �tape'),
                ),              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _removeTraining(IntegrationTraining training) async {
    final it = _integration;
    if (it == null) return;
    final yes = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Supprimer la formation ?'),
        content: Text(training.title),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Annuler')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Supprimer')),
        ],
      ),
    );
    if (yes != true) return;
    final updated = await _api.removeIntegrationTraining(
      integrationId: it.id,
      trainingId: training.id,
    );
    if (!mounted) return;
    if (updated != null) setState(() => _integration = updated);
  }

  Future<void> _deleteIntegration() async {
    final it = _integration;
    if (it == null) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Supprimer cette integration ?'),
        content: const Text('Cette action est definitive.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Annuler')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Supprimer')),
        ],
      ),
    );
    if (ok != true) return;
    final deleted = await _api.deleteIntegration(it.id);
    if (!mounted) return;
    if (!deleted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Suppression refusee.')),
      );
      return;
    }
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    if (!OnboardingPermissions.isAdmin) {
      return const Scaffold(body: Center(child: Text('Acces refuse')));
    }

    final it = _integration;
    if (_loading) {
      return const Scaffold(
        backgroundColor: _bg,
        body: Center(child: CircularProgressIndicator(color: _primary)),
      );
    }
    if (it == null) {
      return const Scaffold(
        backgroundColor: _bg,
        body: Center(child: Text('Onboarding introuvable', style: TextStyle(color: Colors.white70))),
      );
    }

    final tabs = const ['Accueil', 'Checklist', 'Documents', 'Formations', 'Objectifs 30-60-90'];

    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _load,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 20),
            children: [
              Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).maybePop(true),
                    icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(it.employeeName, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
                        Text('${it.jobTitle} � Arrivee le ${_fmtDate(it.startDate)}', style: const TextStyle(color: _muted, fontSize: 12)),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Supprimer',
                    onPressed: _deleteIntegration,
                    icon: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 40,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: tabs.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (_, i) {
                    final active = i == _tabIndex;
                    return ChoiceChip(
                      selected: active,
                      showCheckmark: false,
                      selectedColor: _primary,
                      backgroundColor: _card,
                      label: Text(tabs[i], style: TextStyle(color: active ? Colors.white : Colors.white70, fontSize: 12)),
                      onSelected: (_) => setState(() => _tabIndex = i),
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),
              if (_tabIndex == 0) _homeTab(it),
              if (_tabIndex == 1) _checklistTab(it),
              if (_tabIndex == 2) _documentsTab(it),
              if (_tabIndex == 3) _trainingsTab(),
              if (_tabIndex == 4) _goalsTab(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _homeTab(Integration it) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle('Configuration Accueil'),
        const SizedBox(height: 8),
        _box(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Message de bienvenue', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              TextField(
                controller: _welcomeCtrl,
                minLines: 4,
                maxLines: 6,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(hintText: 'Message de bienvenue'),
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton(
                  onPressed: _savingWelcome ? null : _saveWelcomeMessage,
                  child: _savingWelcome
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Mettre a jour'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _checklistTab(Integration it) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            _sectionTitle('Checklist d\'integration'),
            const Spacer(),
            TextButton.icon(
              onPressed: _addChecklistStep,
              icon: const Icon(Icons.add_circle_outline, color: _primary),
              label: const Text('Ajouter etape', style: TextStyle(color: _primary)),
            ),
          ],
        ),
        const SizedBox(height: 8),
        _box(
          child: Column(
            children: [
              Row(
                children: [
                  const Expanded(child: Text('Progression', style: TextStyle(color: _muted))),
                  Text('${it.progressPercent}%', style: const TextStyle(color: _primary, fontWeight: FontWeight.w800)),
                ],
              ),
              const SizedBox(height: 8),
              LinearProgressIndicator(
                minHeight: 8,
                value: it.progress,
                backgroundColor: const Color(0xFF1E293B),
                valueColor: const AlwaysStoppedAnimation<Color>(_primary),
              ),
              const SizedBox(height: 12),
              ...it.tasks.map(
                (t) => CheckboxListTile(
                  value: t.isDone,
                  onChanged: (v) => _toggleTask(t, v ?? false),
                  title: Text(t.title, style: const TextStyle(color: Colors.white)),
                  subtitle: Text(
                    t.isDone
                        ? 'Termine'
                        : (t.dueDate != null ? 'A faire � Echeance ${_fmtDate(t.dueDate!)}' : 'A faire'),
                    style: const TextStyle(color: _muted, fontSize: 12),
                  ),
                  secondary: IconButton(
                    tooltip: 'Supprimer',
                    onPressed: () => _removeChecklistStep(t),
                    icon: const Icon(Icons.delete_outline_rounded, color: Colors.white54),
                  ),
                  controlAffinity: ListTileControlAffinity.leading,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _documentsTab(Integration it) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle('Depot de documents'),
        const SizedBox(height: 8),
        _box(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Text('Documents demandes', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                  const Spacer(),
                  TextButton.icon(
                    onPressed: _addRequestedDocType,
                    icon: const Icon(Icons.add_rounded, color: Colors.white70, size: 18),
                    label: const Text('Ajouter', style: TextStyle(color: Colors.white70)),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (_requestedDocs.isEmpty)
                const Text('Aucun type defini.', style: TextStyle(color: _muted))
              else
                ..._requestedDocs.asMap().entries.map(
                      (entry) => Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                        decoration: BoxDecoration(
                          color: const Color(0xFF111821),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.white12),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(entry.value.label, style: const TextStyle(color: Colors.white)),
                            ),
                            IconButton(
                              tooltip: 'Modifier',
                              onPressed: () => _editRequestedDocType(entry.key),
                              icon: const Icon(Icons.edit_outlined, size: 18, color: Colors.white70),
                            ),
                            IconButton(
                              tooltip: 'Supprimer',
                              onPressed: () => _removeRequestedDocType(entry.key),
                              icon: const Icon(Icons.delete_outline_rounded, size: 18, color: Colors.white54),
                            ),
                          ],
                        ),
                      ),
                    ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        _box(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Documents deposes par lemploye', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              if (_incomingEmployeeDocs.isEmpty)
                const Text('Aucun document recu.', style: TextStyle(color: _muted))
              else
                ..._incomingEmployeeDocs.map((doc) {                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0F172A),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.white12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(doc.fileName, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                            ),
                            IconButton(
                              tooltip: 'Telecharger',
                              onPressed: () => _downloadInboundDoc(doc),
                              icon: const Icon(Icons.download_rounded, color: _primary),
                            ),
                          ],
                        ),                      ],
                    ),
                  );
                }),
            ],
          ),
        ),
      ],
    );
  }

  Widget _trainingsTab() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            _sectionTitle('Attribution des formations'),
            const Spacer(),
            TextButton.icon(
              onPressed: _addTrainingTemplate,
              icon: const Icon(Icons.library_add_rounded, color: Colors.white70, size: 18),
              label: const Text('Catalogue', style: TextStyle(color: Colors.white70)),
            ),
            const SizedBox(width: 8),
            TextButton.icon(
              onPressed: _assignTraining,
              icon: const Icon(Icons.add_circle_outline, color: _primary),
              label: const Text('Attribuer', style: TextStyle(color: _primary)),
            ),
          ],
        ),
        const SizedBox(height: 8),
        _box(
          margin: const EdgeInsets.only(bottom: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Catalogue des formations',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              if (_trainingCatalog.isEmpty)
                const Text('Aucune formation dans le catalogue.', style: TextStyle(color: _muted))
              else
                ..._trainingCatalog.map(
                  (item) => Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF111821),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.white12),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${item.department} (${item.modules} modules)',
                            style: const TextStyle(color: Colors.white),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Modifier',
                          onPressed: () => _editTrainingTemplate(item),
                          icon: const Icon(Icons.edit_outlined, size: 18, color: Colors.white70),
                        ),
                        IconButton(
                          tooltip: 'Supprimer',
                          onPressed: () => _removeTrainingTemplate(item),
                          icon: const Icon(Icons.delete_outline_rounded, size: 18, color: Colors.white54),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
        ..._trainings.map((t) {
          final progress = t.progress;
          final status = t.status.label;
          final statusColor = switch (status) {
            'Non commenc�e' => const Color(0xFF94A3B8),
            'En cours' => const Color(0xFF13B6EC),
            _ => const Color(0xFF22C55E),
          };
          return _box(
            margin: const EdgeInsets.only(bottom: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(t.title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: statusColor.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        status,
                        style: TextStyle(color: statusColor, fontSize: 11, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text('${(progress * 100).round()}% complete', style: const TextStyle(color: _muted, fontSize: 12)),
                const SizedBox(height: 8),
                LinearProgressIndicator(
                  minHeight: 6,
                  value: progress,
                  backgroundColor: const Color(0xFF1E293B),
                  valueColor: const AlwaysStoppedAnimation<Color>(_primary),
                ),
                const SizedBox(height: 8),
                const Text('Etapes principales', style: TextStyle(color: _muted, fontSize: 12, fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                ...t.steps.asMap().entries.map(
                  (entry) => Padding(
                    padding: const EdgeInsets.only(bottom: 3),
                    child: Row(
                      children: [
                        const Text('� ', style: TextStyle(color: _muted)),
                        Expanded(
                          child: Text(
                            entry.value,
                            style: const TextStyle(color: Colors.white70, fontSize: 12),
                          ),
                        ),
                        IconButton(
                          onPressed: () => _editTrainingStep(t, entry.key),
                          icon: const Icon(Icons.edit_outlined, size: 16, color: Colors.white54),
                        ),
                        IconButton(
                          onPressed: () => _removeTrainingStep(t, entry.key),
                          icon: const Icon(Icons.delete_outline_rounded, size: 16, color: Colors.white54),
                        ),
                      ],
                    ),
                  ),
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Row(
                    children: [
                      TextButton.icon(
                        onPressed: () => _addTrainingStep(t),
                        icon: const Icon(Icons.add_rounded, color: _primary, size: 16),
                        label: const Text('Ajouter etape', style: TextStyle(color: _primary)),
                      ),
                      const SizedBox(width: 8),
                      TextButton.icon(
                        onPressed: () => _removeTrainingStepByPicker(t),
                        icon: const Icon(Icons.remove_circle_outline, color: Colors.white70, size: 16),
                        label: const Text('Supprimer etape', style: TextStyle(color: Colors.white70)),
                      ),
                    ],
                  ),
                ),              ],
            ),
          );
        }),
      ],
    );
  }

  Widget _goalsTab() {
    final byDays = <int, IntegrationObjective>{
      for (final o in _objectives) o.days: o,
    };
    final goals = <IntegrationObjective>[
      byDays[30] ??
          const IntegrationObjective(
            id: 'obj_30',
            days: 30,
            title: 'Objectif 30 jours',
            progress: 0,
          ),
      byDays[60] ??
          const IntegrationObjective(
            id: 'obj_60',
            days: 60,
            title: 'Objectif 60 jours',
            progress: 0,
          ),
      byDays[90] ??
          const IntegrationObjective(
            id: 'obj_90',
            days: 90,
            title: 'Objectif 90 jours',
            progress: 0,
          ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle('Suivi des objectifs 30-60-90 jours'),
        const SizedBox(height: 8),
        ...goals.map((o) {
          final ctrl = TextEditingController(text: o.title);
          return _box(
            margin: const EdgeInsets.only(bottom: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Objectif ${o.days} jours', style: const TextStyle(color: _primary, fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                TextField(
                  controller: ctrl,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(hintText: 'Definir lobjectif'),
                  onSubmitted: (value) async {
                    final it = _integration;
                    if (it == null) return;
                    final updated = await _api.updateIntegrationObjective(
                      integrationId: it.id,
                      days: o.days,
                      title: value,
                    );
                    if (!mounted) return;
                    if (updated != null) setState(() => _integration = updated);
                  },
                ),                const SizedBox(height: 8),
                Slider(
                  value: o.progress,
                  min: 0,
                  max: 1,
                  onChanged: (v) async {
                    final it = _integration;
                    if (it == null) return;
                    final updated = await _api.updateIntegrationObjective(
                      integrationId: it.id,
                      days: o.days,
                      progress: v,
                    );
                    if (!mounted) return;
                    if (updated != null) setState(() => _integration = updated);
                  },
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  Widget _sectionTitle(String text) {
    return Text(
      text,
      style: const TextStyle(color: _primary, fontSize: 12, fontWeight: FontWeight.w800, letterSpacing: 0.6),
    );
  }

  Widget _box({required Widget child, EdgeInsetsGeometry? margin}) {
    return Container(
      margin: margin,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white12),
      ),
      child: child,
    );
  }

  String _fmtDate(DateTime d) {
    final dd = d.day.toString().padLeft(2, '0');
    final mm = d.month.toString().padLeft(2, '0');
    return '$dd/$mm/${d.year}';
  }
}

