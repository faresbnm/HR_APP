import '../models/utilisateur.dart';

class ProfileCompletion {
  /// Retourne un pourcentage 0..100
  static int percent(Utilisateur u) {
    int score = 0;

    // Avatar 20
    if (u.avatarBytes != null && u.avatarBytes!.isNotEmpty) score += 20;

    // Téléphone 15
    if ((u.telephone ?? '').trim().isNotEmpty) score += 15;

    // Diplôme 10 (remplace jobTitle)
    if (u.degree != null) score += 10;

    // Age 5
    if (u.age > 0) score += 5;

    // Documents 20
    if (u.documents.isNotEmpty) score += 20;

    // Expériences 30
    if (u.experiences.isNotEmpty) score += 30;

    if (score < 0) return 0;
    if (score > 100) return 100;
    return score;
  }

  static double ratio(Utilisateur u) => percent(u) / 100.0;
}
