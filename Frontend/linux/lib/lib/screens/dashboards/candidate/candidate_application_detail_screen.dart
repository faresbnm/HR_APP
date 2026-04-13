import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/api_client.dart';
import '../../../core/auth_storage.dart';
import '../../../core/file_actions.dart';

import '../../../models/candidature.dart';
import '../../../models/entretien.dart';
import '../../../models/offre.dart';
import '../../../models/utilisateur.dart';

import '../../common/widgets/profile_document_tile.dart';
import '../../common/widgets/recruitment_timeline.dart';

class CandidateApplicationDetailScreen extends StatefulWidget {
  final Candidature app;

  const CandidateApplicationDetailScreen({
    super.key,
    required this.app,
  });

  @override
  State<CandidateApplicationDetailScreen> createState() =>
      _CandidateApplicationDetailScreenState();
}

class _CandidateApplicationDetailScreenState
    extends State<CandidateApplicationDetailScreen> {
  static const _bg = Color(0xFF0B141B);
  static const _card = Color(0xFF101F2A);
  static const _muted = Color(0xFF7D8A97);
  static const _accent = Color(0xFF1FB6FF);

  @override
  Widget build(BuildContext context) {
    final Offre? offer = ApiClient.getOfferById(widget.app.offreId);

    // documents = documents profil (mêmes docs que candidature)
    final Utilisateur? user = AuthStorage.currentUser;
    final List<ProfileDocument> docs = user?.documents ?? const [];

    final Entretien? interview = _firstInterviewForCandidature(widget.app.id);

    final steps =
        _buildRecruitmentSteps(app: widget.app, interview: interview);

    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 18),
          onPressed: () => Navigator.maybePop(context),
        ),
        title: const Text('Détails de ma Candidature'),
        actions: [
          IconButton(
            onPressed: () => _openMoreMenu(context),
            icon: const Icon(Icons.more_horiz, color: Colors.white70),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
        children: [
          _headerCard(
            title: offer?.titre ?? 'Offre',
            company: offer?.entreprise ?? '-',
            location: offer?.lieu ?? '-',
            interview: interview,
          ),
          const SizedBox(height: 14),
          _sectionTitle('Étapes du recrutement'),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
            decoration: BoxDecoration(
              color: _card,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.white12),
            ),
            child: RecruitmentTimeline(steps: steps),
          ),
          const SizedBox(height: 16),
          _sectionTitle('Documents envoyés'),
          const SizedBox(height: 10),
          if (docs.isEmpty)
            _emptyCard('Aucun document envoyé pour le moment.')
          else
            Column(
              children: [
                for (final d in docs)
                  ProfileDocumentTile(
                    doc: d,
                    onOpen: () => FileActions.open(d),
                    onDownload: () => FileActions.download(d),
                  ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _headerCard({
    required String title,
    required String company,
    required String location,
    required Entretien? interview,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: Colors.white10,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white12),
            ),
            child: const Icon(Icons.work_outline, color: Colors.white70),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15.5,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$company • $location',
                  style: const TextStyle(
                    color: _muted,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                _progressRow(
                  current: widget.app.stepCurrent,
                  total: widget.app.stepTotal,
                  next: widget.app.nextStepLabel,
                ),
                const SizedBox(height: 12),
                if (interview != null) _interviewPrimaryAction(interview),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _progressRow({
    required int current,
    required int total,
    required String? next,
  }) {
    final safeTotal = total <= 0 ? 1 : total;
    final pct = (current / safeTotal).clamp(0.0, 1.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'Progression: $current/$safeTotal',
              style: const TextStyle(
                color: Colors.white70,
                fontWeight: FontWeight.w800,
                fontSize: 12,
              ),
            ),
            const Spacer(),
            if (next != null && next.trim().isNotEmpty)
              Text(
                next,
                style: const TextStyle(
                  color: _accent,
                  fontWeight: FontWeight.w900,
                  fontSize: 12,
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: pct,
            minHeight: 8,
            backgroundColor: Colors.white10,
            valueColor: const AlwaysStoppedAnimation<Color>(_accent),
          ),
        ),
      ],
    );
  }

  Widget _interviewPrimaryAction(Entretien it) {
    final canJoin = it.statut == EntretienStatut.PLANIFIE &&
        it.mode == EntretienMode.VISIO &&
        _looksLikeUrl(it.lienOuLieu);

    final label = canJoin ? 'Rejoindre' : 'Replanifier';

    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: () async {
          if (canJoin) {
            await _joinInterview(it);
          } else {
            await _rescheduleInterview(it);
          }
        },
        style: ElevatedButton.styleFrom(
          backgroundColor: _accent,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(44),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: Text(label, style: const TextStyle(fontWeight: FontWeight.w900)),
      ),
    );
  }

  List<RecruitmentStep> _buildRecruitmentSteps({
    required Candidature app,
    required Entretien? interview,
  }) {
    final isAccepted = app.statut == CandidatureStatut.ACCEPTEE;
    final isRefused = app.statut == CandidatureStatut.REFUSEE;

    // 0..3 (4 étapes)
    int currentIndex;
    if (isAccepted) {
      currentIndex = 4; // toutes DONE
    } else if (isRefused) {
      currentIndex = 3; // "Offre finale" en ERROR
    } else {
      switch (app.statut) {
        case CandidatureStatut.ENVOYEE:
        case CandidatureStatut.EN_REVISION:
          currentIndex = 1;
          break;
        case CandidatureStatut.ENTRETIEN:
          currentIndex = 2;
          break;
        case CandidatureStatut.ACCEPTEE:
          currentIndex = 4;
          break;
        case CandidatureStatut.REFUSEE:
          currentIndex = 3;
          break;
      }
    }

    RecruitmentStepState stateFor(int i) {
      if (isAccepted) return RecruitmentStepState.done;
      if (isRefused && i == 3) return RecruitmentStepState.error;
      if (i < currentIndex) return RecruitmentStepState.done;
      if (i == currentIndex) return RecruitmentStepState.current;
      return RecruitmentStepState.todo;
    }

    final appliedLabel = 'Complété le ${_formatShortDate(app.appliedAt)}';

    String entretienSubtitle() {
      if (interview == null) return 'À venir';
      if (interview.statut == EntretienStatut.TERMINE) return 'Terminé';
      if (interview.statut == EntretienStatut.ANNULE) return 'Annulé';
      return 'Prévu le ${_formatShortDateTime(interview.debut)}';
    }

    String offerFinalSubtitle() {
      if (isAccepted) return 'Offre acceptée';
      if (isRefused) return 'Candidature refusée';
      return 'À venir';
    }

    return [
      RecruitmentStep(
        title: 'Candidature envoyée',
        subtitle: appliedLabel,
        state: stateFor(0),
      ),
      RecruitmentStep(
        title: 'Sélection',
        subtitle: "En cours d'examen par le recruteur",
        state: stateFor(1),
      ),
      RecruitmentStep(
        title: 'Entretien',
        subtitle: entretienSubtitle(),
        state: stateFor(2),
      ),
      RecruitmentStep(
        title: 'Offre finale',
        subtitle: offerFinalSubtitle(),
        state: stateFor(3),
      ),
    ];
  }

  Entretien? _firstInterviewForCandidature(String candidatureId) {
    final list = ApiClient.getMyInterviews()
        .where((e) => e.candidatureId == candidatureId)
        .toList();

    if (list.isEmpty) return null;

    list.sort((a, b) => a.debut.compareTo(b.debut));
    final planned =
        list.where((e) => e.statut == EntretienStatut.PLANIFIE).toList();
    if (planned.isNotEmpty) return planned.first;

    return list.last;
  }

  bool _looksLikeUrl(String s) {
    final v = s.trim().toLowerCase();
    return v.startsWith('http://') || v.startsWith('https://');
  }

  Future<void> _joinInterview(Entretien it) async {
    final uri = Uri.tryParse(it.lienOuLieu.trim());
    if (uri != null) {
      final ok = await launchUrl(uri, mode: LaunchMode.platformDefault);
      if (ok) return;
    }

    await Clipboard.setData(ClipboardData(text: it.lienOuLieu));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Lien copié dans le presse-papiers.')),
    );
  }

  Future<void> _rescheduleInterview(Entretien it) async {
    final newDate = await showDatePicker(
      context: context,
      initialDate: it.debut,
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (newDate == null) return;

    final start = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: it.debut.hour, minute: it.debut.minute),
    );
    if (start == null) return;

    final end = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: it.fin.hour, minute: it.fin.minute),
    );
    if (end == null) return;

    final newDebut = DateTime(
      newDate.year,
      newDate.month,
      newDate.day,
      start.hour,
      start.minute,
    );
    final newFin = DateTime(
      newDate.year,
      newDate.month,
      newDate.day,
      end.hour,
      end.minute,
    );

    setState(() {
      ApiClient.rescheduleInterview(it.id, newDebut, newFin);
    });

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Entretien replanifié (MOCK).')),
    );
  }

  Widget _sectionTitle(String text) {
    return Text(
      text,
      style: const TextStyle(
        color: Colors.white,
        fontWeight: FontWeight.w900,
        fontSize: 13.5,
      ),
    );
  }

  Widget _emptyCard(String text) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white12),
      ),
      child: Text(text, style: const TextStyle(color: _muted)),
    );
  }

  String _formatShortDate(DateTime dt) {
    const months = [
      'JAN.',
      'FÉV.',
      'MAR.',
      'AVR.',
      'MAI',
      'JUIN',
      'JUIL.',
      'AOÛT',
      'SEP.',
      'OCT.',
      'NOV.',
      'DÉC.'
    ];
    final d = dt.day.toString().padLeft(2, '0');
    final m = months[dt.month - 1];
    return '$d $m ${dt.year}';
  }

  String _formatShortDateTime(DateTime dt) {
    String hhmm(DateTime d) =>
        '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
    return '${_formatShortDate(dt)} à ${hhmm(dt)}';
  }

  void _openMoreMenu(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF0F1B24),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: const [
                ListTile(
                  leading: Icon(Icons.info_outline, color: Colors.white70),
                  title: Text(
                    'Détails candidature (MOCK)',
                    style: TextStyle(color: Colors.white),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}


