import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../../../core/users_management_api.dart';
import '../../../models/department.dart';
import '../../../models/utilisateur.dart';

class AdminUserFormScreen extends StatefulWidget {
  final Utilisateur? user;
  const AdminUserFormScreen({super.key, this.user});

  @override
  State<AdminUserFormScreen> createState() => _AdminUserFormScreenState();
}

class _AdminUserFormScreenState extends State<AdminUserFormScreen> {
  late final TextEditingController _prenomCtrl;
  late final TextEditingController _nomCtrl;
  late final TextEditingController _emailCtrl;
  late final TextEditingController _telCtrl;
  late final TextEditingController _ageCtrl;
  late final TextEditingController _jobTitleCtrl;
  late final TextEditingController _passwordCtrl;
  late final TextEditingController _confirmPasswordCtrl;
  bool _hidePassword = true;
  bool _hideConfirm = true;



  // Experiences
  late final TextEditingController _expCtrl;
  final List<String> _experiences = [];

  // Optional (si ton Utilisateur les a déjà)
  late final TextEditingController _lieuCtrl;
  DateTime? _dob;

  UserRole _role = UserRole.EMPLOYE;
  bool _isActive = true;

  Gender? _gender;
  SituationFamiliale? _situation;
  Degree? _degree;

  bool _hasChildren = false;
  int _childrenCount = 0;

  // Departments
  List<Department> _departments = <Department>[];
  String? _selectedDepartmentId;
  bool _loadingDepartments = false;

  bool _saving = false;

  @override
  void initState() {
    super.initState();

    final u = widget.user;

    _passwordCtrl = TextEditingController();
    _confirmPasswordCtrl = TextEditingController();

    _prenomCtrl = TextEditingController(text: u?.prenom ?? '');
    _nomCtrl = TextEditingController(text: u?.nom ?? '');
    _emailCtrl = TextEditingController(text: u?.email ?? '');
    _telCtrl = TextEditingController(text: (u?.telephone ?? '').trim());
    _ageCtrl = TextEditingController(text: (u == null || u.age == 0) ? '' : u.age.toString());
    _jobTitleCtrl = TextEditingController(text: (u?.jobTitle ?? '').trim());

    _lieuCtrl = TextEditingController(text: (u?.lieuResidence ?? '').trim());
    _dob = u?.dateNaissance;

    _expCtrl = TextEditingController();

    if (u != null) {
      _role = u.role;
      _isActive = u.isActive;

      _gender = u.gender;
      _situation = u.situationFamiliale;
      _degree = u.degree;

      _hasChildren = u.childrend;
      _childrenCount = u.nmbrChildren ?? 0;

      _experiences
        ..clear()
        ..addAll(u.experiences);
    }

    _selectedDepartmentId = u?.departmentId;

    Future.microtask(_loadDepartments);
  }

  @override
  void dispose() {
    _passwordCtrl.dispose();
    _confirmPasswordCtrl.dispose();

    _prenomCtrl.dispose();
    _nomCtrl.dispose();
    _emailCtrl.dispose();
    _telCtrl.dispose();
    _ageCtrl.dispose();
    _jobTitleCtrl.dispose();
    _lieuCtrl.dispose();
    _expCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadDepartments() async {
    setState(() => _loadingDepartments = true);
    try {
      final deps = await UsersManagementApi.fetchDepartments(); // Future<List<Department>>
      if (!mounted) return;
      setState(() => _departments = deps);
    } on DioException catch (e) {
      final msg = e.response?.data?['message']?.toString() ?? e.message ?? 'Erreur chargement départements';
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
      }
    } finally {
      if (mounted) setState(() => _loadingDepartments = false);
    }
  }

  InputDecoration _dec(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: Colors.white.withOpacity(0.35)),
      filled: true,
      fillColor: const Color(0xFF0F1B2E),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.white.withOpacity(0.06)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFF2A7CFF)),
      ),
    );
  }

  Widget _sectionLabel(String text) {
    return Text(
      text,
      style: TextStyle(
        color: Colors.white.withOpacity(0.35),
        fontWeight: FontWeight.w800,
        fontSize: 12,
        letterSpacing: 0.3,
      ),
    );
  }

  void _addExperience() {
    final v = _expCtrl.text.trim();
    if (v.isEmpty) return;

    setState(() {
      _experiences.insert(0, v);
      _expCtrl.clear();
    });
  }

  void _removeExperience(String e) {
    setState(() => _experiences.remove(e));
  }

  String _mapRole(UserRole r) {
    switch (r) {
      case UserRole.ADMIN:
        return "admin";
      case UserRole.MANAGER:
        return "manager";
      case UserRole.EMPLOYE:
        return "employee";
      case UserRole.CANDIDAT:
        return "candidate";
    }
  }

  String _mapSituation(SituationFamiliale s) {
    // adapte si ton backend utilise d'autres valeurs
    switch (s) {
      case SituationFamiliale.CELIBATAIRE:
        return "single";
      case SituationFamiliale.MARIE:
        return "married";
      case SituationFamiliale.DIVORCE:
        return "divorced";
      case SituationFamiliale.VEUF:
        return "widowed";
      case SituationFamiliale.AUTRE:
        return "other";
    }
  }

  Future<void> _save() async {
    if (_saving) return;

    final prenom = _prenomCtrl.text.trim();
    final nom = _nomCtrl.text.trim();
    final email = _emailCtrl.text.trim();
    final tel = _telCtrl.text.trim();
    final ageStr = _ageCtrl.text.trim();
    final job = _jobTitleCtrl.text.trim();

    if (prenom.isEmpty || nom.isEmpty || email.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Veuillez remplir prénom, nom, email')),
      );
      return;
    }

    int? age;
    if (ageStr.isNotEmpty) {
      age = int.tryParse(ageStr);
      if (age == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Âge invalide')),
        );
        return;
      }
    }

    if (widget.user == null) {
      final p1 = _passwordCtrl.text.trim();
      final p2 = _confirmPasswordCtrl.text.trim();

      if (p1.isEmpty || p2.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Veuillez saisir le mot de passe')),
        );
        return;
      }
      if (p1 != p2) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Les mots de passe ne correspondent pas')),
        );
        return;
      }
      if (p1.length < 8) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Mot de passe: minimum 8 caractères')),
        );
        return;
      }
    }


    setState(() => _saving = true);

    final payload = <String, dynamic>{
      "email": email,
      if (widget.user == null) "password": _passwordCtrl.text.trim(),
      "nom": nom,
      "prenom": prenom,
      "telephone": tel.isEmpty ? null : tel,
      "age": age ?? 0,
      "gender": _gender == null ? "M" : (_gender == Gender.F ? "F" : "M"),
      "situation_familial": _situation == null ? "single" : _mapSituation(_situation!),
      "children": _hasChildren,
      "nbr_children": _hasChildren ? _childrenCount : 0,
      "role": _mapRole(_role),
      "jobTitle": job.isEmpty ? null : job,
      "experiences": List<String>.from(_experiences),

      // FK id
      "department": _selectedDepartmentId,

      // si backend accepte en update
      "is_active": _isActive,

      // Ces champs ne doivent être envoyés que si ton backend les supporte.
      // Sinon commente-les pour éviter 400.
      // "lieuResidence": _lieuCtrl.text.trim().isEmpty ? null : _lieuCtrl.text.trim(),
      // "dateNaissance": _dob?.toIso8601String(),
      // "degree": _degree?.name,
    };

    try {
      if (widget.user == null) {
        await UsersManagementApi.adminCreateUser(payload);
      } else {
        await UsersManagementApi.adminUpdateUser(widget.user!.id, payload);
      }

      if (!mounted) return;
      Navigator.pop(context, true);
    } on DioException catch (e) {
      final data = e.response?.data;
      String msg;

      if (data is Map && data['message'] != null) {
        msg = data['message'].toString();
      } else if (data is Map) {
        // DRF field errors {field:[...]}
        msg = data.entries.map((kv) => '${kv.key}: ${kv.value}').join('\n');
      } else {
        msg = e.message ?? 'Erreur serveur';
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.user != null;

    return Scaffold(
      backgroundColor: const Color(0xFF0B1220),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0B1220),
        title: Text(isEdit ? 'Modifier utilisateur' : 'Créer utilisateur'),
        actions: [
          TextButton(
            onPressed: _saving ? null : _save,
            child: _saving
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : const Text('Enregistrer'),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionLabel('Informations'),
            const SizedBox(height: 8),

            TextField(controller: _prenomCtrl, style: const TextStyle(color: Colors.white), decoration: _dec('Prénom')),
            const SizedBox(height: 10),
            TextField(controller: _nomCtrl, style: const TextStyle(color: Colors.white), decoration: _dec('Nom')),
            const SizedBox(height: 10),
            TextField(controller: _emailCtrl, style: const TextStyle(color: Colors.white), decoration: _dec('Email')),
            if (widget.user == null) ...[
              const SizedBox(height: 10),
              TextField(
                controller: _passwordCtrl,
                obscureText: _hidePassword,
                style: const TextStyle(color: Colors.white),
                decoration: _dec('Mot de passe').copyWith(
                  suffixIcon: IconButton(
                    onPressed: () => setState(() => _hidePassword = !_hidePassword),
                    icon: Icon(_hidePassword ? Icons.visibility_off : Icons.visibility),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _confirmPasswordCtrl,
                obscureText: _hideConfirm,
                style: const TextStyle(color: Colors.white),
                decoration: _dec('Confirmer mot de passe').copyWith(
                  suffixIcon: IconButton(
                    onPressed: () => setState(() => _hideConfirm = !_hideConfirm),
                    icon: Icon(_hideConfirm ? Icons.visibility_off : Icons.visibility),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 10),
            TextField(controller: _telCtrl, style: const TextStyle(color: Colors.white), decoration: _dec('Téléphone')),
            const SizedBox(height: 10),
            TextField(
              controller: _ageCtrl,
              keyboardType: TextInputType.number,
              style: const TextStyle(color: Colors.white),
              decoration: _dec('Âge'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _jobTitleCtrl,
              style: const TextStyle(color: Colors.white),
              decoration: _dec('Job Title'),
            ),

            const SizedBox(height: 18),
            _sectionLabel('Rôle / Statut'),
            const SizedBox(height: 8),

            DropdownButtonFormField<UserRole>(
              value: _role,
              items: UserRole.values
                  .map((r) => DropdownMenuItem<UserRole>(
                        value: r,
                        child: Text(r.toString().split('.').last),
                      ))
                  .toList(),
              onChanged: (v) => setState(() => _role = v ?? _role),
              decoration: _dec('Rôle'),
              dropdownColor: const Color(0xFF0F1B2E),
              style: const TextStyle(color: Colors.white),
            ),

            const SizedBox(height: 10),

            SwitchListTile(
              value: _isActive,
              onChanged: (v) => setState(() => _isActive = v),
              title: const Text('Compte actif', style: TextStyle(color: Colors.white)),
              subtitle: Text(_isActive ? 'Actif' : 'Inactif', style: TextStyle(color: Colors.white70)),
              tileColor: const Color(0xFF0F1B2E),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),

            const SizedBox(height: 18),
            _sectionLabel('Département'),
            const SizedBox(height: 8),

            if (_loadingDepartments)
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFF0F1B2E),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.white.withOpacity(0.06)),
                ),
                child: const Row(
                  children: [
                    SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
                    SizedBox(width: 10),
                    Text('Chargement...', style: TextStyle(color: Colors.white)),
                  ],
                ),
              )
            else
              DropdownButtonFormField<String>(
                value: _selectedDepartmentId,
                items: _departments
                    .map((Department d) => DropdownMenuItem<String>(
                          value: d.id,
                          child: Text(d.name),
                        ))
                    .toList(),
                onChanged: (v) => setState(() => _selectedDepartmentId = v),
                decoration: _dec('Département'),
                dropdownColor: const Color(0xFF0F1B2E),
                style: const TextStyle(color: Colors.white),
              ),

            const SizedBox(height: 18),
            _sectionLabel('Expériences'),
            const SizedBox(height: 8),

            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _expCtrl,
                    style: const TextStyle(color: Colors.white),
                    decoration: _dec('Ajouter une expérience'),
                  ),
                ),
                const SizedBox(width: 10),
                ElevatedButton(
                  onPressed: _addExperience,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2A7CFF),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: const Text('Ajouter'),
                ),
              ],
            ),

            const SizedBox(height: 10),

            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _experiences
                  .map((e) => Chip(
                        label: Text(e),
                        onDeleted: () => _removeExperience(e),
                      ))
                  .toList(),
            ),

            const SizedBox(height: 22),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _saving ? null : _save,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2A7CFF),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                child: Text(_saving ? 'Enregistrement...' : 'Enregistrer'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
