class TimeAgo {
  static String format(DateTime dt) => timeAgo(dt);
}

String timeAgo(DateTime dt) {
  final now = DateTime.now();
  final diff = now.difference(dt);

  if (diff.inMinutes < 1) return "à l'instant";
  if (diff.inMinutes < 60) return "il y a ${diff.inMinutes} min";
  if (diff.inHours < 24) return "il y a ${diff.inHours} h";
  if (diff.inDays == 1) return "il y a 1 j";
  if (diff.inDays < 7) return "il y a ${diff.inDays} j";

  final weeks = (diff.inDays / 7).floor();
  if (weeks == 1) return "il y a 1 sem.";
  if (weeks < 5) return "il y a ${weeks} sem.";

  final months = (diff.inDays / 30).floor();
  return "il y a ${months} mois";
}
