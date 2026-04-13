import 'package:flutter/material.dart';

import '../../../models/candidature.dart';
import '../../../models/offre.dart';
import '../../../models/utilisateur.dart';
import 'admin_kanban_board.dart';
import 'admin_kanban_card.dart';

class AdminKanbanColumn extends StatelessWidget {
  final KanbanLane lane;
  final List<Candidature> items;

  final Utilisateur? Function(String userId) getUser;
  final Offre? Function(String offerId) getOffer;

  final void Function(Candidature c) onOpenDetails;
  final void Function(Candidature c, Utilisateur? u, Offre? o) onOpenStatus;
  final void Function(Candidature c) onOpenContract;
  final void Function(Candidature c, CandidatureStatut targetStage) onMoveToLane;

  const AdminKanbanColumn({
    super.key,
    required this.lane,
    required this.items,
    required this.getUser,
    required this.getOffer,
    required this.onOpenDetails,
    required this.onOpenStatus,
    required this.onOpenContract,
    required this.onMoveToLane,
  });

  static const _card = Color(0xFF101F2A);

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 360,
      child: DragTarget<Candidature>(
        onWillAccept: (c) => c != null,
        onAccept: (c) {
          if (c.normalizedStage() == lane.stage) return;
          onMoveToLane(c, lane.stage);
        },
        builder: (context, candidateData, rejectedData) {
          final highlight = candidateData.isNotEmpty;

          return Container(
            decoration: BoxDecoration(
              color: _card,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: highlight ? Colors.white24 : Colors.white12),
            ),
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${lane.title} (${items.length})',
                        style: const TextStyle(fontWeight: FontWeight.w900),
                      ),
                    ),
                    if (highlight)
                      const Padding(
                        padding: EdgeInsets.only(left: 8),
                        child: Icon(Icons.arrow_downward, size: 18, color: Colors.white70),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: ListView.separated(
                    itemCount: items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, i) {
                      final c = items[i];
                      final u = getUser(c.candidatId);
                      final o = getOffer(c.offreId);

                      final card = AdminKanbanCard(
                        candidature: c,
                        candidate: u,
                        offer: o,
                        onOpenDetails: () => onOpenDetails(c),
                        onOpenStatus: () => onOpenStatus(c, u, o),
                        onOpenContract: () => onOpenContract(c),
                      );

                      return LongPressDraggable<Candidature>(
                        data: c,
                        feedback: Material(
                          color: Colors.transparent,
                          child: SizedBox(width: 340, child: card),
                        ),
                        childWhenDragging: Opacity(opacity: 0.35, child: card),
                        child: card,
                      );
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
