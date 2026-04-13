class EntretienFeedback {
  final String interviewId;
  final int rating; // 1..5
  final String liked;
  final String improvements;
  final DateTime createdAt;

  EntretienFeedback({
    required this.interviewId,
    required this.rating,
    required this.liked,
    required this.improvements,
    required this.createdAt,
  });

  factory EntretienFeedback.fromJson(Map<String, dynamic> json) {
    return EntretienFeedback(
      interviewId: (json["interviewId"] ?? "").toString(),
      rating: (json["rating"] is num)
          ? (json["rating"] as num).toInt()
          : int.tryParse((json["rating"] ?? "").toString()) ?? 0,
      liked: (json["liked"] ?? "").toString(),
      improvements: (json["improvements"] ?? "").toString(),
      createdAt: DateTime.tryParse((json["createdAt"] ?? "").toString()) ??
          DateTime.fromMillisecondsSinceEpoch(0),
    );
  }

  Map<String, dynamic> toJson() => {
        "interviewId": interviewId,
        "rating": rating,
        "liked": liked,
        "improvements": improvements,
        "createdAt": createdAt.toIso8601String(),
      };
}
