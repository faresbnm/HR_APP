import 'offre.dart';

enum CandidatureStatut {
  ENVOYEE,
  QUALIFICATION_INTERNE,
  FIRST_INTERVIEW,
  SECOND_INTERVIEW,
  CONTRACT_PROPOSAL,
  CONTRACT_SIGNED,
  REFUSEE,

  // Compat ancienne app
  EN_REVISION,
  ENTRETIEN,
  ACCEPTEE,
}

CandidatureStatut _parseStatut(dynamic v) {
  final s = (v ?? '').toString().trim();
  for (final e in CandidatureStatut.values) {
    if (e.toString().split('.').last == s) return e;
  }
  return CandidatureStatut.ENVOYEE;
}

DateTime? _parseDate(dynamic v) {
  if (v == null) return null;
  final s = v.toString().trim();
  if (s.isEmpty) return null;
  return DateTime.tryParse(s);
}

int? _parseInt(dynamic v) {
  if (v == null) return null;
  if (v is int) return v;
  return int.tryParse(v.toString());
}

class Candidature {
  final String id;
  final String offreId;
  final String candidatId;
  final CandidatureStatut statut;

  final String? recruteurId;
  final String? intervieweurId;

  final String? userFullName;
  final String? userEmail;
  final String? userPhone;

  final DateTime? datePostulation;
  final int? salairePropose;
  final int? salaireAttendu;
  final String? source;
  final DateTime? dateEntretien;

  final String? cvUrl;
  final String? lmUrl;

  // backend
  final String? cvDocumentId;
  final String? cvName;
  final String? cvDownloadUrl;

  final bool quickApply;
  final DateTime appliedAt;

  final int stepCurrent;
  final int stepTotal;
  final String? nextStepLabel;
  final String? feedbackMessage;
  final String? motivationText;
  final Map<String, String> formAnswers;
  final List<String> additionalDocUrls;

  final String? departement;

  // Optionnel: si backend renvoie l'offre embarquée
  final Offre? offer;

  const Candidature({
    required this.id,
    required this.offreId,
    required this.candidatId,
    required this.statut,
    this.recruteurId,
    this.intervieweurId,
    this.userFullName,
    this.userEmail,
    this.userPhone,
    this.datePostulation,
    this.salairePropose,
    this.salaireAttendu,
    this.source,
    this.dateEntretien,
    this.cvUrl,
    this.lmUrl,
    this.cvDocumentId,
    this.cvName,
    this.cvDownloadUrl,
    this.quickApply = true,
    required this.appliedAt,
    this.stepCurrent = 1,
    this.stepTotal = 6,
    this.nextStepLabel,
    this.feedbackMessage,
    this.motivationText,
    this.formAnswers = const {},
    this.additionalDocUrls = const [],
    this.departement,
    this.offer,
  });

  Candidature copyWith({
    String? id,
    String? offreId,
    String? candidatId,
    CandidatureStatut? statut,
    String? recruteurId,
    String? intervieweurId,
    String? userFullName,
    String? userEmail,
    String? userPhone,
    DateTime? datePostulation,
    int? salairePropose,
    int? salaireAttendu,
    String? source,
    DateTime? dateEntretien,
    String? cvUrl,
    String? lmUrl,
    String? cvDocumentId,
    String? cvName,
    String? cvDownloadUrl,
    bool? quickApply,
    DateTime? appliedAt,
    int? stepCurrent,
    int? stepTotal,
    String? nextStepLabel,
    String? feedbackMessage,
    String? motivationText,
    Map<String, String>? formAnswers,
    List<String>? additionalDocUrls,
    String? departement,
    Offre? offer,
  }) {
    return Candidature(
      id: id ?? this.id,
      offreId: offreId ?? this.offreId,
      candidatId: candidatId ?? this.candidatId,
      statut: statut ?? this.statut,
      recruteurId: recruteurId ?? this.recruteurId,
      intervieweurId: intervieweurId ?? this.intervieweurId,
      userFullName: userFullName ?? this.userFullName,
      userEmail: userEmail ?? this.userEmail,
      userPhone: userPhone ?? this.userPhone,
      datePostulation: datePostulation ?? this.datePostulation,
      salairePropose: salairePropose ?? this.salairePropose,
      salaireAttendu: salaireAttendu ?? this.salaireAttendu,
      source: source ?? this.source,
      dateEntretien: dateEntretien ?? this.dateEntretien,
      cvUrl: cvUrl ?? this.cvUrl,
      lmUrl: lmUrl ?? this.lmUrl,
      cvDocumentId: cvDocumentId ?? this.cvDocumentId,
      cvName: cvName ?? this.cvName,
      cvDownloadUrl: cvDownloadUrl ?? this.cvDownloadUrl,
      quickApply: quickApply ?? this.quickApply,
      appliedAt: appliedAt ?? this.appliedAt,
      stepCurrent: stepCurrent ?? this.stepCurrent,
      stepTotal: stepTotal ?? this.stepTotal,
      nextStepLabel: nextStepLabel ?? this.nextStepLabel,
      feedbackMessage: feedbackMessage ?? this.feedbackMessage,
      motivationText: motivationText ?? this.motivationText,
      formAnswers: formAnswers ?? this.formAnswers,
      additionalDocUrls: additionalDocUrls ?? this.additionalDocUrls,
      departement: departement ?? this.departement,
      offer: offer ?? this.offer,
    );
  }

  /// Backend-ready parser (sans casser l'existant)
  factory Candidature.fromJson(Map<String, dynamic> json) {
    final statut = _parseStatut(json['statut']);

    final appliedAt =
        _parseDate(json['appliedAt']) ??
        _parseDate(json['created_at']) ??
        _parseDate(json['createdAt']) ??
        DateTime.now();

    // optionnel: offre mini incluse
    Offre? offer;
    final o = json['offer'];
    if (o is Map) {
      offer = Offre.fromJson(Map<String, dynamic>.from(o));
    }

    final stepCurrent = _parseInt(json['stepCurrent']) ?? _fallbackStepCurrent(statut);
    final stepTotal = _parseInt(json['stepTotal']) ?? 6;

    final cvDocumentId = json['cvDocumentId']?.toString().trim();
    final cvName = (json['cvName'] ?? '').toString().trim();
    final cvDownloadUrl = (json['cvDownloadUrl'] ?? '').toString().trim();

    final cvUrl = (cvDownloadUrl.isNotEmpty)
        ? cvDownloadUrl
        : (json['cvUrl']?.toString().trim().isNotEmpty == true)
            ? json['cvUrl'].toString().trim()
            : (cvDocumentId != null && cvDocumentId.isNotEmpty)
                ? '/documents/$cvDocumentId/download/'
                : null;

    final motivationText = json['motivationText']?.toString() ??
        json['motivationMessage']?.toString();

    final rawForm = (json['formAnswers'] is Map)
        ? Map<String, dynamic>.from(json['formAnswers'])
        : const <String, dynamic>{};
    final formAnswers = <String, String>{};
    rawForm.forEach((k, v) {
      formAnswers[k] = (v ?? '').toString();
    });

    final rawDocs = (json['additionalDocUrls'] as List?) ?? const [];
    final additionalDocUrls = rawDocs.map((e) => e.toString()).toList();

    return Candidature(
      id: (json['id'] ?? '').toString(),
      offreId: (json['offerId'] ?? json['offreId'] ?? '').toString(),
      candidatId: (json['candidatId'] ?? json['candidateId'] ?? '').toString(),
      statut: statut,

      recruteurId: json['recruteurId']?.toString(),
      intervieweurId: json['intervieweurId']?.toString(),

      userFullName: json['userFullName']?.toString(),
      userEmail: json['userEmail']?.toString(),
      userPhone: json['userPhone']?.toString(),

      datePostulation: _parseDate(json['datePostulation']),
      salairePropose: _parseInt(json['salairePropose']),
      salaireAttendu: _parseInt(json['salaireAttendu']),
      source: json['source']?.toString(),
      dateEntretien: _parseDate(json['dateEntretien']),

      cvUrl: cvUrl,
      lmUrl: json['lmUrl']?.toString(),

      cvDocumentId: (cvDocumentId != null && cvDocumentId.isNotEmpty) ? cvDocumentId : null,
      cvName: cvName.isNotEmpty ? cvName : null,
      cvDownloadUrl: cvDownloadUrl.isNotEmpty ? cvDownloadUrl : null,

      quickApply: json['quickApply'] == true,
      appliedAt: appliedAt,

      stepCurrent: stepCurrent,
      stepTotal: stepTotal,
      nextStepLabel: json['nextStepLabel']?.toString(),
      feedbackMessage: json['feedbackMessage']?.toString(),
      motivationText: motivationText,
      formAnswers: formAnswers,
      additionalDocUrls: additionalDocUrls,

      departement: json['departement']?.toString(),
      offer: offer,
    );
  }

  /// Normalise les anciens statuts vers les nouveaux (compat)
  CandidatureStatut normalizedStage() {
    switch (statut) {
      case CandidatureStatut.EN_REVISION:
        return CandidatureStatut.QUALIFICATION_INTERNE;
      case CandidatureStatut.ENTRETIEN:
        return CandidatureStatut.FIRST_INTERVIEW;
      case CandidatureStatut.ACCEPTEE:
        return CandidatureStatut.CONTRACT_SIGNED;

      case CandidatureStatut.ENVOYEE:
      case CandidatureStatut.QUALIFICATION_INTERNE:
      case CandidatureStatut.FIRST_INTERVIEW:
      case CandidatureStatut.SECOND_INTERVIEW:
      case CandidatureStatut.CONTRACT_PROPOSAL:
      case CandidatureStatut.CONTRACT_SIGNED:
      case CandidatureStatut.REFUSEE:
        return statut;
    }
  }

  // ---------------------------
  // Helpers UI / Logique écran
  // ---------------------------

  int get stageOrder {
    switch (normalizedStage()) {
      case CandidatureStatut.ENVOYEE:
        return 1;
      case CandidatureStatut.QUALIFICATION_INTERNE:
        return 2;
      case CandidatureStatut.FIRST_INTERVIEW:
        return 3;
      case CandidatureStatut.SECOND_INTERVIEW:
        return 4;
      case CandidatureStatut.CONTRACT_PROPOSAL:
        return 5;
      case CandidatureStatut.CONTRACT_SIGNED:
        return 6;
      case CandidatureStatut.REFUSEE:
        return 99;
      case CandidatureStatut.EN_REVISION:
      case CandidatureStatut.ENTRETIEN:
      case CandidatureStatut.ACCEPTEE:
        return 0;
    }
  }

  bool get isFinal =>
      normalizedStage() == CandidatureStatut.CONTRACT_SIGNED ||
      normalizedStage() == CandidatureStatut.REFUSEE;

  bool get showInterviewSection =>
      normalizedStage() == CandidatureStatut.FIRST_INTERVIEW ||
      normalizedStage() == CandidatureStatut.SECOND_INTERVIEW ||
      normalizedStage() == CandidatureStatut.CONTRACT_PROPOSAL ||
      normalizedStage() == CandidatureStatut.CONTRACT_SIGNED;

  bool get showFinanceSection =>
      normalizedStage() == CandidatureStatut.CONTRACT_PROPOSAL ||
      normalizedStage() == CandidatureStatut.CONTRACT_SIGNED;

  bool get showContractButton => showFinanceSection;

  bool get canManageInterview =>
      normalizedStage() == CandidatureStatut.FIRST_INTERVIEW ||
      normalizedStage() == CandidatureStatut.SECOND_INTERVIEW;

  bool get isQualification => normalizedStage() == CandidatureStatut.QUALIFICATION_INTERNE;

  static int _fallbackStepCurrent(CandidatureStatut s) {
    switch (s) {
      case CandidatureStatut.ENVOYEE:
        return 1;
      case CandidatureStatut.QUALIFICATION_INTERNE:
        return 2;
      case CandidatureStatut.FIRST_INTERVIEW:
        return 3;
      case CandidatureStatut.SECOND_INTERVIEW:
        return 4;
      case CandidatureStatut.CONTRACT_PROPOSAL:
        return 5;
      case CandidatureStatut.CONTRACT_SIGNED:
      case CandidatureStatut.REFUSEE:
        return 6;
      case CandidatureStatut.EN_REVISION:
      case CandidatureStatut.ENTRETIEN:
      case CandidatureStatut.ACCEPTEE:
        return 1;
    }
  }
}
