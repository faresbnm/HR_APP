import 'package:flutter/material.dart';

enum RecruitmentStepState { done, current, todo, error }

class RecruitmentStep {
  final String title;
  final String subtitle;
  final RecruitmentStepState state;

  const RecruitmentStep({
    required this.title,
    required this.subtitle,
    required this.state,
  });
}

class RecruitmentTimeline extends StatelessWidget {
  final List<RecruitmentStep> steps;

  const RecruitmentTimeline({
    super.key,
    required this.steps,
  });

  static const _muted = Color(0xFF7D8A97);
  static const _accent = Color(0xFF1FB6FF);
  static const _danger = Color(0xFFFF6B6B);

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (int i = 0; i < steps.length; i++)
          _row(
            step: steps[i],
            isFirst: i == 0,
            isLast: i == steps.length - 1,
          ),
      ],
    );
  }

  Widget _row({
    required RecruitmentStep step,
    required bool isFirst,
    required bool isLast,
  }) {
    final colors = _colors(step.state);
    final icon = _icon(step.state);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // timeline left
          SizedBox(
            width: 34,
            child: Column(
              children: [
                if (!isFirst)
                  Container(width: 2, height: 10, color: Colors.white12),
                Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    color: colors.bg,
                    shape: BoxShape.circle,
                    border: Border.all(color: colors.border, width: 2),
                  ),
                  child: Icon(icon, size: 14, color: colors.fg),
                ),
                if (!isLast)
                  Container(width: 2, height: 38, color: Colors.white12),
              ],
            ),
          ),

          const SizedBox(width: 10),

          // text
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  step.title,
                  style: TextStyle(
                    color: step.state == RecruitmentStepState.todo
                        ? Colors.white70
                        : Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 13.5,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  step.subtitle,
                  style: const TextStyle(
                    color: _muted,
                    fontWeight: FontWeight.w700,
                    fontSize: 11.5,
                    height: 1.2,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  IconData _icon(RecruitmentStepState s) {
    switch (s) {
      case RecruitmentStepState.done:
        return Icons.check;
      case RecruitmentStepState.current:
        return Icons.circle;
      case RecruitmentStepState.todo:
        return Icons.circle_outlined;
      case RecruitmentStepState.error:
        return Icons.close;
    }
  }

  _StepColors _colors(RecruitmentStepState s) {
    switch (s) {
      case RecruitmentStepState.done:
        return _StepColors(
          bg: const Color(0xFF132B3C),
          fg: _accent,
          border: _accent,
        );
      case RecruitmentStepState.current:
        return _StepColors(
          bg: _accent,
          fg: Colors.white,
          border: _accent,
        );
      case RecruitmentStepState.todo:
        return _StepColors(
          bg: Colors.transparent,
          fg: Colors.white38,
          border: Colors.white24,
        );
      case RecruitmentStepState.error:
        return _StepColors(
          bg: const Color(0xFF3B1B22),
          fg: _danger,
          border: _danger,
        );
    }
  }
}

class _StepColors {
  final Color bg;
  final Color fg;
  final Color border;

  _StepColors({
    required this.bg,
    required this.fg,
    required this.border,
  });
}
