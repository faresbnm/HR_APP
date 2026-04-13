import '../models/utilisateur.dart';

class ProfileCompletion {
  /// Retourne un pourcentage 0..100
  ///
  /// Total = 100
  /// - Avatar: 15
  /// - Téléphone: 10
  /// - Diplôme: 10
  /// - Âge: 5
  /// - Date naissance: 10
  /// - Lieu résidence: 10
  /// - Documents: 20
  /// - Expériences: 20
  static int percent(Utilisateur u) {
    int score = 0;

    if (u.avatarBytes != null && u.avatarBytes!.isNotEmpty) score += 15;
    if ((u.telephone ?? '').trim().isNotEmpty) score += 10;
    if (u.degree != null) score += 10;
    if (u.age > 0) score += 5;

    if (u.dateNaissance != null) score += 10;
    if ((u.lieuResidence ?? '').trim().isNotEmpty) score += 10;

    if (u.documents.isNotEmpty) score += 20;
    if (u.experiences.isNotEmpty) score += 20;

    return score.clamp(0, 100);
  }

  static double ratio(Utilisateur u) => percent(u) / 100.0;
}
