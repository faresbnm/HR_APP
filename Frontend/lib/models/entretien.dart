// lib/models/entretien.dart

enum EntretienMode { VISIO, PRESENTIEL, TELEPHONE }

/// Nouveau: A_PLANIFIER pour "invitation envoyée mais pas encore bookée"
enum EntretienStatut { A_PLANIFIER, PLANIFIE, TERMINE, ANNULE }

/// Créneau interne (modèle "propre")
class EntretienCreneau {
  final DateTime debut;
  final DateTime fin;

  const EntretienCreneau({required this.debut, required this.fin});

  factory EntretienCreneau.fromJson(Map<String, dynamic> json) {
    return EntretienCreneau(
      debut: DateTime.parse(json['debut'] as String),
      fin: DateTime.parse(json['fin'] as String),
    );
  }

  Map<String, dynamic> toJson() => {
    'debut': debut.toIso8601String(),
    'fin': fin.toIso8601String(),
  };
}

/// Compat: tes écrans utilisent `TimeSlot(debut:..., fin:...)`
class TimeSlot {
  final DateTime debut;
  final DateTime fin;

  const TimeSlot({required this.debut, required this.fin});

  EntretienCreneau toCreneau() => EntretienCreneau(debut: debut, fin: fin);

  factory TimeSlot.fromCreneau(EntretienCreneau c) =>
      TimeSlot(debut: c.debut, fin: c.fin);
}

class Entretien {
  final String id;
  final String candidatureId;

  final DateTime debut;
  final DateTime fin;

  final EntretienMode mode;
  final String lienOuLieu;
  final EntretienStatut statut;

  // Ajouts (compat écrans interviews)
  final List<String> interviewerIds;
  final String messageInvitation;
  final List<EntretienCreneau> creneauxProposes;

  final String? notesInterviewer;
  final String? motifAnnulation;

  final double? scoreSoft;
  final double? scoreTech;
  final double? scoreCulture;

  Entretien({
    required this.id,
    required this.candidatureId,
    required this.debut,
    required this.fin,
    required this.mode,
    required this.lienOuLieu,
    required this.statut,
    List<String>? interviewerIds,
    String? messageInvitation,
    List<EntretienCreneau>? creneauxProposes,
    this.notesInterviewer,
    this.motifAnnulation,
    this.scoreSoft,
    this.scoreTech,
    this.scoreCulture,
  }) : interviewerIds = interviewerIds ?? const [],
       messageInvitation = messageInvitation ?? '',
       creneauxProposes = creneauxProposes ?? const [];

  Entretien copyWith({
    String? id,
    String? candidatureId,
    DateTime? debut,
    DateTime? fin,
    EntretienMode? mode,
    String? lienOuLieu,
    EntretienStatut? statut,
    List<String>? interviewerIds,
    String? messageInvitation,
    List<EntretienCreneau>? creneauxProposes,
    String? notesInterviewer,
    String? motifAnnulation,
    double? scoreSoft,
    double? scoreTech,
    double? scoreCulture,
  }) {
    return Entretien(
      id: id ?? this.id,
      candidatureId: candidatureId ?? this.candidatureId,
      debut: debut ?? this.debut,
      fin: fin ?? this.fin,
      mode: mode ?? this.mode,
      lienOuLieu: lienOuLieu ?? this.lienOuLieu,
      statut: statut ?? this.statut,
      interviewerIds: interviewerIds ?? this.interviewerIds,
      messageInvitation: messageInvitation ?? this.messageInvitation,
      creneauxProposes: creneauxProposes ?? this.creneauxProposes,
      notesInterviewer: notesInterviewer ?? this.notesInterviewer,
      motifAnnulation: motifAnnulation ?? this.motifAnnulation,
      scoreSoft: scoreSoft ?? this.scoreSoft,
      scoreTech: scoreTech ?? this.scoreTech,
      scoreCulture: scoreCulture ?? this.scoreCulture,
    );
  }

  static EntretienMode _parseMode(String? v) {
    final s = (v ?? '').trim();
    for (final e in EntretienMode.values) {
      if (e.toString().split('.').last == s) return e;
    }
    return EntretienMode.VISIO;
  }

  static EntretienStatut _parseStatut(String? v) {
    final s = (v ?? '').trim();
    for (final e in EntretienStatut.values) {
      if (e.toString().split('.').last == s) return e;
    }
    return EntretienStatut.PLANIFIE;
  }

  static double? _toDouble(dynamic v) {
    if (v == null) return null;
    if (v is double) return v;
    if (v is int) return v.toDouble();
    if (v is String) return double.tryParse(v);
    return null;
  }

  static String _asString(dynamic v, {String fallback = ''}) {
    if (v == null) return fallback;
    final s = v.toString().trim();
    return s.isEmpty ? fallback : s;
  }

  static DateTime _asDate(dynamic v, {DateTime? fallback}) {
    if (v is DateTime) return v;
    if (v != null) {
      final parsed = DateTime.tryParse(v.toString());
      if (parsed != null) return parsed;
    }
    return fallback ?? DateTime.now();
  }

  factory Entretien.fromJson(Map<String, dynamic> json) {
    final ids =
        (json['interviewerIds'] as List?)?.map((e) => e.toString()).toList() ??
        const [];
    final slotsJson = (json['creneauxProposes'] as List?) ?? const [];

    return Entretien(
      id: _asString(json['id'], fallback: ''),
      candidatureId: _asString(json['candidatureId'], fallback: ''),
      debut: _asDate(json['debut']),
      fin: _asDate(
        json['fin'],
        fallback: _asDate(json['debut']).add(const Duration(hours: 1)),
      ),
      mode: _parseMode(json['mode'] as String?),
      lienOuLieu: (json['lienOuLieu'] as String?) ?? '',
      statut: _parseStatut(json['statut'] as String?),
      interviewerIds: ids,
      messageInvitation: (json['messageInvitation'] as String?) ?? '',
      creneauxProposes: slotsJson
          .map((e) => EntretienCreneau.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      notesInterviewer: json['notesInterviewer'] as String?,
      motifAnnulation: json['motifAnnulation'] as String?,
      scoreSoft: _toDouble(json['scoreSoft']),
      scoreTech: _toDouble(json['scoreTech']),
      scoreCulture: _toDouble(json['scoreCulture']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'candidatureId': candidatureId,
      'debut': debut.toIso8601String(),
      'fin': fin.toIso8601String(),
      'mode': mode.toString().split('.').last,
      'lienOuLieu': lienOuLieu,
      'statut': statut.toString().split('.').last,
      'interviewerIds': interviewerIds,
      'messageInvitation': messageInvitation,
      'creneauxProposes': creneauxProposes.map((c) => c.toJson()).toList(),
      'notesInterviewer': notesInterviewer,
      'motifAnnulation': motifAnnulation,
      'scoreSoft': scoreSoft,
      'scoreTech': scoreTech,
      'scoreCulture': scoreCulture,
    };
  }
}
