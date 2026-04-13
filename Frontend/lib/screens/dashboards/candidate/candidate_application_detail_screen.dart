import 'package:flutter/material.dart';

import '../../../models/candidature.dart';
import '../../../models/offre.dart';
import '../../common/widgets/recruitment_timeline.dart';

class CandidateApplicationDetailScreen extends StatelessWidget {
  final Candidature app;

  const CandidateApplicationDetailScreen({super.key, required this.app});

  static const _bg = Color(0xFF0B141B);
  static const _card = Color(0xFF101F2A);
  static const _muted = Color(0xFF7D8A97);
  static const _accent = Color(0xFF1FB6FF);

  @override
  Widget build(BuildContext context) {
    final Offre? offer = app.offer;

    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        title: const Text('Détail de la candidature'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
        children: [
          _header(offer),
          const SizedBox(height: 12),
          _infoCard(offer),
          const SizedBox(height: 12),
          _progressCard(),
        ],
      ),
    );
  }

  Widget _header(Offre? offer) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(offer?.titre ?? 'Offre', style: const TextStyle(fontWeight: FontWeight.w900)),
          const SizedBox(height: 6),
          Text(
            '${offer?.entreprise ?? ''} • ${offer?.lieu ?? ''}',
            style: const TextStyle(color: _muted),
          ),
          const SizedBox(height: 10),
          Text(
            'Candidature: ${app.id}',
            style: const TextStyle(color: Colors.white70),
          ),
        ],
      ),
    );
  }

  Widget _infoCard(Offre? offer) {
    final salaire = offer == null ? '—' : '${offer.salaireMinK}-${offer.salaireMaxK}k';
    final mode = offer == null ? '—' : offer.modeTravail.toString().split('.').last;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        children: [
          _kv('Mode', mode),
          const SizedBox(height: 8),
          _kv('Salaire', salaire),
        ],
      ),
    );
  }

  Widget _kv(String k, String v) {
    return Row(
      children: [
        Expanded(child: Text(k, style: const TextStyle(color: _muted))),
        Text(v, style: const TextStyle(fontWeight: FontWeight.w700)),
      ],
    );
  }

  Widget _progressCard() {
    final total = app.stepTotal <= 0 ? 1 : app.stepTotal;
    final current = app.stepCurrent.clamp(0, total);
    final progress = (current / total).clamp(0.0, 1.0);
    final nextStep = (app.nextStepLabel ?? '').trim().isEmpty
        ? '-'
        : app.nextStepLabel!.trim();

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Progression de la candidature',
            style: TextStyle(fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Text(
                'Etape $current / $total',
                style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.w800),
              ),
              const Spacer(),
              Text(
                'Prochaine: $nextStep',
                style: const TextStyle(color: _muted, fontSize: 12),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: Colors.white10,
              valueColor: const AlwaysStoppedAnimation<Color>(_accent),
            ),
          ),
          const SizedBox(height: 14),
          RecruitmentTimeline(steps: _buildTimelineSteps()),
        ],
      ),
    );
  }

  List<RecruitmentStep> _buildTimelineSteps() {
    const titles = <String>[
      'Candidature envoyee',
      'Qualification interne',
      'First interview',
      'Second interview',
      'Contract proposal',
      'Contract signed',
    ];

    final normalized = app.normalizedStage();
    final isRefused = normalized == CandidatureStatut.REFUSEE;
    final order = app.stageOrder;

    return List<RecruitmentStep>.generate(titles.length, (index) {
      final stepNo = index + 1;

      RecruitmentStepState state;
      if (isRefused && stepNo == 6) {
        state = RecruitmentStepState.error;
      } else if (!isRefused && stepNo < order) {
        state = RecruitmentStepState.done;
      } else if (!isRefused && stepNo == order) {
        state = RecruitmentStepState.current;
      } else {
        state = RecruitmentStepState.todo;
      }

      return RecruitmentStep(
        title: titles[index],
        subtitle: 'Etape $stepNo',
        state: state,
      );
    });
  }
}
