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

  /// Bytes du fichier (marche sur web + mobile).
  final Uint8List bytes;

  /// Optionnel: type mime si tu veux (pdf/docx…)
  final String? mimeType;

  /// Optionnel: si un jour tu as un backend
  final String? url;

  ProfileDocument({
    required this.id,
    required this.name,
    required this.updatedAt,
    required this.bytes,
    this.mimeType,
    this.url,
  });

  ProfileDocument copyWith({
    String? id,
    String? name,
    DateTime? updatedAt,
    Uint8List? bytes,
    String? mimeType,
    String? url,
  }) {
    return ProfileDocument(
      id: id ?? this.id,
      name: name ?? this.name,
      updatedAt: updatedAt ?? this.updatedAt,
      bytes: bytes ?? this.bytes,
      mimeType: mimeType ?? this.mimeType,
      url: url ?? this.url,
    );
  }

  factory ProfileDocument.fromJson(Map<String, dynamic> json) {
    final b64 = (json['bytesBase64'] as String?) ?? '';
    return ProfileDocument(
      id: json['id'] as String,
      name: json['name'] as String,
      updatedAt: DateTime.tryParse(json['updatedAt'] ?? '') ?? DateTime.now(),
      bytes: b64.isEmpty ? Uint8List(0) : base64Decode(b64),
      mimeType: json['mimeType'] as String?,
      url: json['url'] as String?,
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

  final List<ProfileDocument> documents;
  final List<String> experiences;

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
    List<ProfileDocument>? documents,
    List<String>? experiences,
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
      documents: documents ?? this.documents,
      experiences: experiences ?? this.experiences,
    );
  }

  factory Utilisateur.fromJson(Map<String, dynamic> json) {
    final roleStr = json['role'];
    final docsJson = (json['documents'] as List?) ?? const [];
    final expJson = (json['experiences'] as List?) ?? const [];
    final avatarB64 = json['avatarBase64'] as String?;

    final genderStr = (json['gender'] as String?)?.trim();
    final situationStr = (json['situationFamiliale'] as String?)?.trim();
    final degreeStr = (json['degree'] as String?)?.trim();

    Gender? gender;
    if (genderStr != null && genderStr.isNotEmpty) {
      gender = Gender.values.firstWhere(
        (e) => e.toString().split('.').last == genderStr,
        orElse: () => Gender.M,
      );
    }

    SituationFamiliale? situation;
    if (situationStr != null && situationStr.isNotEmpty) {
      situation = SituationFamiliale.values.firstWhere(
        (e) => e.toString().split('.').last == situationStr,
        orElse: () => SituationFamiliale.AUTRE,
      );
    }

    Degree? degree;
    if (degreeStr != null && degreeStr.isNotEmpty) {
      degree = Degree.values.firstWhere(
        (e) => e.toString().split('.').last == degreeStr,
        orElse: () => Degree.AUTRE,
      );
    }

    final child = (json['childrend'] as bool?) ?? false;
    final nmbr = json['nmbrChildren'];
    final nmbrParsed = (nmbr is int) ? nmbr : (nmbr is String ? int.tryParse(nmbr) : null);

    return Utilisateur(
      id: json['id'],
      nom: json['nom'],
      prenom: json['prenom'],
      email: json['email'],
      role: UserRole.values.firstWhere(
        (e) => e.toString().split('.').last == roleStr,
        orElse: () => UserRole.CANDIDAT,
      ),
      age: json['age'] ?? 0,
      telephone: json['telephone'] as String?,
      jobTitle: json['jobTitle'] as String?,
      avatarBytes: (avatarB64 == null || avatarB64.isEmpty) ? null : base64Decode(avatarB64),
      gender: gender,
      situationFamiliale: situation,
      childrend: child,
      nmbrChildren: child ? nmbrParsed : null,
      degree: degree,
      documents: docsJson.map((e) => ProfileDocument.fromJson(Map<String, dynamic>.from(e))).toList(),
      experiences: expJson.map((e) => e.toString()).toList(),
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
      'documents': documents.map((d) => d.toJson()).toList(),
      'experiences': experiences,
    };
  }
}
