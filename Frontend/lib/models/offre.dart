// models/offre.dart

enum ModeTravail { REMOTE, PRESENTIEL, HYBRIDE }
enum OffreStatut { BROUILLON, PUBLIEE, CLOTUREE, ARCHIVEE }

enum TypeContrat { CDI, CDD, STAGE, FREELANCE }
enum TempsTravail { TEMPS_PLEIN, TEMPS_PARTIEL }

class Offre {
  final String id;

  // Public (candidat)
  final String titre;
  final String description;
  final String entreprise;
  final String lieu;
  final ModeTravail modeTravail;
  final List<String> competences;
  final OffreStatut statut;
  final String categorie;
  final TypeContrat typeContrat;
  final TempsTravail tempsTravail;
  final int salaireMinK;
  final int salaireMaxK;
  final DateTime datePublication;

  // Admin/Manager: nombre de candidatures pour cette offre
  final int candidaturesCount;

  // Interne (admin/manager)
  final String? department; // ex: "IT", "RH"
  final int? departmentId; // pk backend (utile pour filtres)

  final String? recruiter; // libellé (nom/email)
  final String? recruiterId; // id backend (utile pour filtres)

  final List<String> interviewers; // ex: ["manager@test.com"]
  final String? companySize; // ex: "50-200" / "200-500"
  final int? openings; // nb de postes ouverts
  final String? internalNotes; // notes internes

  Offre({
    required this.id,
    required this.titre,
    required this.description,
    required this.lieu,
    required this.modeTravail,
    required this.competences,
    required this.statut,
    this.entreprise = 'Digiwevs',
    this.categorie = 'Tech',
    this.typeContrat = TypeContrat.CDI,
    this.tempsTravail = TempsTravail.TEMPS_PLEIN,
    this.salaireMinK = 40,
    this.salaireMaxK = 60,
    DateTime? datePublication,

    this.candidaturesCount = 0,

    // internes
    this.department,
    this.departmentId,
    this.recruiter,
    this.recruiterId,
    List<String>? interviewers,
    this.companySize,
    this.openings,
    this.internalNotes,
  })  : datePublication = datePublication ?? DateTime.now(),
        interviewers = interviewers ?? const [];

  Offre copyWith({
    String? id,
    String? titre,
    String? description,
    String? entreprise,
    String? lieu,
    ModeTravail? modeTravail,
    List<String>? competences,
    OffreStatut? statut,
    String? categorie,
    TypeContrat? typeContrat,
    TempsTravail? tempsTravail,
    int? salaireMinK,
    int? salaireMaxK,
    DateTime? datePublication,

    int? candidaturesCount,

    // internes
    String? department,
    int? departmentId,
    String? recruiter,
    String? recruiterId,
    List<String>? interviewers,
    String? companySize,
    int? openings,
    String? internalNotes,
  }) {
    return Offre(
      id: id ?? this.id,
      titre: titre ?? this.titre,
      description: description ?? this.description,
      entreprise: entreprise ?? this.entreprise,
      lieu: lieu ?? this.lieu,
      modeTravail: modeTravail ?? this.modeTravail,
      competences: competences ?? this.competences,
      statut: statut ?? this.statut,
      categorie: categorie ?? this.categorie,
      typeContrat: typeContrat ?? this.typeContrat,
      tempsTravail: tempsTravail ?? this.tempsTravail,
      salaireMinK: salaireMinK ?? this.salaireMinK,
      salaireMaxK: salaireMaxK ?? this.salaireMaxK,
      datePublication: datePublication ?? this.datePublication,

      candidaturesCount: candidaturesCount ?? this.candidaturesCount,

      department: department ?? this.department,
      departmentId: departmentId ?? this.departmentId,
      recruiter: recruiter ?? this.recruiter,
      recruiterId: recruiterId ?? this.recruiterId,
      interviewers: interviewers ?? this.interviewers,
      companySize: companySize ?? this.companySize,
      openings: openings ?? this.openings,
      internalNotes: internalNotes ?? this.internalNotes,
    );
  }

  static String _enumStr(Object e) => e.toString().split('.').last;

  static ModeTravail _parseMode(dynamic v) {
    final s = (v ?? 'HYBRIDE').toString();
    return ModeTravail.values.firstWhere(
      (e) => _enumStr(e) == s,
      orElse: () => ModeTravail.HYBRIDE,
    );
  }

  static OffreStatut _parseStatut(dynamic v) {
    final s = (v ?? 'PUBLIEE').toString();
    return OffreStatut.values.firstWhere(
      (e) => _enumStr(e) == s,
      orElse: () => OffreStatut.PUBLIEE,
    );
  }

  static TypeContrat _parseContrat(dynamic v) {
    final s = (v ?? 'CDI').toString();
    return TypeContrat.values.firstWhere(
      (e) => _enumStr(e) == s,
      orElse: () => TypeContrat.CDI,
    );
  }

  static TempsTravail _parseTemps(dynamic v) {
    final s = (v ?? 'TEMPS_PLEIN').toString();
    return TempsTravail.values.firstWhere(
      (e) => _enumStr(e) == s,
      orElse: () => TempsTravail.TEMPS_PLEIN,
    );
  }

  static int _parseInt(dynamic v, {int fallback = 0}) {
    if (v is int) return v;
    if (v is double) return v.toInt();
    if (v is String) return int.tryParse(v.trim()) ?? fallback;
    return fallback;
  }

  static int? _parseNullableInt(dynamic v) {
    if (v == null) return null;
    if (v is int) return v;
    if (v is double) return v.toInt();
    return int.tryParse(v.toString().trim());
  }

  factory Offre.fromJson(Map<String, dynamic> json) {
    final inter = (json['interviewers'] as List?) ?? const [];
    final openingsRaw = json['openings'];

    final candCountRaw = json['candidaturesCount'];

    return Offre(
      id: (json['id'] ?? '').toString(),
      titre: (json['titre'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      entreprise: (json['entreprise'] ?? 'Digiwevs').toString(),
      lieu: (json['lieu'] ?? '').toString(),
      modeTravail: _parseMode(json['modeTravail']),
      competences: List<String>.from((json['competences'] as List?) ?? const <String>[]),
      statut: _parseStatut(json['statut']),
      categorie: (json['categorie'] ?? 'Tech').toString(),
      typeContrat: _parseContrat(json['typeContrat']),
      tempsTravail: _parseTemps(json['tempsTravail']),
      salaireMinK: _parseInt(json['salaireMinK'], fallback: 40),
      salaireMaxK: _parseInt(json['salaireMaxK'], fallback: 60),
      datePublication: DateTime.tryParse((json['datePublication'] ?? '').toString()) ?? DateTime.now(),

      candidaturesCount: _parseInt(candCountRaw, fallback: 0),

      // internes
      department: json['department']?.toString(),
      departmentId: _parseNullableInt(json['departmentId']),
      recruiter: json['recruiter']?.toString(),
      recruiterId: json['recruiterId']?.toString(),
      interviewers: inter.map((e) => e.toString()).toList(),
      companySize: json['companySize']?.toString(),
      openings: (openingsRaw == null) ? null : _parseInt(openingsRaw, fallback: 0),
      internalNotes: json['internalNotes']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'titre': titre,
      'description': description,
      'entreprise': entreprise,
      'lieu': lieu,
      'modeTravail': _enumStr(modeTravail),
      'competences': competences,
      'statut': _enumStr(statut),
      'categorie': categorie,
      'typeContrat': _enumStr(typeContrat),
      'tempsTravail': _enumStr(tempsTravail),
      'salaireMinK': salaireMinK,
      'salaireMaxK': salaireMaxK,
      'datePublication': datePublication.toIso8601String(),

      'candidaturesCount': candidaturesCount,

      // internes
      'department': department,
      'departmentId': departmentId,
      'recruiter': recruiter,
      'recruiterId': recruiterId,
      'interviewers': interviewers,
      'companySize': companySize,
      'openings': openings,
      'internalNotes': internalNotes,
    };
  }
}
