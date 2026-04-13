import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/candidatures_api.dart';
import '../../../core/employee_api.dart';
import '../../../core/interviews_api.dart';
import '../../../models/candidature.dart';
import '../../../models/entretien.dart';
import '../../../models/entretien_feedback.dart';

class CandidateInterviewDetailScreen extends StatefulWidget {
  final String interviewId;

  const CandidateInterviewDetailScreen({super.key, required this.interviewId});

  @override
  State<CandidateInterviewDetailScreen> createState() =>
      _CandidateInterviewDetailScreenState();
}

class _CandidateInterviewDetailScreenState
    extends State<CandidateInterviewDetailScreen> {
  static const _bg = Color(0xFF0B141B);
  static const _card = Color(0xFF0E1B24);

  late Future<_InterviewDetailData> _future;
  final _likedCtrl = TextEditingController();
  final _improvementsCtrl = TextEditingController();
  int _rating = 4;
  bool _submittingFeedback = false;

  @override
  void dispose() {
    _likedCtrl.dispose();
    _improvementsCtrl.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<_InterviewDetailData> _load() async {
    final interview = await InterviewsApi.instance.getById(widget.interviewId);
    if (interview == null) {
      throw Exception('Entretien introuvable');
    }
    final candidatures = await CandidaturesApi.instance.listAll();
    Candidature? candidature;
    for (final c in candidatures) {
      if (c.id == interview.candidatureId) {
        candidature = c;
        break;
      }
    }
    final feedbacks = await EmployeeApi.instance.listInterviewFeedbacks(
      interviewId: widget.interviewId,
    );
    return _InterviewDetailData(
      interview: interview,
      candidature: candidature,
      feedbacks: feedbacks,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        title: const Text('Detail entretien'),
      ),
      body: FutureBuilder<_InterviewDetailData>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError || snap.data == null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  'Erreur: ${snap.error}',
                  style: const TextStyle(color: Colors.white70),
                ),
              ),
            );
          }

          final e = snap.data!.interview;
          final c = snap.data!.candidature;
          final feedbacks = snap.data!.feedbacks;
          final myFeedback = feedbacks.isEmpty ? null : feedbacks.first;

          final title = c?.offer?.titre ?? 'Candidature';
          final company = c?.offer?.entreprise ?? '';
          final status = _statusLabel(e.statut);
          final mode = _modeLabel(e.mode);

          return ListView(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 18),
            children: [
              _section(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 18,
                      ),
                    ),
                    if (company.trim().isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        company,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _chip('Statut: $status'),
                        _chip('Mode: $mode'),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              _section(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _line('Debut', _fmt(e.debut)),
                    const SizedBox(height: 8),
                    _line('Fin', _fmt(e.fin)),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              _section(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Lien / lieu',
                      style: const TextStyle(
                        color: Colors.white54,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SelectableText(
                      e.lienOuLieu.trim().isEmpty
                          ? 'Non renseigne'
                          : e.lienOuLieu,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (e.lienOuLieu.trim().startsWith('http')) ...[
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: () => _openExternal(e.lienOuLieu),
                          icon: const Icon(Icons.open_in_new),
                          label: const Text('Ouvrir le lien visio'),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (e.motifAnnulation != null &&
                  e.motifAnnulation!.trim().isNotEmpty) ...[
                const SizedBox(height: 12),
                _section(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Motif annulation',
                        style: TextStyle(
                          color: Colors.white54,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        e.motifAnnulation!,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (e.statut == EntretienStatut.TERMINE) ...[
                const SizedBox(height: 12),
                _section(
                  child: myFeedback != null
                      ? _feedbackReadOnly(myFeedback)
                      : _feedbackForm(),
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _feedbackReadOnly(EntretienFeedback f) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "Votre feedback",
          style: TextStyle(color: Colors.white54, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        Text("Note: ${f.rating}/5", style: const TextStyle(color: Colors.white)),
        const SizedBox(height: 6),
        Text("Points positifs: ${f.liked}", style: const TextStyle(color: Colors.white)),
        const SizedBox(height: 6),
        Text(
          "Ameliorations: ${f.improvements}",
          style: const TextStyle(color: Colors.white),
        ),
      ],
    );
  }

  Widget _feedbackForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "Donner un feedback",
          style: TextStyle(color: Colors.white54, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            const Text("Note", style: TextStyle(color: Colors.white)),
            Expanded(
              child: Slider(
                min: 1,
                max: 5,
                divisions: 4,
                value: _rating.toDouble(),
                label: _rating.toString(),
                onChanged: (v) => setState(() => _rating = v.round()),
              ),
            ),
            Text("$_rating/5", style: const TextStyle(color: Colors.white)),
          ],
        ),
        TextField(
          controller: _likedCtrl,
          decoration: const InputDecoration(labelText: "Points positifs"),
          minLines: 2,
          maxLines: 3,
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _improvementsCtrl,
          decoration: const InputDecoration(labelText: "Axes d'amelioration"),
          minLines: 2,
          maxLines: 3,
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: _submittingFeedback ? null : _submitFeedback,
            child: _submittingFeedback
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text("Envoyer le feedback"),
          ),
        ),
      ],
    );
  }

  Widget _section({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white12),
      ),
      child: child,
    );
  }

  Widget _chip(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: _bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white12),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white70,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }

  Widget _line(String key, String value) {
    return Row(
      children: [
        SizedBox(
          width: 70,
          child: Text(
            key,
            style: const TextStyle(
              color: Colors.white54,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );
  }

  String _fmt(DateTime d) {
    String two(int v) => v.toString().padLeft(2, '0');
    return '${two(d.day)}/${two(d.month)}/${d.year} ${two(d.hour)}:${two(d.minute)}';
  }

  String _statusLabel(EntretienStatut s) {
    switch (s) {
      case EntretienStatut.A_PLANIFIER:
        return 'A planifier';
      case EntretienStatut.PLANIFIE:
        return 'Planifie';
      case EntretienStatut.TERMINE:
        return 'Termine';
      case EntretienStatut.ANNULE:
        return 'Annule';
    }
  }

  String _modeLabel(EntretienMode m) {
    switch (m) {
      case EntretienMode.VISIO:
        return 'Visio';
      case EntretienMode.PRESENTIEL:
        return 'Presentiel';
      case EntretienMode.TELEPHONE:
        return 'Telephone';
    }
  }

  Future<void> _openExternal(String raw) async {
    final uri = Uri.tryParse(raw.trim());
    if (uri == null) return;
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _submitFeedback() async {
    if (_likedCtrl.text.trim().isEmpty || _improvementsCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Veuillez remplir tous les champs.")),
      );
      return;
    }
    setState(() => _submittingFeedback = true);
    try {
      await EmployeeApi.instance.createInterviewFeedback(
        interviewId: widget.interviewId,
        rating: _rating,
        liked: _likedCtrl.text.trim(),
        improvements: _improvementsCtrl.text.trim(),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Feedback envoye.")),
      );
      setState(() {
        _future = _load();
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    } finally {
      if (mounted) setState(() => _submittingFeedback = false);
    }
  }
}

class _InterviewDetailData {
  final Entretien interview;
  final Candidature? candidature;
  final List<EntretienFeedback> feedbacks;

  const _InterviewDetailData({
    required this.interview,
    required this.candidature,
    required this.feedbacks,
  });
}
