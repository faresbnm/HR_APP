enum CandidatureStatut { ENVOYEE, EN_REVISION, ENTRETIEN, ACCEPTEE, REFUSEE }

class Candidature {
  final String id;
  final String offreId;
  final String candidatId;
  final CandidatureStatut statut;

  // Déjà existant
  final String? cvUrl;
  final String? lmUrl;
  final bool quickApply;

  // Ajouts pour l'écran "Suivi"
  final DateTime appliedAt;         // "APPLIQUÉ LE ..."
  final int stepCurrent;            // Étape x
  final int stepTotal;              // / y
  final String? nextStepLabel;      // "Prochaine étape : ..."
  final String? feedbackMessage;    // Message si refus

  Candidature({
    required this.id,
    required this.offreId,
    required this.candidatId,
    required this.statut,
    this.cvUrl,
    this.lmUrl,
    this.quickApply = false,
    DateTime? appliedAt,
    this.stepCurrent = 1,
    this.stepTotal = 5,
    this.nextStepLabel,
    this.feedbackMessage,
  }) : appliedAt = appliedAt ?? DateTime.now();

  factory Candidature.fromJson(Map<String, dynamic> json) {
    final statutStr = json['statut'];
    final parsedStatut = CandidatureStatut.values.firstWhere(
      (e) => e.toString().split('.').last == statutStr,
      orElse: () => CandidatureStatut.ENVOYEE,
    );

    return Candidature(
      id: json['id'],
      offreId: json['offreId'],
      candidatId: json['candidatId'],
      statut: parsedStatut,
      cvUrl: json['cvUrl'],
      lmUrl: json['lmUrl'],
      quickApply: json['quickApply'] ?? false,
      appliedAt: DateTime.tryParse(json['appliedAt'] ?? '') ?? DateTime.now(),
      stepCurrent: (json['stepCurrent'] ?? 1) as int,
      stepTotal: (json['stepTotal'] ?? 5) as int,
      nextStepLabel: json['nextStepLabel'],
      feedbackMessage: json['feedbackMessage'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'offreId': offreId,
      'candidatId': candidatId,
      'statut': statut.toString().split('.').last,
      'cvUrl': cvUrl,
      'lmUrl': lmUrl,
      'quickApply': quickApply,
      'appliedAt': appliedAt.toIso8601String(),
      'stepCurrent': stepCurrent,
      'stepTotal': stepTotal,
      'nextStepLabel': nextStepLabel,
      'feedbackMessage': feedbackMessage,
    };
  }
}
