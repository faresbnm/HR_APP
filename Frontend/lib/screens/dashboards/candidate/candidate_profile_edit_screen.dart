import 'package:flutter/material.dart';

import '../../../core/api_client.dart';
import '../../../core/image_actions.dart';
import '../../../core/file_actions.dart';
import '../../../models/utilisateur.dart';
import '../../../core/users_management_api.dart';
import '../../../core/auth_storage.dart';
import 'package:dio/dio.dart';
import '../../../core/documents_api.dart';


class CandidateProfileEditScreen extends StatefulWidget {
  const CandidateProfileEditScreen({super.key});

  @override
  State<CandidateProfileEditScreen> createState() => _CandidateProfileEditScreenState();
}

class _CandidateProfileEditScreenState extends State<CandidateProfileEditScreen> {
  static const _bg = Color(0xFF0B141B);
  static const _accent = Color(0xFF1FB6FF);
  static const _muted = Color(0xFF7D8A97);


  late Utilisateur _user;

  late final TextEditingController _nomCtrl;
  late final TextEditingController _prenomCtrl;
  late final TextEditingController _telCtrl;
  late final TextEditingController _ageCtrl;
  late final TextEditingController _nmbrChildrenCtrl;

  // AJOUTS
  late final TextEditingController _lieuCtrl;
  DateTime? _dob;

  Gender? _gender;
  SituationFamiliale? _situation;
  bool _childrend = false;
  bool _saving = false;


  Degree? _degree;

  String? _genderToApi(Gender? g) {
  if (g == null) return null;
  return g == Gender.F ? 'F' : 'M';
}

String? _situationToApi(SituationFamiliale? s) {
  if (s == null) return null;
  switch (s) {
    case SituationFamiliale.CELIBATAIRE:
      return 'single';
    case SituationFamiliale.MARIE:
      return 'married';
    case SituationFamiliale.DIVORCE:
      return 'divorced';
    case SituationFamiliale.VEUF:
      return 'widowed';
    case SituationFamiliale.AUTRE:
      return 'other';
  }
}


  @override
  void initState() {
    super.initState();
    final u = ApiClient.getMyProfile();
    _user = u ??
        Utilisateur(
          id: '0',
          nom: 'User',
          prenom: 'Unknown',
          email: '',
          role: UserRole.CANDIDAT,
          age: 0,
        );

    _nomCtrl = TextEditingController(text: _user.nom);
    _prenomCtrl = TextEditingController(text: _user.prenom);
    _telCtrl = TextEditingController(text: _user.telephone ?? '');
    _ageCtrl = TextEditingController(text: (_user.age > 0) ? '${_user.age}' : '');
    _nmbrChildrenCtrl =
        TextEditingController(text: _user.nmbrChildren == null ? '' : '${_user.nmbrChildren}');

    // AJOUTS
    _lieuCtrl = TextEditingController(text: _user.lieuResidence ?? '');
    _dob = _user.dateNaissance;

    _gender = _user.gender;
    _situation = _user.situationFamiliale;
    _childrend = _user.childrend;

    _degree = _user.degree;
  }

  @override
  void dispose() {
    _nomCtrl.dispose();
    _prenomCtrl.dispose();
    _telCtrl.dispose();
    _ageCtrl.dispose();
    _nmbrChildrenCtrl.dispose();

    // AJOUT
    _lieuCtrl.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final docs = _user.documents;

    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        elevation: 0,
        title: const Text('Modifier le profil'),
        actions: [
          TextButton(
            onPressed: _saving ? null : _save,
            child: const Text(
              'Enregistrer',
              style: TextStyle(color: _accent, fontWeight: FontWeight.w900),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
        children: [
          _card(
            child: Row(
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: Colors.white12,
                  backgroundImage: (_user.avatarBytes != null && _user.avatarBytes!.isNotEmpty)
                      ? MemoryImage(_user.avatarBytes!)
                      : null,
                  child: (_user.avatarBytes == null || _user.avatarBytes!.isEmpty)
                      ? Text(_initials(_user), style: const TextStyle(fontWeight: FontWeight.w900))
                      : null,
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'Photo de profil',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900),
                  ),
                ),
                ElevatedButton(
                  onPressed: _pickPhoto,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _accent,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: const Text('Changer', style: TextStyle(fontWeight: FontWeight.w900)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Informations',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900)),
                const SizedBox(height: 10),

                TextField(controller: _prenomCtrl, decoration: const InputDecoration(labelText: 'Prénom')),
                const SizedBox(height: 10),
                TextField(controller: _nomCtrl, decoration: const InputDecoration(labelText: 'Nom')),
                const SizedBox(height: 10),
                TextField(controller: _telCtrl, decoration: const InputDecoration(labelText: 'Téléphone')),
                const SizedBox(height: 10),

                TextField(
                  controller: _ageCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Âge'),
                ),
                const SizedBox(height: 10),

                // AJOUTS
                TextField(
                  controller: _lieuCtrl,
                  decoration: const InputDecoration(labelText: 'Lieu de résidence (ville)'),
                ),
                const SizedBox(height: 10),

                InkWell(
                  onTap: _pickDob,
                  child: InputDecorator(
                    decoration: const InputDecoration(labelText: 'Date de naissance'),
                    child: Text(
                      _dob == null ? '-' : _fmt(_dob!),
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                ),
                const SizedBox(height: 10),

                DropdownButtonFormField<Degree>(
                  value: _degree,
                  items: const [
                    DropdownMenuItem(value: Degree.BAC, child: Text('Bac')),
                    DropdownMenuItem(value: Degree.LICENCE, child: Text('Licence')),
                    DropdownMenuItem(value: Degree.MASTER, child: Text('Master')),
                    DropdownMenuItem(value: Degree.DOCTORAT, child: Text('Doctorat')),
                    DropdownMenuItem(value: Degree.AUTRE, child: Text('Autre')),
                  ],
                  onChanged: (v) => setState(() => _degree = v),
                  decoration: const InputDecoration(labelText: 'Diplôme'),
                ),
                const SizedBox(height: 10),

                DropdownButtonFormField<Gender>(
                  value: _gender,
                  items: const [
                    DropdownMenuItem(value: Gender.M, child: Text('M')),
                    DropdownMenuItem(value: Gender.F, child: Text('F')),
                  ],
                  onChanged: (v) => setState(() => _gender = v),
                  decoration: const InputDecoration(labelText: 'Genre'),
                ),
                const SizedBox(height: 10),

                DropdownButtonFormField<SituationFamiliale>(
                  value: _situation,
                  items: const [
                    DropdownMenuItem(value: SituationFamiliale.CELIBATAIRE, child: Text('Célibataire')),
                    DropdownMenuItem(value: SituationFamiliale.MARIE, child: Text('Marié')),
                    DropdownMenuItem(value: SituationFamiliale.DIVORCE, child: Text('Divorcé')),
                    DropdownMenuItem(value: SituationFamiliale.VEUF, child: Text('Veuf')),
                    DropdownMenuItem(value: SituationFamiliale.AUTRE, child: Text('Autre')),
                  ],
                  onChanged: (v) => setState(() => _situation = v),
                  decoration: const InputDecoration(labelText: 'Situation familiale'),
                ),
                const SizedBox(height: 10),

                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('A des enfants', style: TextStyle(color: Colors.white)),
                  value: _childrend,
                  onChanged: (v) {
                    setState(() {
                      _childrend = v;
                      if (!v) _nmbrChildrenCtrl.text = '';
                    });
                  },
                ),

                if (_childrend) ...[
                  const SizedBox(height: 10),
                  TextField(
                    controller: _nmbrChildrenCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Nombre d’enfants'),
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(height: 14),

          _card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('CV & Documents',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900)),
                const SizedBox(height: 10),

                if (docs.isEmpty)
                  const Text('Aucun document.', style: TextStyle(color: _muted))
                else
                  ...docs.map(
                    (d) => ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.insert_drive_file, color: Colors.white70),
                      title: Text(d.name, style: const TextStyle(color: Colors.white)),
                      subtitle: Text('Mis à jour: ${_fmt(d.updatedAt)}',
                          style: const TextStyle(color: _muted)),
                      trailing: IconButton(
                        onPressed: () {
                          setState(() {
                            _deleteDoc(d);
                          });
                        },
                        icon: const Icon(Icons.delete_outline, color: Colors.white70),
                      ),
                    ),
                  ),

                const SizedBox(height: 6),

                OutlinedButton(
                  onPressed: () => _addDocument(kind: 'document'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: Colors.white24),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: const Text('Ajouter un document', style: TextStyle(fontWeight: FontWeight.w900)),
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          _card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Expériences',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900)),
                const SizedBox(height: 10),

                if (_user.experiences.isEmpty)
                  const Text('Aucune expérience.', style: TextStyle(color: _muted))
                else
                  ..._user.experiences.map((e) => _expTile(e)),

                const SizedBox(height: 6),

                OutlinedButton(
                  onPressed: _addExperience,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: Colors.white24),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: const Text('Ajouter une expérience', style: TextStyle(fontWeight: FontWeight.w900)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _expTile(String label) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white10,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white12),
      ),
      child: Row(
        children: [
          const Icon(Icons.work_outline, color: Colors.white70, size: 18),
          const SizedBox(width: 8),
          Expanded(child: Text(label, style: const TextStyle(color: Colors.white))),
          IconButton(
            onPressed: () {
              final list = List<String>.from(_user.experiences)..remove(label);
              ApiClient.updateMyProfile(experiences: list);
              setState(() => _user = ApiClient.getMyProfile()!);
            },
            icon: const Icon(Icons.close, color: Colors.white70),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteDoc(ProfileDocument d) async {
  try {
    await DocumentsApi.instance.delete(d.id);

    final nextDocs = _user.documents.where((x) => x.id != d.id).toList();
    final updatedUser = _user.copyWith(documents: nextDocs);

    await AuthStorage.updateUser(updatedUser);
    setState(() => _user = updatedUser);
  } on DocumentsApiException catch (e) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
  }
}

  Future<void> _pickPhoto() async {
    final bytes = await ImageActions.pickAvatarBytes();
    if (bytes == null) return;

    setState(() {
      ApiClient.setMyAvatarBytes(bytes);
      _user = ApiClient.getMyProfile()!;
    });
  }

Future<void> _addDocument({required String kind}) async {
  final picked = await FileActions.pickDocument();
  if (picked == null) return;

  try {
    final uploaded = await DocumentsApi.instance.upload(
      bytes: picked.bytes,
      filename: picked.name,
      kind: kind, // 'cv' ou 'document'
    );

    final nextDocs = List<ProfileDocument>.from(_user.documents)..add(uploaded);
    final updatedUser = _user.copyWith(documents: nextDocs);

    await AuthStorage.updateUser(updatedUser);
    setState(() => _user = updatedUser);
  } on DocumentsApiException catch (e) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
  }
}

  Future<void> _addExperience() async {
    final ctrl = TextEditingController();
    final value = await showDialog<String>(
      context: context,
      builder: (_) {
        return AlertDialog(
          backgroundColor: const Color(0xFF101F2A),
          title: const Text('Nouvelle expérience', style: TextStyle(color: Colors.white)),
          content: TextField(
            controller: ctrl,
            decoration: const InputDecoration(labelText: 'Ex: Développeur Fullstack Senior'),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annuler')),
            TextButton(onPressed: () => Navigator.pop(context, ctrl.text.trim()), child: const Text('Ajouter')),
          ],
        );
      },
    );

    final text = (value ?? '').trim();
    if (text.isEmpty) return;

    final list = List<String>.from(_user.experiences)..insert(0, text);
    ApiClient.updateMyProfile(experiences: list);
    setState(() => _user = ApiClient.getMyProfile()!);
  }

  // AJOUT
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

Future<void> _save() async {
  if (_saving) return;

  final ageText = _ageCtrl.text.trim();
  final ageParsed = ageText.isEmpty ? _user.age : int.tryParse(ageText);
  if (ageParsed == null) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Âge invalide")),
    );
    return;
  }

  int? nmbrChildrenParsed;
  if (_childrend) {
    final t = _nmbrChildrenCtrl.text.trim();
    nmbrChildrenParsed = t.isEmpty ? null : int.tryParse(t);
    if (nmbrChildrenParsed != null && nmbrChildrenParsed < 0) nmbrChildrenParsed = 0;
  }

  // Payload backend: n’envoie QUE les champs connus par ton backend
  final payload = <String, dynamic>{
    'nom': _nomCtrl.text.trim(),
    'prenom': _prenomCtrl.text.trim(),
    'telephone': _telCtrl.text.trim(),
    'age': ageParsed,
    'gender': _genderToApi(_gender) ?? _genderToApi(_user.gender),
    'situation_familial': _situationToApi(_situation) ?? _situationToApi(_user.situationFamiliale),
    'children': _childrend,
    'nbr_children': _childrend ? (nmbrChildrenParsed ?? _user.nmbrChildren ?? 0) : 0,
  };

  setState(() => _saving = true);

  try {
    final updated = await UsersManagementApi.adminUpdateUser(_user.id, payload);

    // Important: ne pas perdre tes champs "locaux" (degree/lieu/dateNaissance)
    final merged = _user.copyWith(
      nom: updated.nom,
      prenom: updated.prenom,
      telephone: updated.telephone,
      age: updated.age,
      gender: updated.gender,
      situationFamiliale: updated.situationFamiliale,
      childrend: updated.childrend,
      nmbrChildren: updated.nmbrChildren,
      jobTitle: updated.jobTitle,
      experiences: updated.experiences,

      // garde ce que ton backend ne gère pas (pour l’UI)
      degree: _degree,
      lieuResidence: _lieuCtrl.text.trim(),
      dateNaissance: _dob,
    );

    await AuthStorage.updateUser(merged);

    if (!mounted) return;
    Navigator.pop(context, true);
  } on DioException catch (e) {
    final msg = (e.response?.data is Map && (e.response?.data['message'] != null))
        ? e.response?.data['message'].toString()
        : "Erreur lors de la mise à jour.";
    if (!mounted) return;
  } finally {
    if (mounted) setState(() => _saving = false);
  }
}


  Widget _card({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF101F2A),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white12),
      ),
      child: child,
    );
  }

  String _initials(Utilisateur u) {
    final a = (u.prenom.isNotEmpty) ? u.prenom[0] : 'U';
    final b = (u.nom.isNotEmpty) ? u.nom[0] : 'U';
    return (a + b).toUpperCase();
  }

  String _fmt(DateTime d) {
    final dd = d.day.toString().padLeft(2, '0');
    final mm = d.month.toString().padLeft(2, '0');
    final yy = d.year.toString();
    return '$dd/$mm/$yy';
  }
}
