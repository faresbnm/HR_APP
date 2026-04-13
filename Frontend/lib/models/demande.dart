enum DemandeType {
  CONGE,
  NOTE_FRAIS,
  GENERAL,
  REPLANIFICATION_ENTRETIEN,
  ACCES_COMPTE_EMPLOYE,
  CANDIDATURE,
  CONTRAT,
  AUTRE,
}

enum DemandeStatut { EN_ATTENTE, APPROUVEE, REJETEE, CORRECTION_DEMANDEE }

enum DemandePriorite { BASSE, NORMALE, HAUTE }

class DemandePieceJointe {
  final String name;
  final String? url;
  final String? localPath;
  final String? documentId;

  const DemandePieceJointe({
    required this.name,
    this.url,
    this.localPath,
    this.documentId,
  });

  factory DemandePieceJointe.fromJson(Map<String, dynamic> json) {
    return DemandePieceJointe(
      name: (json["name"] ?? "").toString(),
      url: json["url"]?.toString(),
      localPath: json["localPath"]?.toString(),
      documentId: json["documentId"]?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
    "name": name,
    "url": url,
    "localPath": localPath,
    "documentId": documentId,
  };
}

class DemandeHistoriqueItem {
  final String titre;
  final DateTime date;
  final String? details;

  const DemandeHistoriqueItem({
    required this.titre,
    required this.date,
    this.details,
  });

  factory DemandeHistoriqueItem.fromJson(Map<String, dynamic> json) {
    return DemandeHistoriqueItem(
      titre: (json["titre"] ?? "").toString(),
      date:
          DateTime.tryParse((json["date"] ?? "").toString()) ??
          DateTime.fromMillisecondsSinceEpoch(0),
      details: json["details"]?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
    "titre": titre,
    "date": date.toIso8601String(),
    "details": details,
  };
}

class Demande {
  final String id;
  final DemandeType type;
  DemandeStatut statut;
  DemandePriorite priorite;
  final String requesterUserId;
  final DateTime? dateDebut;
  final DateTime? dateFin;
  final String titre;
  final String description;
  final List<DemandePieceJointe> piecesJointes;
  final List<DemandeHistoriqueItem> historique;
  String? managerComment;

  Demande({
    required this.id,
    required this.type,
    required this.statut,
    required this.priorite,
    required this.requesterUserId,
    required this.titre,
    required this.description,
    this.dateDebut,
    this.dateFin,
    this.piecesJointes = const [],
    this.historique = const [],
    this.managerComment,
  });

  static DemandeType _parseType(dynamic value) {
    final raw = (value ?? "").toString().toUpperCase();
    return DemandeType.values.firstWhere(
      (e) => e.name.toUpperCase() == raw,
      orElse: () => DemandeType.GENERAL,
    );
  }

  static DemandeStatut _parseStatut(dynamic value) {
    final raw = (value ?? "").toString().toUpperCase();
    return DemandeStatut.values.firstWhere(
      (e) => e.name.toUpperCase() == raw,
      orElse: () => DemandeStatut.EN_ATTENTE,
    );
  }

  static DemandePriorite _parsePriorite(dynamic value) {
    final raw = (value ?? "").toString().toUpperCase();
    return DemandePriorite.values.firstWhere(
      (e) => e.name.toUpperCase() == raw,
      orElse: () => DemandePriorite.NORMALE,
    );
  }

  factory Demande.fromJson(Map<String, dynamic> json) {
    final rawPieces = json["piecesJointes"];
    final rawHistorique = json["historique"];
    return Demande(
      id: (json["id"] ?? "").toString(),
      type: _parseType(json["type"]),
      statut: _parseStatut(json["statut"]),
      priorite: _parsePriorite(json["priorite"]),
      requesterUserId: (json["requesterUserId"] ?? "").toString(),
      titre: (json["titre"] ?? "").toString(),
      description: (json["description"] ?? "").toString(),
      dateDebut: json["dateDebut"] != null
          ? DateTime.tryParse(json["dateDebut"].toString())
          : null,
      dateFin: json["dateFin"] != null
          ? DateTime.tryParse(json["dateFin"].toString())
          : null,
      piecesJointes: rawPieces is List
          ? rawPieces
                .whereType<Map>()
                .map(
                  (e) =>
                      DemandePieceJointe.fromJson(Map<String, dynamic>.from(e)),
                )
                .toList()
          : const [],
      historique: rawHistorique is List
          ? rawHistorique
                .whereType<Map>()
                .map(
                  (e) => DemandeHistoriqueItem.fromJson(
                    Map<String, dynamic>.from(e),
                  ),
                )
                .toList()
          : const [],
      managerComment: json["managerComment"]?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
    "id": id,
    "type": type.name,
    "statut": statut.name,
    "priorite": priorite.name,
    "requesterUserId": requesterUserId,
    "dateDebut": dateDebut?.toIso8601String(),
    "dateFin": dateFin?.toIso8601String(),
    "titre": titre,
    "description": description,
    "piecesJointes": piecesJointes.map((e) => e.toJson()).toList(),
    "historique": historique.map((e) => e.toJson()).toList(),
    "managerComment": managerComment,
  };
}
