import 'package:flutter/material.dart';

import '../../../core/api_client.dart';
import '../../../core/file_actions.dart';
import '../../../models/candidature.dart';
import '../../../models/entretien.dart';
import '../../../models/offre.dart';

class EmployeeApplicationDetailScreen extends StatefulWidget {
  final Candidature app;

  const EmployeeApplicationDetailScreen({super.key, required this.app});

  @override
  State<EmployeeApplicationDetailScreen> createState() => _EmployeeApplicationDetailScreenState();
}

class _EmployeeApplicationDetailScreenState extends State<EmployeeApplicationDetailScreen> {
  static const _bg = Color(0xFF0B141B);
  static const _surface = Color(0xFF101F2A);
  static const _surfaceAlt = Color(0xFF162838);
  static const _border = Color(0x1FFFFFFF);
  static const _text = Color(0xFFEAF4FF);
  static const _muted = Color(0xFF9AA6B2);
  static const _muted2 = Color(0xFF7E8C9A);
  static const _accent = Color(0xFF1FB6FF);

  late Candidature _app;

  @override
  void initState() {
    super.initState();
    _app = widget.app;
  }

  Offre? get _offer => ApiClient.getOfferById(_app.offreId);

  Entretien? get _interview {
    for (final item in ApiClient.getAllInterviews()) {
      if (item.candidatureId == _app.id) return item;
    }
    return null;
  }

  bool get _isEditableDraft => _app.statut == CandidatureStatut.EN_REVISION;

  @override
  Widget build(BuildContext context) {
    final offer = _offer;
    final interview = _interview;

    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleSpacing: 20,
        title: const Text(
          'Détail de la candidature',
          style: TextStyle(
            color: _text,
            fontWeight: FontWeight.w800,
            fontSize: 18,
          ),
        ),
        actions: [
          IconButton(
            onPressed: () {},
            icon: const Icon(Icons.more_horiz_rounded, color: _text),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
          children: [
            _buildHeaderCard(offer),
            const SizedBox(height: 14),
            _buildSectionTitle('DÉTAILS DU POSTE'),
            const SizedBox(height: 8),
            _buildJobDetailsCard(offer),
            const SizedBox(height: 14),
            _buildSectionTitle('DOCUMENTS & CANDIDATURE'),
            const SizedBox(height: 8),
            _buildDocumentsCard(context),
            const SizedBox(height: 14),
            _buildSectionTitle('PROFIL DE L’EMPLOYEE'),
            const SizedBox(height: 8),
            _buildProfileCard(),
            const SizedBox(height: 14),
            _buildSectionTitle('STATUT DU PROCESSUS'),
            const SizedBox(height: 8),
            _buildProcessCard(interview),
          ],
        ),
      ),
    );
  }

  Widget _buildHeaderCard(Offre? offer) {
    return _panel(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.05),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white.withOpacity(0.06)),
            ),
            child: const Icon(Icons.mail_outline_rounded, color: _text, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  offer?.titre ?? 'Poste indisponible',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _text,
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${offer?.entreprise ?? 'Entreprise'} • ${offer?.lieu ?? 'Lieu non défini'}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _muted,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: _accent.withOpacity(0.14),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    'CANDIDATURE: ${_app.id.toUpperCase()}',
                    style: const TextStyle(
                      color: _accent,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.6,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildJobDetailsCard(Offre? offer) {
    return _panel(
      child: Column(
        children: [
          _detailRow(Icons.work_outline_rounded, 'Département', offer?.department ?? '-'),
          _divider(),
          _detailRow(Icons.location_on_outlined, 'Localisation', offer?.lieu ?? '-'),
          _divider(),
          _detailRow(Icons.description_outlined, 'Type de contrat', _contractLabel(offer?.typeContrat)),
          _divider(),
          _detailRow(Icons.calendar_month_outlined, 'Date de publication', _formatDate(offer?.datePublication)),
          _divider(),
          _detailRow(Icons.tag_outlined, 'Référence offre', offer?.id ?? '-'),
        ],
      ),
    );
  }

  Widget _buildDocumentsCard(BuildContext context) {
    final docs = <_DocumentItem>[
      if ((_app.cvUrl ?? '').trim().isNotEmpty) _DocumentItem(roleLabel: 'CV', url: _app.cvUrl),
      if ((_app.lmUrl ?? '').trim().isNotEmpty) _DocumentItem(roleLabel: 'Lettre de motivation', url: _app.lmUrl),
      ..._app.additionalDocUrls.asMap().entries.map(
            (entry) => _DocumentItem(
              roleLabel: 'Pièce jointe ${entry.key + 1}',
              url: entry.value,
              extraIndex: entry.key,
            ),
          ),
    ];

    return _panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                'Date d’envoi',
                style: TextStyle(color: _muted, fontSize: 12, fontWeight: FontWeight.w600),
              ),
              const Spacer(),
              Text(
                _formatDate(_app.appliedAt),
                style: const TextStyle(color: _text, fontSize: 12, fontWeight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (docs.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.03),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Text(
                'Aucun document disponible.',
                style: TextStyle(color: _muted, fontSize: 12),
              ),
            )
          else
            ...docs.map((doc) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _buildDocumentTile(context, doc),
                )),
        ],
      ),
    );
  }

  Widget _buildDocumentTile(BuildContext context, _DocumentItem item) {
    final doc = ApiClient.getMockDocFromUrl(item.url);
    final fileName = doc?.name ?? item.roleLabel;
    final fileMeta = _fileMetaFromName(fileName);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: _surfaceAlt,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withOpacity(0.04)),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: fileMeta.color.withOpacity(0.16),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(fileMeta.icon, color: fileMeta.color, size: 18),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  fileName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _text,
                    fontWeight: FontWeight.w700,
                    fontSize: 12.5,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  fileMeta.subtitle,
                  style: const TextStyle(
                    color: _muted2,
                    fontWeight: FontWeight.w600,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: doc == null ? null : () => FileActions.download(doc),
            icon: const Icon(Icons.download_rounded, color: _text, size: 18),
            splashRadius: 18,
            tooltip: 'Télécharger',
          ),
          IconButton(
            onPressed: doc == null ? null : () => FileActions.open(doc),
            icon: const Icon(Icons.visibility_outlined, color: _text, size: 18),
            splashRadius: 18,
            tooltip: 'Ouvrir',
          ),
        ],
      ),
    );
  }

  Widget _buildProfileCard() {
    return _panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Spacer(),
              TextButton(
                onPressed: _isEditableDraft ? _editDraft : null,
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(0, 0),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text(
                  'MODIFIER',
                  style: TextStyle(
                    color: _accent,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ],
          ),
          _profileGrid(),
          const SizedBox(height: 10),
          const Text(
            'Motivation',
            style: TextStyle(
              color: _muted,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            ((_app.motivationText ?? '').trim().isEmpty)
                ? 'Aucun texte de motivation ajouté.'
                : '"${_app.motivationText!.trim()}"',
            style: const TextStyle(
              color: _text,
              fontSize: 12,
              height: 1.45,
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      ),
    );
  }

  Widget _profileGrid() {
    return Column(
      children: [
        Row(
          children: [
            Expanded(child: _profileField('Nom', _app.userFullName ?? _app.formAnswers['full_name'] ?? '-')),
            const SizedBox(width: 14),
            Expanded(child: _profileField('Email', _app.userEmail ?? _app.formAnswers['email'] ?? '-')),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(child: _profileField('Téléphone', _app.userPhone ?? _app.formAnswers['phone'] ?? '-')),
            const Expanded(child: SizedBox()),
          ],
        ),
      ],
    );
  }

  Widget _profileField(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(color: _muted, fontSize: 11, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: _text, fontSize: 12.5, fontWeight: FontWeight.w700),
        ),
      ],
    );
  }

  Widget _buildProcessCard(Entretien? interview) {
    final steps = _timelineSteps(interview);

    return _panel(
      child: Column(
        children: [
          for (int i = 0; i < steps.length; i++) ...[
            _buildStepTile(steps[i]),
            if (i != steps.length - 1)
              Padding(
                padding: const EdgeInsets.only(left: 13),
                child: Container(width: 1.5, height: 12, color: Colors.white.withOpacity(0.08)),
              ),
          ],
        ],
      ),
    );
  }

  Widget _buildStepTile(_ProcessStep step) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 26,
          height: 26,
          decoration: BoxDecoration(
            color: step.badgeBackground,
            shape: BoxShape.circle,
            border: Border.all(color: step.badgeBorder, width: 2),
          ),
          child: Icon(step.icon, size: 14, color: step.badgeForeground),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                step.title,
                style: TextStyle(
                  color: step.dimmed ? Colors.white70 : _text,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                step.subtitle,
                style: const TextStyle(
                  color: _muted2,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (step.actionLabel != null) ...[
                const SizedBox(height: 8),
                SizedBox(
                  height: 28,
                  child: ElevatedButton(
                    onPressed: step.onPressed,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _accent,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                      elevation: 0,
                    ),
                    child: Text(
                      step.actionLabel!,
                      style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  List<_ProcessStep> _timelineSteps(Entretien? interview) {
    final current = _app.normalizedStage();
    final submittedDate = _formatDate(_app.appliedAt);

    final applicationReceived = _ProcessStep.done(
      title: 'Candidature reçue',
      subtitle: submittedDate,
      icon: Icons.check,
    );

    final interviewStepReached = current == CandidatureStatut.FIRST_INTERVIEW ||
        current == CandidatureStatut.SECOND_INTERVIEW ||
        current == CandidatureStatut.CONTRACT_PROPOSAL ||
        current == CandidatureStatut.CONTRACT_SIGNED;

    final finalDone = current == CandidatureStatut.CONTRACT_PROPOSAL ||
        current == CandidatureStatut.CONTRACT_SIGNED;

    final firstInterview = interviewStepReached
        ? _ProcessStep.current(
            title: 'Premier entretien',
            subtitle: interview == null
                ? 'Planification en cours'
                : '${_modeLabel(interview.mode)} • ${_formatDateTime(interview.debut)}',
            icon: Icons.videocam_outlined,
            actionLabel: interview == null ? null : 'REJOINDRE L’APPEL',
            onPressed: interview == null ? null : () {},
          )
        : _ProcessStep.todo(
            title: 'Premier entretien',
            subtitle: 'En cours • Prévu le 05 mars',
            icon: Icons.videocam_outlined,
          );

    final finalStep = current == CandidatureStatut.REFUSEE
        ? _ProcessStep.error(
            title: 'Candidature refusée',
            subtitle: _app.feedbackMessage?.trim().isNotEmpty == true ? _app.feedbackMessage!.trim() : 'Décision finale communiquée',
            icon: Icons.close,
          )
        : finalDone
            ? _ProcessStep.done(
                title: current == CandidatureStatut.CONTRACT_SIGNED ? 'Contrat signé' : 'Évaluation finale',
                subtitle: _app.nextStepLabel?.trim().isNotEmpty == true ? _app.nextStepLabel!.trim() : 'Étape validée',
                icon: current == CandidatureStatut.CONTRACT_SIGNED ? Icons.task_alt : Icons.star_outline,
              )
            : _ProcessStep.todo(
                title: 'Évaluation finale',
                subtitle: 'À venir',
                icon: Icons.auto_awesome_outlined,
              );

    return [applicationReceived, firstInterview, finalStep];
  }

  Future<void> _editDraft() async {
    final fullNameCtrl = TextEditingController(text: _app.userFullName ?? _app.formAnswers['full_name'] ?? '');
    final emailCtrl = TextEditingController(text: _app.userEmail ?? _app.formAnswers['email'] ?? '');
    final phoneCtrl = TextEditingController(text: _app.userPhone ?? _app.formAnswers['phone'] ?? '');
    final motivationCtrl = TextEditingController(text: _app.motivationText ?? '');

    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: _surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.fromLTRB(16, 16, 16, MediaQuery.of(ctx).viewInsets.bottom + 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Modifier le brouillon',
                style: TextStyle(color: _text, fontSize: 16, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 16),
              _sheetInput(controller: fullNameCtrl, label: 'Nom complet'),
              const SizedBox(height: 10),
              _sheetInput(controller: emailCtrl, label: 'Email'),
              const SizedBox(height: 10),
              _sheetInput(controller: phoneCtrl, label: 'Téléphone'),
              const SizedBox(height: 10),
              _sheetInput(controller: motivationCtrl, label: 'Motivation', maxLines: 4),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _accent,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    elevation: 0,
                  ),
                  child: const Text('Enregistrer', style: TextStyle(fontWeight: FontWeight.w800)),
                ),
              ),
            ],
          ),
        );
      },
    );

    if (ok != true) return;

    final updated = ApiClient.updateMyApplicationDraft(
      applicationId: _app.id,
      fullName: fullNameCtrl.text,
      email: emailCtrl.text,
      phone: phoneCtrl.text,
      motivationText: motivationCtrl.text,
    );

    if (!mounted) return;

    if (updated == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Modification refusée.')),
      );
      return;
    }

    setState(() => _app = updated);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Brouillon mis à jour avec succès.')),
    );
  }

  Widget _sheetInput({required TextEditingController controller, required String label, int maxLines = 1}) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      style: const TextStyle(color: _text),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: _muted),
        filled: true,
        fillColor: Colors.white.withOpacity(0.04),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.white.withOpacity(0.06)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.white.withOpacity(0.06)),
        ),
        focusedBorder: const OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(14)),
          borderSide: BorderSide(color: _accent),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        color: _muted,
        fontSize: 11,
        fontWeight: FontWeight.w800,
        letterSpacing: 1,
      ),
    );
  }

  Widget _panel({required Widget child, EdgeInsetsGeometry? padding}) {
    return Container(
      padding: padding ?? const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _border),
      ),
      child: child,
    );
  }

  Widget _divider() => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Divider(height: 1, color: Colors.white.withOpacity(0.05)),
      );

  Widget _detailRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Container(
          width: 26,
          alignment: Alignment.centerLeft,
          child: Icon(icon, color: _accent, size: 16),
        ),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              color: _text,
              fontWeight: FontWeight.w700,
              fontSize: 12.3,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: const TextStyle(
              color: _text,
              fontWeight: FontWeight.w800,
              fontSize: 12.3,
            ),
          ),
        ),
      ],
    );
  }

  String _contractLabel(TypeContrat? type) {
    if (type == null) return '-';
    switch (type) {
      case TypeContrat.CDI:
        return 'CDI';
      case TypeContrat.CDD:
        return 'CDD';
      case TypeContrat.STAGE:
        return 'Stage';
      case TypeContrat.FREELANCE:
        return 'Freelance';
    }
  }

  String _modeLabel(EntretienMode mode) {
    switch (mode) {
      case EntretienMode.VISIO:
        return 'Visio';
      case EntretienMode.PRESENTIEL:
        return 'Présentiel';
      case EntretienMode.TELEPHONE:
        return 'Téléphone';
    }
  }

  String _formatDate(DateTime? date) {
    if (date == null) return '-';
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    return '$day/$month/${date.year}';
  }

  String _formatDateTime(DateTime? date) {
    if (date == null) return '-';
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    return '$day/$month/${date.year} • $hour:$minute';
  }

  _FileMeta _fileMetaFromName(String name) {
    final lower = name.toLowerCase();
    if (lower.endsWith('.pdf')) {
      return const _FileMeta(
        icon: Icons.picture_as_pdf_rounded,
        color: Color(0xFFFF6B6B),
        subtitle: 'Document PDF',
      );
    }
    if (lower.endsWith('.doc') || lower.endsWith('.docx')) {
      return const _FileMeta(
        icon: Icons.description_rounded,
        color: Color(0xFF60A5FA),
        subtitle: 'Document Word',
      );
    }
    return const _FileMeta(
      icon: Icons.insert_drive_file_rounded,
      color: Color(0xFF7C9EFF),
      subtitle: 'Document joint',
    );
  }
}

class _DocumentItem {
  final String roleLabel;
  final String? url;
  final int? extraIndex;

  const _DocumentItem({required this.roleLabel, required this.url, this.extraIndex});
}

class _FileMeta {
  final IconData icon;
  final Color color;
  final String subtitle;

  const _FileMeta({required this.icon, required this.color, required this.subtitle});
}

class _ProcessStep {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color badgeBackground;
  final Color badgeBorder;
  final Color badgeForeground;
  final bool dimmed;
  final String? actionLabel;
  final VoidCallback? onPressed;

  const _ProcessStep({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.badgeBackground,
    required this.badgeBorder,
    required this.badgeForeground,
    required this.dimmed,
    this.actionLabel,
    this.onPressed,
  });

  factory _ProcessStep.done({
    required String title,
    required String subtitle,
    required IconData icon,
  }) {
    return _ProcessStep(
      title: title,
      subtitle: subtitle,
      icon: icon,
      badgeBackground: const Color(0xFF153924),
      badgeBorder: const Color(0xFF2AD27C),
      badgeForeground: const Color(0xFF2AD27C),
      dimmed: false,
    );
  }

  factory _ProcessStep.current({
    required String title,
    required String subtitle,
    required IconData icon,
    String? actionLabel,
    VoidCallback? onPressed,
  }) {
    return _ProcessStep(
      title: title,
      subtitle: subtitle,
      icon: icon,
      badgeBackground: const Color(0xFF1B4275),
      badgeBorder: const Color(0xFF2D9CFF),
      badgeForeground: Colors.white,
      dimmed: false,
      actionLabel: actionLabel,
      onPressed: onPressed,
    );
  }

  factory _ProcessStep.todo({
    required String title,
    required String subtitle,
    required IconData icon,
  }) {
    return _ProcessStep(
      title: title,
      subtitle: subtitle,
      icon: icon,
      badgeBackground: Colors.transparent,
      badgeBorder: const Color(0x33FFFFFF),
      badgeForeground: const Color(0x88FFFFFF),
      dimmed: true,
    );
  }

  factory _ProcessStep.error({
    required String title,
    required String subtitle,
    required IconData icon,
  }) {
    return _ProcessStep(
      title: title,
      subtitle: subtitle,
      icon: icon,
      badgeBackground: const Color(0xFF3A1820),
      badgeBorder: const Color(0xFFFF6B6B),
      badgeForeground: const Color(0xFFFF6B6B),
      dimmed: false,
    );
  }
}


