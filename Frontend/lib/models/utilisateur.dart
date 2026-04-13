import 'dart:convert';
import 'dart:typed_data';

enum UserRole { CANDIDAT, EMPLOYE, MANAGER, ADMIN }

// Champs existants
enum Gender { M, F }
enum SituationFamiliale { CELIBATAIRE, MARIE, DIVORCE, VEUF, AUTRE }

// Nouveau: diplôme / niveau d'étude
enum Degree { BAC, LICENCE, MASTER, DOCTORAT, AUTRE }

class ProfileDocument {
  final String id;
  final String name;
  final DateTime updatedAt;

  final Uint8List bytes; // vide tant qu'on n'a pas download
  final String? mimeType;
  final String? url;

  // backend
  final String kind; // 'cv' | 'document'
  final int size;
  final String? ownerId;

  ProfileDocument({
    required this.id,
    required this.name,
    required this.updatedAt,
    required this.bytes,
    this.mimeType,
    this.url,
    this.kind = 'document',
    this.size = 0,
    this.ownerId,
  });

  ProfileDocument copyWith({
    String? id,
    String? name,
    DateTime? updatedAt,
    Uint8List? bytes,
    String? mimeType,
    String? url,
    String? kind,
    int? size,
    String? ownerId,
  }) {
    return ProfileDocument(
      id: id ?? this.id,
      name: name ?? this.name,
      updatedAt: updatedAt ?? this.updatedAt,
      bytes: bytes ?? this.bytes,
      mimeType: mimeType ?? this.mimeType,
      url: url ?? this.url,
      kind: kind ?? this.kind,
      size: size ?? this.size,
      ownerId: ownerId ?? this.ownerId,
    );
  }

  factory ProfileDocument.fromJson(Map<String, dynamic> json) {
    // Support ancien mock (bytesBase64) + nouveau backend (sans bytes)
    final b64 = (json['bytesBase64'] as String?) ?? '';
    final updatedRaw = (json['updatedAt'] ?? json['updated_at'] ?? '').toString();

    return ProfileDocument(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? json['original_name'] ?? '').toString(),
      updatedAt: DateTime.tryParse(updatedRaw) ?? DateTime.now(),
      bytes: b64.isEmpty ? Uint8List(0) : base64Decode(b64),
      mimeType: (json['mime_type'] ?? json['mimeType'])?.toString(),
      url: json['url']?.toString(),
      kind: (json['kind'] ?? 'document').toString(),
      size: int.tryParse((json['size'] ?? 0).toString()) ?? 0,
      ownerId: json['owner']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'updatedAt': updatedAt.toIso8601String(),
      'bytesBase64': base64Encode(bytes),
      'mimeType': mimeType,
      'url': url,
      'kind': kind,
      'size': size,
      'owner': ownerId,
    };
  }
}

class Utilisateur {
  final String id;
  final String nom;
  final String prenom;
  final String email;
  final UserRole role;
  final int age;

  // Champs existants optionnels
  final String? telephone;

  // On garde jobTitle pour compatibilité (ex: employé/manager),
  // mais on ne l'affiche plus côté candidat.
  final String? jobTitle;

  final Uint8List? avatarBytes;

  // Champs candidat
  final Gender? gender;
  final SituationFamiliale? situationFamiliale;
  final bool childrend;
  final int? nmbrChildren;

  // Nouveau champ
  final Degree? degree;

  // Ajouts
  final String? lieuResidence;
  final DateTime? dateNaissance;

  final List<ProfileDocument> documents;
  final List<String> experiences;
  final bool isActive;
  final String? departmentId;


  Utilisateur({
    required this.id,
    required this.nom,
    required this.prenom,
    required this.email,
    required this.role,
    required this.age,
    this.telephone,
    this.jobTitle,
    this.avatarBytes,
    this.gender,
    this.situationFamiliale,
    this.childrend = false,
    this.nmbrChildren,
    this.degree,
    this.lieuResidence,
    this.dateNaissance,
    this.isActive = true,
    this.departmentId,
    List<ProfileDocument>? documents,
    List<String>? experiences,
  })  : documents = documents ?? const [],
        experiences = experiences ?? const [];



  Utilisateur copyWith({
    String? id,
    String? nom,
    String? prenom,
    String? email,
    UserRole? role,
    int? age,
    String? telephone,
    String? jobTitle,
    Uint8List? avatarBytes,
    Gender? gender,
    SituationFamiliale? situationFamiliale,
    bool? childrend,
    int? nmbrChildren,
    Degree? degree,
    String? lieuResidence,
    DateTime? dateNaissance,
    List<ProfileDocument>? documents,
    List<String>? experiences,
    bool? isActive,
    String? departmentId,

  }) {
    // Règle: si childrend=false => nmbrChildren doit être null
    final nextChild = childrend ?? this.childrend;
    final nextNmbr = nextChild ? (nmbrChildren ?? this.nmbrChildren) : null;

    return Utilisateur(
      id: id ?? this.id,
      nom: nom ?? this.nom,
      prenom: prenom ?? this.prenom,
      email: email ?? this.email,
      role: role ?? this.role,
      age: age ?? this.age,
      telephone: telephone ?? this.telephone,
      jobTitle: jobTitle ?? this.jobTitle,
      avatarBytes: avatarBytes ?? this.avatarBytes,
      gender: gender ?? this.gender,
      situationFamiliale: situationFamiliale ?? this.situationFamiliale,
      childrend: nextChild,
      nmbrChildren: nextNmbr,
      degree: degree ?? this.degree,
      lieuResidence: lieuResidence ?? this.lieuResidence,
      dateNaissance: dateNaissance ?? this.dateNaissance,
      documents: documents ?? this.documents,
      experiences: experiences ?? this.experiences,
      isActive: isActive ?? this.isActive,
      departmentId: departmentId ?? this.departmentId,

    );
  }

factory Utilisateur.fromJson(Map<String, dynamic> json) {
  int _asInt(dynamic v, {int fallback = 0}) {
    if (v == null) return fallback;
    if (v is int) return v;
    if (v is double) return v.toInt();
    return int.tryParse(v.toString()) ?? fallback;
  }

  bool _asBool(dynamic v, {bool fallback = false}) {
    if (v == null) return fallback;
    if (v is bool) return v;
    final s = v.toString().trim().toLowerCase();
    if (s == 'true' || s == '1') return true;
    if (s == 'false' || s == '0') return false;
    return fallback;
  }

  final isActive = _asBool(json['is_active'], fallback: true);
  final depRaw = json['department'];
  final departmentId = depRaw == null ? null : depRaw.toString();


  // -------- role (backend: admin/manager/employee/candidate)
  final roleRaw = (json['role'] ?? '').toString().trim().toLowerCase();
  final UserRole role;
  switch (roleRaw) {
    case 'admin':
      role = UserRole.ADMIN;
      break;
    case 'manager':
      role = UserRole.MANAGER;
      break;
    case 'employee':
      role = UserRole.EMPLOYE;
      break;
    case 'candidate':
      role = UserRole.CANDIDAT;
      break;
    default:
      role = UserRole.CANDIDAT;
  }

  // -------- gender (backend: "M" / "F")
  final genderRaw = (json['gender'] ?? '').toString().trim().toUpperCase();
  Gender? gender;
  if (genderRaw.isNotEmpty) {
    gender = (genderRaw == 'F') ? Gender.F : Gender.M;
  }

  // -------- situation familial (backend key: situation_familial = "single")
  final situationRaw = (json['situationFamiliale'] ?? json['situation_familial'])
          ?.toString()
          .trim()
          .toLowerCase() ??
      '';
  SituationFamiliale? situation;
  if (situationRaw.isNotEmpty) {
    switch (situationRaw) {
      case 'single':
      case 'celibataire':
      case 'célibataire':
        situation = SituationFamiliale.CELIBATAIRE;
        break;
      case 'married':
      case 'marie':
      case 'marié':
      case 'mariée':
        situation = SituationFamiliale.MARIE;
        break;
      case 'divorced':
      case 'divorce':
      case 'divorcé':
      case 'divorcée':
        situation = SituationFamiliale.DIVORCE;
        break;
      case 'widowed':
      case 'veuf':
      case 'veuve':
        situation = SituationFamiliale.VEUF;
        break;
      default:
        situation = SituationFamiliale.AUTRE;
    }
  }

  // -------- children + nbr_children (backend keys: children / nbr_children)
  final child = _asBool(json['childrend'] ?? json['children'], fallback: false);
  final nbr = json['nmbrChildren'] ?? json['nbr_children'];
  final nbrParsed = (nbr == null) ? null : _asInt(nbr, fallback: 0);

  // -------- optional fields (not always returned by /me)
  final avatarB64 = (json['avatarBase64'] ?? json['avatar_base64'])?.toString();
  final Uint8List? avatarBytes =
      (avatarB64 == null || avatarB64.trim().isEmpty) ? null : base64Decode(avatarB64);

  final dobStr = (json['dateNaissance'] ?? json['date_naissance'])?.toString().trim();
  final dob = (dobStr == null || dobStr.isEmpty) ? null : DateTime.tryParse(dobStr);

  final docsJson = (json['documents'] as List?) ?? const [];
  final expJson = (json['experiences'] as List?) ?? const [];

  return Utilisateur(
    id: (json['id'] ?? '').toString(),
    nom: (json['nom'] ?? '').toString(),
    prenom: (json['prenom'] ?? '').toString(),
    email: (json['email'] ?? '').toString(),
    role: role,
    age: _asInt(json['age'], fallback: 0),
    telephone: json['telephone']?.toString(),
    jobTitle: (json['jobTitle'] ?? json['job_title'])?.toString(),
    avatarBytes: avatarBytes,
    gender: gender,
    situationFamiliale: situation,
    childrend: child,
    nmbrChildren: child ? nbrParsed : null,
    degree: null, // not present in /me response you sent
    lieuResidence: (json['lieuResidence'] ?? json['lieu_residence'])?.toString().trim(),
    dateNaissance: dob,
    documents: docsJson
        .map((e) => ProfileDocument.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList(),
    experiences: expJson.map((e) => e.toString()).toList(),
    isActive: isActive,
    departmentId: departmentId,

  );
}


  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'nom': nom,
      'prenom': prenom,
      'email': email,
      'role': role.toString().split('.').last,
      'age': age,
      'telephone': telephone,
      'jobTitle': jobTitle,
      'avatarBase64': avatarBytes == null ? '' : base64Encode(avatarBytes!),
      'gender': gender == null ? '' : gender.toString().split('.').last,
      'situationFamiliale': situationFamiliale == null ? '' : situationFamiliale.toString().split('.').last,
      'childrend': childrend,
      'nmbrChildren': childrend ? (nmbrChildren ?? 0) : null,
      'degree': degree == null ? '' : degree.toString().split('.').last,
      'lieuResidence': lieuResidence ?? '',
      'dateNaissance': dateNaissance == null ? '' : dateNaissance!.toIso8601String(),
      'documents': documents.map((d) => d.toJson()).toList(),
      'experiences': experiences,
    };
  }
}
