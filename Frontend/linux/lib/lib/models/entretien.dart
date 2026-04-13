enum EntretienMode { VISIO, PRESENTIEL, TELEPHONE }
enum EntretienStatut { PLANIFIE, TERMINE, ANNULE }

class Entretien {
  final String id;
  final String candidatureId;
  final DateTime debut;
  final DateTime fin;
  final EntretienMode mode;
  final String lienOuLieu;
  final EntretienStatut statut;

  Entretien({
    required this.id,
    required this.candidatureId,
    required this.debut,
    required this.fin,
    required this.mode,
    required this.lienOuLieu,
    required this.statut,
  });

  factory Entretien.fromJson(Map<String, dynamic> json) {
    return Entretien(
      id: json['id'],
      candidatureId: json['candidatureId'],
      debut: DateTime.parse(json['debut']),
      fin: DateTime.parse(json['fin']),
      mode: EntretienMode.values.firstWhere((e) => e.toString().split('.').last == json['mode']),
      lienOuLieu: json['lienOuLieu'],
      statut: EntretienStatut.values.firstWhere((e) => e.toString().split('.').last == json['statut']),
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
    };
  }
}
