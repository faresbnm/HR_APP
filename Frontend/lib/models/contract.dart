import 'utilisateur.dart';

enum ContractStatus { DRAFT, SIGNED, CANCELLED }

class Contract {
  final String id;
  final String candidatureId;
  final String offerId;

  final String candidatId;
  final String recruiterId; // userId

  final DateTime createdAt;
  final DateTime updatedAt;
  final ContractStatus status;

  // Snapshot infos candidat (depuis profil)
  final String candidatNom;
  final String candidatPrenom;
  final String candidatEmail;
  final String? candidatTelephone;
  final int candidatAge;
  final Degree? candidatDegree;
  final bool candidatHasChildren;
  final int? candidatChildrenCount;

  // Snapshot infos offre
  final String offerTitle;
  final String offerCompany;
  final String offerLocation;

  // champs contrat (modifiable ensuite)
  final String? salaryText;
  final String? startDateText;
  final String? notes;

  Contract({
    required this.id,
    required this.candidatureId,
    required this.offerId,
    required this.candidatId,
    required this.recruiterId,
    required this.createdAt,
    required this.updatedAt,
    required this.status,
    required this.candidatNom,
    required this.candidatPrenom,
    required this.candidatEmail,
    required this.candidatAge,
    required this.offerTitle,
    required this.offerCompany,
    required this.offerLocation,
    this.candidatTelephone,
    this.candidatDegree,
    this.candidatHasChildren = false,
    this.candidatChildrenCount,
    this.salaryText,
    this.startDateText,
    this.notes,
  });

  Contract copyWith({
    ContractStatus? status,
    String? salaryText,
    String? startDateText,
    String? notes,
    DateTime? updatedAt,
  }) {
    return Contract(
      id: id,
      candidatureId: candidatureId,
      offerId: offerId,
      candidatId: candidatId,
      recruiterId: recruiterId,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      status: status ?? this.status,
      candidatNom: candidatNom,
      candidatPrenom: candidatPrenom,
      candidatEmail: candidatEmail,
      candidatTelephone: candidatTelephone,
      candidatAge: candidatAge,
      candidatDegree: candidatDegree,
      candidatHasChildren: candidatHasChildren,
      candidatChildrenCount: candidatChildrenCount,
      offerTitle: offerTitle,
      offerCompany: offerCompany,
      offerLocation: offerLocation,
      salaryText: salaryText ?? this.salaryText,
      startDateText: startDateText ?? this.startDateText,
      notes: notes ?? this.notes,
    );
  }

  factory Contract.fromJson(Map<String, dynamic> json) {
    ContractStatus parseStatus(String s) {
      return ContractStatus.values.firstWhere(
        (e) => e.toString().split('.').last == s,
        orElse: () => ContractStatus.DRAFT,
      );
    }

    Degree? parseDegree(String? s) {
      if (s == null || s.trim().isEmpty) return null;
      return Degree.values.firstWhere(
        (e) => e.toString().split('.').last == s,
        orElse: () => Degree.AUTRE,
      );
    }

    return Contract(
      id: json['id'],
      candidatureId: json['candidatureId'],
      offerId: json['offerId'],
      candidatId: json['candidatId'],
      recruiterId: json['recruiterId'],
      createdAt: DateTime.tryParse(json['createdAt'] ?? '') ?? DateTime.now(),
      updatedAt: DateTime.tryParse(json['updatedAt'] ?? '') ?? DateTime.now(),
      status: parseStatus((json['status'] ?? '').toString()),
      candidatNom: json['candidatNom'] ?? '',
      candidatPrenom: json['candidatPrenom'] ?? '',
      candidatEmail: json['candidatEmail'] ?? '',
      candidatTelephone: json['candidatTelephone'],
      candidatAge: (json['candidatAge'] ?? 0) as int,
      candidatDegree: parseDegree(json['candidatDegree']),
      candidatHasChildren: (json['candidatHasChildren'] ?? false) as bool,
      candidatChildrenCount: json['candidatChildrenCount'],
      offerTitle: json['offerTitle'] ?? '',
      offerCompany: json['offerCompany'] ?? '',
      offerLocation: json['offerLocation'] ?? '',
      salaryText: json['salaryText'],
      startDateText: json['startDateText'],
      notes: json['notes'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'candidatureId': candidatureId,
      'offerId': offerId,
      'candidatId': candidatId,
      'recruiterId': recruiterId,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'status': status.toString().split('.').last,
      'candidatNom': candidatNom,
      'candidatPrenom': candidatPrenom,
      'candidatEmail': candidatEmail,
      'candidatTelephone': candidatTelephone,
      'candidatAge': candidatAge,
      'candidatDegree': candidatDegree == null ? '' : candidatDegree!.toString().split('.').last,
      'candidatHasChildren': candidatHasChildren,
      'candidatChildrenCount': candidatChildrenCount,
      'offerTitle': offerTitle,
      'offerCompany': offerCompany,
      'offerLocation': offerLocation,
      'salaryText': salaryText,
      'startDateText': startDateText,
      'notes': notes,
    };
  }
}
