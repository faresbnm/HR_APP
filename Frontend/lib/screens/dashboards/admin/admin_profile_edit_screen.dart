import 'package:flutter/material.dart';

import '../../../core/api_client.dart';
import '../../../core/auth_storage.dart';
import '../../../core/image_actions.dart';
import '../../../models/utilisateur.dart';

class AdminProfileEditScreen extends StatefulWidget {
  const AdminProfileEditScreen({super.key});

  @override
  State<AdminProfileEditScreen> createState() => _AdminProfileEditScreenState();
}

class _AdminProfileEditScreenState extends State<AdminProfileEditScreen> {
  late Utilisateur _u;

  late final TextEditingController _prenomCtrl;
  late final TextEditingController _nomCtrl;
  late final TextEditingController _emailCtrl;
  late final TextEditingController _telCtrl;
  late final TextEditingController _ageCtrl;

  // AJOUTS
  late final TextEditingController _lieuCtrl;
  DateTime? _dob;

  Gender? _gender;
  SituationFamiliale? _situation;
  Degree? _degree;

  bool _hasChildren = false;
  int _childrenCount = 0;

  @override
  void initState() {
    super.initState();
    _u = AuthStorage.currentUser!;

    _prenomCtrl = TextEditingController(text: _u.prenom);
    _nomCtrl = TextEditingController(text: _u.nom);
    _emailCtrl = TextEditingController(text: _u.email);
    _telCtrl = TextEditingController(text: _u.telephone ?? '');
    _ageCtrl = TextEditingController(text: _u.age == 0 ? '' : _u.age.toString());

    // AJOUTS
    _lieuCtrl = TextEditingController(text: (_u.lieuResidence ?? '').trim());
    _dob = _u.dateNaissance;

    _gender = _u.gender;
    _situation = _u.situationFamiliale;
    _degree = _u.degree;

    _hasChildren = _u.childrend;
    _childrenCount = _u.nmbrChildren ?? 0;
  }

  @override
  void dispose() {
    _prenomCtrl.dispose();
    _nomCtrl.dispose();
    _emailCtrl.dispose();
    _telCtrl.dispose();
    _ageCtrl.dispose();
    _lieuCtrl.dispose();
    super.dispose();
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

  Future<void> _pickDob() async {
    final now = DateTime.now();
    final initial = _dob ?? DateTime(now.year - 20, 1, 1);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(1950, 1, 1),
      lastDate: now,
    );
    if (picked == null) return;
    setState(() => _dob = picked);
  }

  String _fmt(DateTime d) {
    final dd = d.day.toString().padLeft(2, '0');
    final mm = d.month.toString().padLeft(2, '0');
    final yy = d.year.toString();
    return '$dd/$mm/$yy';
  }

  Future<void> _pickAdminAvatar() async {
    final bytes = await ImageActions.pickAvatarBytes();
    if (bytes == null) return;

    ApiClient.setMyAvatarBytes(bytes);

    final refreshed = ApiClient.getMyProfile() ?? AuthStorage.currentUser;
    if (refreshed == null) return;

    setState(() {
      _u = refreshed;
    });
  }

  Future<void> _save() async {
    final prenom = _prenomCtrl.text.trim();
    final nom = _nomCtrl.text.trim();
    final email = _emailCtrl.text.trim();

    if (prenom.isEmpty || nom.isEmpty || email.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Prénom, nom et email sont obligatoires')),
      );
      return;
    }

    final age = int.tryParse(_ageCtrl.text.trim());

    final updated = ApiClient.adminUpdateUserById(
      userId: _u.id,
      prenom: prenom,
      nom: nom,
      email: email,
      telephone: _telCtrl.text.trim(),
      age: age,

      // AJOUTS
      lieuResidence: _lieuCtrl.text.trim(),
      dateNaissance: _dob,

      gender: _gender,
      situationFamiliale: _situation,
      degree: _degree,
      childrend: _hasChildren,
      nmbrChildren: _hasChildren ? _childrenCount : null,
    );

    if (updated == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Impossible de sauvegarder')),
      );
      return;
    }

    await AuthStorage.saveUser(updated);

    if (!mounted) return;
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0B1220),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0B1220),
        title: const Text('Modifier le profil'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const SizedBox(height: 8),

          // PHOTO ADMIN
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFF0F1B2E),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white.withOpacity(0.06)),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 26,
                  backgroundColor: Colors.white12,
                  backgroundImage: (_u.avatarBytes != null && _u.avatarBytes!.isNotEmpty)
                      ? MemoryImage(_u.avatarBytes!)
                      : null,
                  child: (_u.avatarBytes == null || _u.avatarBytes!.isEmpty)
                      ? const Icon(Icons.person, color: Colors.white70)
                      : null,
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'Photo de profil',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
                  ),
                ),
                ElevatedButton(
                  onPressed: _pickAdminAvatar,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2A7CFF),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: const Text('Changer', style: TextStyle(fontWeight: FontWeight.w900)),
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),

          Text(
            'INFORMATIONS PERSONNELLES',
            style: TextStyle(color: Colors.white.withOpacity(0.35), fontWeight: FontWeight.w800, fontSize: 12),
          ),
          const SizedBox(height: 10),

          TextField(controller: _prenomCtrl, style: const TextStyle(color: Colors.white), decoration: _dec('Prénom')),
          const SizedBox(height: 12),

          TextField(controller: _nomCtrl, style: const TextStyle(color: Colors.white), decoration: _dec('Nom')),
          const SizedBox(height: 12),

          TextField(
            controller: _emailCtrl,
            style: const TextStyle(color: Colors.white),
            decoration: _dec('Email'),
            keyboardType: TextInputType.emailAddress,
          ),
          const SizedBox(height: 12),

          TextField(
            controller: _telCtrl,
            style: const TextStyle(color: Colors.white),
            decoration: _dec('Téléphone'),
            keyboardType: TextInputType.phone,
          ),
          const SizedBox(height: 12),

          TextField(
            controller: _ageCtrl,
            style: const TextStyle(color: Colors.white),
            decoration: _dec('Âge'),
            keyboardType: TextInputType.number,
          ),
          const SizedBox(height: 12),

          TextField(
            controller: _lieuCtrl,
            style: const TextStyle(color: Colors.white),
            decoration: _dec('Lieu de résidence (ville)'),
          ),
          const SizedBox(height: 12),

          InkWell(
            onTap: _pickDob,
            child: InputDecorator(
              decoration: _dec('Date de naissance'),
              child: Text(
                _dob == null ? '-' : _fmt(_dob!),
                style: const TextStyle(color: Colors.white),
              ),
            ),
          ),

          const SizedBox(height: 18),
          Text(
            'PROFIL',
            style: TextStyle(color: Colors.white.withOpacity(0.35), fontWeight: FontWeight.w800, fontSize: 12),
          ),
          const SizedBox(height: 10),

          DropdownButtonFormField<Gender?>(
            value: _gender,
            dropdownColor: const Color(0xFF0F1B2E),
            style: const TextStyle(color: Colors.white),
            decoration: _dec('Sexe'),
            items: const [
              DropdownMenuItem(value: null, child: Text('Non défini')),
              DropdownMenuItem(value: Gender.M, child: Text('Masculin')),
              DropdownMenuItem(value: Gender.F, child: Text('Féminin')),
            ],
            onChanged: (v) => setState(() => _gender = v),
          ),
          const SizedBox(height: 12),

          DropdownButtonFormField<SituationFamiliale?>(
            value: _situation,
            dropdownColor: const Color(0xFF0F1B2E),
            style: const TextStyle(color: Colors.white),
            decoration: _dec('Situation familiale'),
            items: [
              const DropdownMenuItem(value: null, child: Text('Non défini')),
              ...SituationFamiliale.values.map(
                (s) => DropdownMenuItem(value: s, child: Text(s.toString().split('.').last)),
              ),
            ],
            onChanged: (v) => setState(() => _situation = v),
          ),
          const SizedBox(height: 12),

          DropdownButtonFormField<Degree?>(
            value: _degree,
            dropdownColor: const Color(0xFF0F1B2E),
            style: const TextStyle(color: Colors.white),
            decoration: _dec('Diplôme'),
            items: [
              const DropdownMenuItem(value: null, child: Text('Non défini')),
              ...Degree.values.map(
                (d) => DropdownMenuItem(value: d, child: Text(d.toString().split('.').last)),
              ),
            ],
            onChanged: (v) => setState(() => _degree = v),
          ),

          const SizedBox(height: 18),
          Text(
            'FAMILLE',
            style: TextStyle(color: Colors.white.withOpacity(0.35), fontWeight: FontWeight.w800, fontSize: 12),
          ),
          const SizedBox(height: 10),

          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFF0F1B2E),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white.withOpacity(0.06)),
            ),
            child: Row(
              children: [
                const Expanded(
                  child: Text('Enfants', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                ),
                Switch(value: _hasChildren, onChanged: (v) => setState(() => _hasChildren = v)),
              ],
            ),
          ),

          if (_hasChildren) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFF0F1B2E),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.white.withOpacity(0.06)),
              ),
              child: Row(
                children: [
                  const Expanded(
                    child: Text('Nombre d’enfants', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                  ),
                  IconButton(
                    onPressed: _childrenCount <= 0 ? null : () => setState(() => _childrenCount--),
                    icon: const Icon(Icons.remove, color: Colors.white70),
                  ),
                  Text('$_childrenCount', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                  IconButton(
                    onPressed: () => setState(() => _childrenCount++),
                    icon: const Icon(Icons.add, color: Colors.white70),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 18),
          SizedBox(
            height: 52,
            child: ElevatedButton(
              onPressed: _save,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2A7CFF),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              child: const Text('Enregistrer', style: TextStyle(fontWeight: FontWeight.w900)),
            ),
          ),
          const SizedBox(height: 10),
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler', style: TextStyle(color: Colors.white70)),
          ),
        ],
      ),
    );
  }
}
