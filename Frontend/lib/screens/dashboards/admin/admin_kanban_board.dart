import 'package:flutter/material.dart';

import '../../../models/candidature.dart';
import '../../../models/offre.dart';
import '../../../models/utilisateur.dart';
import 'admin_kanban_column.dart';

class KanbanLane {
  final CandidatureStatut stage;
  final String title;

  const KanbanLane({
    required this.stage,
    required this.title,
  });
}

class AdminKanbanBoard extends StatelessWidget {
  final List<KanbanLane> lanes;
  final Map<CandidatureStatut, List<Candidature>> itemsByLane;

  final Utilisateur? Function(String userId) getUser;
  final Offre? Function(String offerId) getOffer;

  final void Function(Candidature c) onOpenDetails;
  final void Function(Candidature c, Utilisateur? u, Offre? o) onOpenStatus;
  final void Function(Candidature c) onOpenContract;
  final void Function(Candidature c, CandidatureStatut targetStage) onMoveToLane;

  const AdminKanbanBoard({
    super.key,
    required this.lanes,
    required this.itemsByLane,
    required this.getUser,
    required this.getOffer,
    required this.onOpenDetails,
    required this.onOpenStatus,
    required this.onOpenContract,
    required this.onMoveToLane,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: lanes.map((lane) {
          final items = itemsByLane[lane.stage] ?? const <Candidature>[];
          return Padding(
            padding: const EdgeInsets.only(right: 14),
            child: AdminKanbanColumn(
              lane: lane,
              items: items,
              getUser: getUser,
              getOffer: getOffer,
              onOpenDetails: onOpenDetails,
              onOpenStatus: onOpenStatus,
              onOpenContract: onOpenContract,
              onMoveToLane: onMoveToLane,
            ),
          );
        }).toList(),
      ),
    );
  }
}
