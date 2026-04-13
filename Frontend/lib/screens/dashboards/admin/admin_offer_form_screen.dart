import 'package:flutter/material.dart';

import '../../../core/auth_storage.dart';
import '../../../core/http_client.dart';

import '../../../models/department.dart';
import '../../../models/offre.dart';
import '../../../models/utilisateur.dart';

class AdminOfferFormScreen extends StatefulWidget {
  final Offre? offer;
  const AdminOfferFormScreen({super.key, this.offer});

  @override
  State<AdminOfferFormScreen> createState() => _AdminOfferFormScreenState();
}

class _AdminOfferFormScreenState extends State<AdminOfferFormScreen> {
  static const _bg = Color(0xFF0B141B);

  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _titre;
  late final TextEditingController _entreprise;
  late final TextEditingController _lieu;
  late final TextEditingController _competences;
  late final TextEditingController _salaireMin;
  late final TextEditingController _salaireMax;
  late final TextEditingController _description;

  ModeTravail _mode = ModeTravail.HYBRIDE;
  TypeContrat _contrat = TypeContrat.CDI;
  TempsTravail _temps = TempsTravail.TEMPS_PLEIN;
  OffreStatut _statut = OffreStatut.BROUILLON;

  // Admin only (dropdowns)
  List<Department> _departments = const [];
  List<Utilisateur> _recruiters = const [];
  Department? _selectedDepartment;
  Utilisateur? _selectedRecruiter;

  bool _loadingRefs = false;
  bool _saving = false;
  String _managerDepartmentName = '';

  bool get _isAdmin => AuthStorage.currentUser?.role == UserRole.ADMIN;
  bool get _isManager => AuthStorage.currentUser?.role == UserRole.MANAGER;

  bool get _allowed => _isAdmin || _isManager;

  @override
  void initState() {
    super.initState();
    final o = widget.offer;

    _titre = TextEditingController(text: o?.titre ?? '');
    _entreprise = TextEditingController(text: o?.entreprise ?? 'Digiwevs');
    _lieu = TextEditingController(text: o?.lieu ?? '');
    _competences = TextEditingController(text: (o?.competences ?? []).join(', '));
    _salaireMin = TextEditingController(text: (o?.salaireMinK ?? 40).toString());
    _salaireMax = TextEditingController(text: (o?.salaireMaxK ?? 60).toString());
    _description = TextEditingController(text: o?.description ?? '');

    _mode = o?.modeTravail ?? ModeTravail.HYBRIDE;
    _contrat = o?.typeContrat ?? TypeContrat.CDI;
    _temps = o?.tempsTravail ?? TempsTravail.TEMPS_PLEIN;
    _statut = o?.statut ?? OffreStatut.BROUILLON;

    // admin: charger départements + recruteurs
    if (_isAdmin) {
      _loadReferences();
    } else if (_isManager) {
      _loadManagerDepartmentName();
    }
  }

  @override
  void dispose() {
    _titre.dispose();
    _entreprise.dispose();
    _lieu.dispose();
    _competences.dispose();
    _salaireMin.dispose();
    _salaireMax.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _loadReferences() async {
    setState(() => _loadingRefs = true);
    try {
      final dio = HttpClient.instance.dio;

      final depRes = await dio.get('/api/departments/');
      final depsData = depRes.data;
      final deps = (depsData is List)
          ? depsData
              .map((e) => Department.fromJson(Map<String, dynamic>.from(e as Map)))
              .toList()
          : <Department>[];

      // Users list (admin-only chez toi)
      final usersRes = await dio.get('/users/');
      final usersData = usersRes.data;
      final users = (usersData is List)
          ? usersData
              .map((e) => Utilisateur.fromJson(Map<String, dynamic>.from(e as Map)))
              .toList()
          : <Utilisateur>[];

      final managers = users.where((u) => u.role == UserRole.MANAGER).toList();

      // Pré-sélection si edit (best-effort par nom)
      Department? depSelected;
      if (widget.offer?.department != null) {
        final depName = widget.offer!.department!.trim().toLowerCase();
        depSelected = deps.firstWhere(
          (d) => d.name.trim().toLowerCase() == depName,
          orElse: () => deps.isNotEmpty ? deps.first : Department(id: '0', name: ''),
        );
        if (depSelected.name.isEmpty) depSelected = null;
      }

Utilisateur? recSelected;
final existingRecruiter = widget.offer?.recruiter?.trim().toLowerCase();

if (existingRecruiter != null && existingRecruiter.isNotEmpty) {
  recSelected = managers.cast<Utilisateur?>().firstWhere(
    (u) {
      if (u == null) return false;
      final full = '${u.nom} ${u.prenom}'.trim().toLowerCase();
      final mail = (u.email).trim().toLowerCase();
      return full == existingRecruiter || mail == existingRecruiter;
    },
    orElse: () => null,
  );
}

setState(() {
  _departments = deps;
  _recruiters = managers;
  _selectedDepartment = depSelected;
  _selectedRecruiter = recSelected; // IMPORTANT
});
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Erreur chargement départements/recruteurs')),
        );
      }
    } finally {
      if (mounted) setState(() => _loadingRefs = false);
    }
  }

  int _toInt(String s, {required int fallback}) => int.tryParse(s.trim()) ?? fallback;

  Future<void> _loadManagerDepartmentName() async {
    final depId = (AuthStorage.currentUser?.departmentId ?? '').trim();
    if (depId.isEmpty) return;
    try {
      final dio = HttpClient.instance.dio;
      final depRes = await dio.get('/api/departments/');
      final depsData = depRes.data;
      final deps = (depsData is List)
          ? depsData
              .map(
                (e) => Department.fromJson(
                  Map<String, dynamic>.from(e as Map),
                ),
              )
              .toList()
          : <Department>[];
      for (final d in deps) {
        if (d.id == depId) {
          if (mounted) setState(() => _managerDepartmentName = d.name);
          return;
        }
      }
    } catch (_) {}
  }

  String _enumStr(Object e) => e.toString().split('.').last;

  Future<void> _save() async {
    if (_saving) return;
    if (!_formKey.currentState!.validate()) return;

    if (_isAdmin) {
      if (_selectedDepartment == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Choisis un département')),
        );
        return;
      }
      if (_selectedRecruiter == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Choisis un recruteur')),
        );
        return;
      }
    }

    final comps = _competences.text
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    final minK = _toInt(_salaireMin.text, fallback: 40);
    final maxK = _toInt(_salaireMax.text, fallback: 60);

    final payload = <String, dynamic>{
      'titre': _titre.text.trim(),
      'entreprise': _entreprise.text.trim().isEmpty ? 'Digiwevs' : _entreprise.text.trim(),
      'lieu': _lieu.text.trim(),
      'competences': comps,
      'salaireMinK': minK,
      'salaireMaxK': maxK,
      'modeTravail': _enumStr(_mode),
      'typeContrat': _enumStr(_contrat),
      'tempsTravail': _enumStr(_temps),
      'statut': _enumStr(_statut),
      'description': _description.text.trim(),

      // ton backend tolère encore "categorie" (ignoré). On le met pour compat si jamais.
      'categorie': '',
    };

    // admin/manager: departmentId + recruiterId
    if (_isAdmin) {
      final depId = int.tryParse(_selectedDepartment!.id);
      payload['departmentId'] = depId ?? _selectedDepartment!.id; // DRF accepte souvent "3" en string
      payload['recruiterId'] = _selectedRecruiter!.id;
    } else if (_isManager) {
      final current = AuthStorage.currentUser;
      final depIdRaw = (current?.departmentId ?? '').trim();
      if (depIdRaw.isEmpty || current == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Departement manager introuvable')),
        );
        return;
      }
      payload['departmentId'] = int.tryParse(depIdRaw) ?? depIdRaw;
      payload['recruiterId'] = current.id;
    }

    setState(() => _saving = true);
    try {
      final dio = HttpClient.instance.dio;

      if (widget.offer == null) {
        await dio.post('/api/offers/', data: payload);
      } else {
        await dio.put('/api/offers/${widget.offer!.id}/', data: payload);
      }

      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Enregistrement impossible')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_allowed) {
      return const Scaffold(body: Center(child: Text('Accès refusé')));
    }

    final isEdit = widget.offer != null;

    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        title: Text(isEdit ? 'Modifier une offre' : 'Créer une offre'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
          children: [
            _sectionTitle('Informations'),
            _field(_titre, label: 'Titre', validator: _required),
            const SizedBox(height: 12),
            _field(_entreprise, label: 'Entreprise'),
            const SizedBox(height: 12),
            _field(_lieu, label: 'Lieu', validator: _required),
            const SizedBox(height: 12),
            _field(_competences, label: 'Compétences (séparées par virgules)'),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: _field(_salaireMin, label: 'Salaire min (k€)', keyboard: TextInputType.number)),
                const SizedBox(width: 12),
                Expanded(child: _field(_salaireMax, label: 'Salaire max (k€)', keyboard: TextInputType.number)),
              ],
            ),
            const SizedBox(height: 12),
            _dropdown<ModeTravail>(
              label: 'Mode de travail',
              value: _mode,
              items: ModeTravail.values,
              onChanged: (v) => setState(() => _mode = v),
            ),
            const SizedBox(height: 12),
            _dropdown<TypeContrat>(
              label: 'Type de contrat',
              value: _contrat,
              items: TypeContrat.values,
              onChanged: (v) => setState(() => _contrat = v),
            ),
            const SizedBox(height: 12),
            _dropdown<TempsTravail>(
              label: 'Temps de travail',
              value: _temps,
              items: TempsTravail.values,
              onChanged: (v) => setState(() => _temps = v),
            ),
            const SizedBox(height: 12),
            _dropdown<OffreStatut>(
              label: 'Statut',
              value: _statut,
              items: OffreStatut.values,
              onChanged: (v) => setState(() => _statut = v),
            ),
            const SizedBox(height: 12),
            _field(_description, label: 'Description', maxLines: 6, validator: _required),

            const SizedBox(height: 18),
            _sectionTitle('Département & recruteur'),
            if (_isManager) ...[
              _readonlyInfo(
                label: 'Département',
                value: widget.offer?.department ??
                    (_managerDepartmentName.isNotEmpty
                        ? _managerDepartmentName
                        : 'Automatique (departement du manager)'),
              ),
              const SizedBox(height: 12),
              _readonlyInfo(
                label: 'Recruteur',
                value: widget.offer?.recruiter ??
                    '${AuthStorage.currentUser?.prenom ?? ''} ${AuthStorage.currentUser?.nom ?? ''}'
                        .trim(),
              ),
            ] else ...[
              if (_loadingRefs)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 6),
                  child: Center(child: CircularProgressIndicator()),
                ),
              _dropdownObj<Department>(
                label: 'Département',
                value: _selectedDepartment,
                items: _departments,
                itemLabel: (d) => d.name,
                onChanged: (d) => setState(() => _selectedDepartment = d),
              ),
              const SizedBox(height: 12),
              _dropdownObj<Utilisateur>(
                label: 'Recruteur (managers)',
                value: _selectedRecruiter,
                items: _recruiters,
                itemLabel: (u) => '${u.nom} ${u.prenom}'.trim().isEmpty ? u.email : '${u.nom} ${u.prenom}',
                onChanged: (u) => setState(() => _selectedRecruiter = u),
              ),
            ],

            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _saving ? null : _save,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              child: Text(
                _saving ? 'En cours...' : (isEdit ? 'Enregistrer' : 'Créer'),
                style: const TextStyle(fontWeight: FontWeight.w900),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String? _required(String? v) {
    if (v == null || v.trim().isEmpty) return 'Champ obligatoire';
    return null;
  }

  Widget _sectionTitle(String t) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(t, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
    );
  }

  Widget _field(
    TextEditingController c, {
    required String label,
    String? Function(String?)? validator,
    TextInputType keyboard = TextInputType.text,
    int maxLines = 1,
  }) {
    return TextFormField(
      controller: c,
      validator: validator,
      keyboardType: keyboard,
      maxLines: maxLines,
      decoration: InputDecoration(
        labelText: label,
        filled: true,
        fillColor: Colors.white10,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }

  Widget _readonlyInfo({required String label, required String value}) {
    return InputDecorator(
      decoration: InputDecoration(
        labelText: label,
        filled: true,
        fillColor: Colors.white10,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      ),
      child: Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
    );
  }

  // Dropdown enum (ModeTravail, TypeContrat, TempsTravail, OffreStatut)
  Widget _dropdown<T extends Object>({
    required String label,
    required T value,
    required List<T> items,
    required ValueChanged<T> onChanged,
  }) {
    String enumLabel(T e) => e.toString().split('.').last.replaceAll('_', ' ');

    return InputDecorator(
      decoration: InputDecoration(
        labelText: label,
        filled: true,
        fillColor: Colors.white10,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: value,
          isExpanded: true,
          items: items
              .map((e) => DropdownMenuItem<T>(
                    value: e,
                    child: Text(enumLabel(e)),
                  ))
              .toList(),
          onChanged: (v) {
            if (v == null) return;
            onChanged(v);
          },
        ),
      ),
    );
  }

  // Dropdown objets (Department, Utilisateur)
  Widget _dropdownObj<T extends Object>({
    required String label,
    required T? value,
    required List<T> items,
    required String Function(T) itemLabel,
    required ValueChanged<T?> onChanged,
  }) {
    return InputDecorator(
      decoration: InputDecoration(
        labelText: label,
        filled: true,
        fillColor: Colors.white10,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: value,
          isExpanded: true,
          hint: const Text('Choisir...'),
          items: items
              .map((e) => DropdownMenuItem<T>(
                    value: e,
                    child: Text(itemLabel(e)),
                  ))
              .toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }
}


