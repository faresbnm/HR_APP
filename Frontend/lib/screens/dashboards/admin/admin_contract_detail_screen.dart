import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/api_client.dart';
import '../../../core/auth_storage.dart';
import '../../../core/file_actions.dart';
import '../../../models/candidature.dart';
import '../../../models/contract.dart';
import '../../../models/offre.dart';
import '../../../models/utilisateur.dart';

class AdminContractDetailScreen extends StatefulWidget {
  final String candidatureId;
  const AdminContractDetailScreen({super.key, required this.candidatureId});

  @override
  State<AdminContractDetailScreen> createState() => _AdminContractDetailScreenState();
}

class _AdminContractDetailScreenState extends State<AdminContractDetailScreen> {
  static const _bg = Color(0xFF0B141B);
  static const _card = Color(0xFF101F2A);
  static const _muted = Color(0xFF7D8A97);
  static const _accent = Color(0xFF1FB6FF);

  // -------- Candidate (Utilisateur)
  final _prenomCtrl = TextEditingController();
  final _nomCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _telCtrl = TextEditingController();
  final _ageCtrl = TextEditingController();

  Gender? _gender;
  SituationFamiliale? _situation;
  Degree? _degree;
  bool _hasChildren = false;
  final _childrenCountCtrl = TextEditingController();

  // -------- Candidature
  final _datePostCtrl = TextEditingController();
  final _dateEntretienCtrl = TextEditingController();
  final _salaireProposeCtrl = TextEditingController();
  final _salaireAttenduCtrl = TextEditingController();
  final _sourceCtrl = TextEditingController();
  final _departementCtrl = TextEditingController();
  final _nextStepCtrl = TextEditingController();
  final _feedbackCtrl = TextEditingController();
  final _cvUrlCtrl = TextEditingController();
  final _lmUrlCtrl = TextEditingController();

  bool _quickApply = true;
  String? _recruteurId;
  String? _intervieweurId;
  CandidatureStatut? _stage;

  // -------- Contract
  final _salaryCtrl = TextEditingController();
  final _startCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  ContractStatus _contractStatus = ContractStatus.DRAFT;

  Contract? _contract;

  bool get _isStaff {
    final r = AuthStorage.currentUser?.role;
    return r == UserRole.ADMIN || r == UserRole.MANAGER;
  }

  Candidature? get _cand => ApiClient.getCandidatureById(widget.candidatureId);
  Offre? _offerOf(Candidature c) => ApiClient.getOfferById(c.offreId);
  Utilisateur? _userOf(Candidature c) => ApiClient.getUserById(c.candidatId);

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _prenomCtrl.dispose();
    _nomCtrl.dispose();
    _emailCtrl.dispose();
    _telCtrl.dispose();
    _ageCtrl.dispose();
    _childrenCountCtrl.dispose();

    _datePostCtrl.dispose();
    _dateEntretienCtrl.dispose();
    _salaireProposeCtrl.dispose();
    _salaireAttenduCtrl.dispose();
    _sourceCtrl.dispose();
    _departementCtrl.dispose();
    _nextStepCtrl.dispose();
    _feedbackCtrl.dispose();
    _cvUrlCtrl.dispose();
    _lmUrlCtrl.dispose();

    _salaryCtrl.dispose();
    _startCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  void _load() {
    final c = _cand;
    if (c == null) return;

    final u = _userOf(c);

    // ---- utilisateur
    _prenomCtrl.text = u?.prenom ?? '';
    _nomCtrl.text = u?.nom ?? '';
    _emailCtrl.text = u?.email ?? '';
    _telCtrl.text = u?.telephone ?? '';
    _ageCtrl.text = (u?.age ?? 0).toString();

    _gender = u?.gender;
    _situation = u?.situationFamiliale;
    _degree = u?.degree;
    _hasChildren = u?.childrend ?? false;
    _childrenCountCtrl.text = (u?.nmbrChildren ?? '').toString();

    // ---- candidature
    _recruteurId = c.recruteurId;
    _intervieweurId = c.intervieweurId;
    _quickApply = c.quickApply;
    _stage = c.normalizedStage();

    _datePostCtrl.text = _fmtDate(c.datePostulation);
    _dateEntretienCtrl.text = _fmtDate(c.dateEntretien);

    _salaireProposeCtrl.text = c.salairePropose?.toString() ?? '';
    _salaireAttenduCtrl.text = c.salaireAttendu?.toString() ?? '';
    _sourceCtrl.text = c.source ?? '';
    _departementCtrl.text = c.departement ?? '';
    _nextStepCtrl.text = c.nextStepLabel ?? '';
    _feedbackCtrl.text = c.feedbackMessage ?? '';
    _cvUrlCtrl.text = c.cvUrl ?? '';
    _lmUrlCtrl.text = c.lmUrl ?? '';

    // ---- contract
    final existing = ApiClient.getContractByCandidatureId(c.id);
    _contract = existing;

    if (existing != null) {
      _contractStatus = existing.status;
      _salaryCtrl.text = existing.salaryText ?? '';
      _startCtrl.text = existing.startDateText ?? '';
      _notesCtrl.text = existing.notes ?? '';
    } else {
      _contractStatus = ContractStatus.DRAFT;
      _salaryCtrl.text = '';
      _startCtrl.text = '';
      _notesCtrl.text = '';
    }

    setState(() {});
  }

  bool _canManageContract(Candidature c) {
    final st = c.normalizedStage();
    return st == CandidatureStatut.CONTRACT_PROPOSAL || st == CandidatureStatut.CONTRACT_SIGNED;
  }

  Future<void> _saveAll() async {
    final c = _cand;
    if (c == null) return;

    final u = _userOf(c);
    if (u == null) return;

    final age = int.tryParse(_ageCtrl.text.trim()) ?? u.age;
    final childrenCount = int.tryParse(_childrenCountCtrl.text.trim());

    final updatedUser = ApiClient.adminUpdateUserById(
      userId: u.id,
      prenom: _prenomCtrl.text.trim(),
      nom: _nomCtrl.text.trim(),
      email: _emailCtrl.text.trim(),
      telephone: _telCtrl.text.trim().isEmpty ? null : _telCtrl.text.trim(),
      age: age,
      gender: _gender,
      situationFamiliale: _situation,
      degree: _degree,
      childrend: _hasChildren,
      nmbrChildren: _hasChildren ? childrenCount : null,
    );

    if (updatedUser == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Impossible de sauvegarder le profil candidat')),
      );
      return;
    }

    final salairePropose = int.tryParse(_salaireProposeCtrl.text.trim());
    final salaireAttendu = int.tryParse(_salaireAttenduCtrl.text.trim());
    final datePost = _parseDateFlexible(_datePostCtrl.text.trim());
    final dateEnt = _parseDateFlexible(_dateEntretienCtrl.text.trim());

    final updatedCand = ApiClient.adminUpdateCandidatureDetails(
      candidatureId: c.id,
      statut: _stage,
      recruteurId: _recruteurId?.trim().isEmpty == true ? null : _recruteurId,
      intervieweurId: _intervieweurId?.trim().isEmpty == true ? null : _intervieweurId,
      datePostulation: datePost,
      salairePropose: salairePropose,
      salaireAttendu: salaireAttendu,
      source: _sourceCtrl.text.trim().isEmpty ? null : _sourceCtrl.text.trim(),
      dateEntretien: dateEnt,
      cvUrl: _cvUrlCtrl.text.trim().isEmpty ? null : _cvUrlCtrl.text.trim(),
      lmUrl: _lmUrlCtrl.text.trim().isEmpty ? null : _lmUrlCtrl.text.trim(),
      quickApply: _quickApply,
      departement: _departementCtrl.text.trim().isEmpty ? null : _departementCtrl.text.trim(),
      nextStepLabel: _nextStepCtrl.text.trim().isEmpty ? null : _nextStepCtrl.text.trim(),
      feedbackMessage: _feedbackCtrl.text.trim().isEmpty ? null : _feedbackCtrl.text.trim(),
    );

    if (updatedCand == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Impossible de sauvegarder la candidature')),
      );
      return;
    }

    final canContract = _canManageContract(updatedCand);
    if (canContract) {
      final createdOrUpdated = ApiClient.upsertContractFromCandidature(
        candidatureId: updatedCand.id,
        status: _contractStatus,
        salaryText: _salaryCtrl.text.trim().isEmpty ? null : _salaryCtrl.text.trim(),
        startDateText: _startCtrl.text.trim().isEmpty ? null : _startCtrl.text.trim(),
        notes: _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
      );

      if (createdOrUpdated == null) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Contrat non sauvegardé (statut/permissions)')),
        );
        return;
      }
      _contract = createdOrUpdated;
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Sauvegarde effectuée')),
    );
    Navigator.pop(context, true);
  }

  Future<void> _confirmDeleteContract() async {
    final contract = _contract;
    if (contract == null) return;

    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Supprimer le contrat ?'),
        content: const Text('Cette action est irréversible.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Annuler')),
          ElevatedButton(onPressed: () => Navigator.pop(context, true), child: const Text('Supprimer')),
        ],
      ),
    );

    if (ok != true) return;

    final done = ApiClient.deleteContract(contract.id);
    if (!done) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Suppression impossible')));
      return;
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Contrat supprimé')));
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    if (!_isStaff) {
      return const Scaffold(body: Center(child: Text('Accès refusé')));
    }

    final c = _cand;
    if (c == null) {
      return const Scaffold(body: Center(child: Text('Candidature introuvable')));
    }

    final offer = _offerOf(c);
    final user = _userOf(c);

    final name = '${user?.prenom ?? ''} ${user?.nom ?? ''}'.trim();
    final title = offer?.titre ?? 'Offre';

    final recruiters = ApiClient.getRecruiters();

    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        title: const Text('Dossier candidat', style: TextStyle(fontWeight: FontWeight.w900)),
        actions: [
          if (_contract != null)
            IconButton(
              tooltip: 'Supprimer le contrat',
              onPressed: _confirmDeleteContract,
              icon: const Icon(Icons.delete_outline),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
        children: [
          _infoHeader(
            name: name.isEmpty ? 'Candidat' : name,
            jobTitle: title,
            c: c,
          ),
          const SizedBox(height: 12),

          _sectionTitle('PROFIL CANDIDAT (Utilisateur)'),
          _candidateCard(),
          const SizedBox(height: 12),

          _sectionTitle('INFOS CANDIDATURE (Candidature)'),
          _candidatureCard(recruiters),
          const SizedBox(height: 12),

          _sectionTitle('CONTRAT (création/modif)'),
          if (_canManageContract(c)) _contractCard() else _contractLockedCard(),
          const SizedBox(height: 12),

          SizedBox(
            height: 48,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: _accent,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              onPressed: _saveAll,
              icon: const Icon(Icons.save_outlined),
              label: const Text('Enregistrer'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String t) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(t, style: const TextStyle(color: Colors.white60, fontSize: 12)),
    );
  }

  Widget _infoHeader({required String name, required String jobTitle, required Candidature c}) {
    return Container(
      decoration: BoxDecoration(color: _card, borderRadius: BorderRadius.circular(22)),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text(jobTitle, style: const TextStyle(color: _muted)),
          const SizedBox(height: 8),
          Text('Candidature: ${c.id}', style: const TextStyle(color: Colors.white70)),
        ],
      ),
    );
  }

  // ------------------- Candidate UI
  Widget _candidateCard() {
    return Container(
      decoration: BoxDecoration(color: _card, borderRadius: BorderRadius.circular(22)),
      padding: const EdgeInsets.all(14),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _prenomCtrl,
                  decoration: const InputDecoration(labelText: 'Prénom'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _nomCtrl,
                  decoration: const InputDecoration(labelText: 'Nom'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _emailCtrl,
            decoration: const InputDecoration(labelText: 'Email'),
            keyboardType: TextInputType.emailAddress,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _telCtrl,
                  decoration: const InputDecoration(labelText: 'Téléphone'),
                  keyboardType: TextInputType.phone,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _ageCtrl,
                  decoration: const InputDecoration(labelText: 'Âge'),
                  keyboardType: TextInputType.number,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<Gender?>(
                  value: _gender,
                  decoration: const InputDecoration(labelText: 'Genre'),
                  items: const [
                    DropdownMenuItem(value: null, child: Text('—')),
                    DropdownMenuItem(value: Gender.M, child: Text('M')),
                    DropdownMenuItem(value: Gender.F, child: Text('F')),
                  ],
                  onChanged: (v) => setState(() => _gender = v),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: DropdownButtonFormField<Degree?>(
                  value: _degree,
                  decoration: const InputDecoration(labelText: 'Diplôme'),
                  items: const [
                    DropdownMenuItem(value: null, child: Text('—')),
                    DropdownMenuItem(value: Degree.BAC, child: Text('BAC')),
                    DropdownMenuItem(value: Degree.LICENCE, child: Text('LICENCE')),
                    DropdownMenuItem(value: Degree.MASTER, child: Text('MASTER')),
                    DropdownMenuItem(value: Degree.DOCTORAT, child: Text('DOCTORAT')),
                    DropdownMenuItem(value: Degree.AUTRE, child: Text('AUTRE')),
                  ],
                  onChanged: (v) => setState(() => _degree = v),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          DropdownButtonFormField<SituationFamiliale?>(
            value: _situation,
            decoration: const InputDecoration(labelText: 'Situation familiale'),
            items: const [
              DropdownMenuItem(value: null, child: Text('—')),
              DropdownMenuItem(value: SituationFamiliale.CELIBATAIRE, child: Text('Célibataire')),
              DropdownMenuItem(value: SituationFamiliale.MARIE, child: Text('Marié')),
              DropdownMenuItem(value: SituationFamiliale.DIVORCE, child: Text('Divorcé')),
              DropdownMenuItem(value: SituationFamiliale.VEUF, child: Text('Veuf')),
              DropdownMenuItem(value: SituationFamiliale.AUTRE, child: Text('Autre')),
            ],
            onChanged: (v) => setState(() => _situation = v),
          ),

          const SizedBox(height: 12),
          SwitchListTile(
            value: _hasChildren,
            onChanged: (v) => setState(() {
              _hasChildren = v;
              if (!v) _childrenCountCtrl.text = '';
            }),
            title: const Text('A des enfants ?'),
            contentPadding: EdgeInsets.zero,
          ),
          if (_hasChildren) ...[
            const SizedBox(height: 8),
            TextField(
              controller: _childrenCountCtrl,
              decoration: const InputDecoration(labelText: 'Nombre d’enfants'),
              keyboardType: TextInputType.number,
            ),
          ],
        ],
      ),
    );
  }

  // ------------------- Candidature UI
  Widget _candidatureCard(List<Utilisateur> recruiters) {
    return Container(
      decoration: BoxDecoration(color: _card, borderRadius: BorderRadius.circular(22)),
      padding: const EdgeInsets.all(14),
      child: Column(
        children: [
          DropdownButtonFormField<CandidatureStatut>(
            value: _stage ?? CandidatureStatut.ENVOYEE,
            decoration: const InputDecoration(labelText: 'Statut candidature'),
            items: const [
              DropdownMenuItem(value: CandidatureStatut.ENVOYEE, child: Text('Envoyée')),
              DropdownMenuItem(value: CandidatureStatut.QUALIFICATION_INTERNE, child: Text('Qualification interne')),
              DropdownMenuItem(value: CandidatureStatut.FIRST_INTERVIEW, child: Text('First interview')),
              DropdownMenuItem(value: CandidatureStatut.SECOND_INTERVIEW, child: Text('Second interview')),
              DropdownMenuItem(value: CandidatureStatut.CONTRACT_PROPOSAL, child: Text('Offre envoyée')),
              DropdownMenuItem(value: CandidatureStatut.CONTRACT_SIGNED, child: Text('Signé')),
              DropdownMenuItem(value: CandidatureStatut.REFUSEE, child: Text('Refusée')),
            ],
            onChanged: (v) => setState(() => _stage = v),
          ),
          const SizedBox(height: 12),

          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String?>(
                  value: _recruteurId,
                  decoration: const InputDecoration(labelText: 'Recruteur'),
                  items: [
                    const DropdownMenuItem(value: null, child: Text('—')),
                    ...recruiters.map((u) {
                      final label = '${u.prenom} ${u.nom}'.trim();
                      return DropdownMenuItem(value: u.id, child: Text(label.isEmpty ? u.email : label));
                    }),
                  ],
                  onChanged: (v) => setState(() => _recruteurId = v),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: DropdownButtonFormField<String?>(
                  value: _intervieweurId,
                  decoration: const InputDecoration(labelText: 'Intervieweur'),
                  items: [
                    const DropdownMenuItem(value: null, child: Text('—')),
                    ...recruiters.map((u) {
                      final label = '${u.prenom} ${u.nom}'.trim();
                      return DropdownMenuItem(value: u.id, child: Text(label.isEmpty ? u.email : label));
                    }),
                  ],
                  onChanged: (v) => setState(() => _intervieweurId = v),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _datePostCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Date postulation',
                    hintText: 'YYYY-MM-DD ou DD/MM/YYYY',
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _dateEntretienCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Date entretien',
                    hintText: 'YYYY-MM-DD ou DD/MM/YYYY',
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _salaireProposeCtrl,
                  decoration: const InputDecoration(labelText: 'Salaire proposé'),
                  keyboardType: TextInputType.number,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _salaireAttenduCtrl,
                  decoration: const InputDecoration(labelText: 'Salaire attendu'),
                  keyboardType: TextInputType.number,
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _departementCtrl,
                  decoration: const InputDecoration(labelText: 'Département'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _sourceCtrl,
                  decoration: const InputDecoration(labelText: 'Source'),
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),
          SwitchListTile(
            value: _quickApply,
            onChanged: (v) => setState(() => _quickApply = v),
            title: const Text('Quick apply'),
            contentPadding: EdgeInsets.zero,
          ),

          const SizedBox(height: 12),
          TextField(
            controller: _nextStepCtrl,
            decoration: const InputDecoration(labelText: 'Next step label'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _feedbackCtrl,
            maxLines: 3,
            decoration: const InputDecoration(labelText: 'Feedback message'),
          ),

          // ✅ ICI: CV/LM + BOUTONS Voir/Télécharger
          const SizedBox(height: 12),
          _docFieldRow('CV', _cvUrlCtrl),
          const SizedBox(height: 12),
          _docFieldRow('LM', _lmUrlCtrl),
        ],
      ),
    );
  }

  // ------------------- Doc helpers (mock://doc + http url)
  Future<void> _openDoc(String label, String? url) async {
    if (url == null || url.trim().isEmpty) return;

    final mockDoc = ApiClient.getMockDocFromUrl(url);
    if (mockDoc != null) {
      await FileActions.open(mockDoc);
      return;
    }

    final uri = Uri.tryParse(url);
    if (uri != null && await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      await FileActions.copyToClipboard(url);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$label: lien copié')),
      );
    }
  }

  Future<void> _downloadDoc(String label, String? url) async {
    if (url == null || url.trim().isEmpty) return;

    final mockDoc = ApiClient.getMockDocFromUrl(url);
    if (mockDoc != null) {
      await FileActions.download(mockDoc);
      return;
    }

    final uri = Uri.tryParse(url);
    if (uri != null && await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      await FileActions.copyToClipboard(url);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$label: lien copié')),
      );
    }
  }

  Widget _docFieldRow(String label, TextEditingController ctrl) {
    return AnimatedBuilder(
      animation: ctrl,
      builder: (context, _) {
        final url = ctrl.text.trim();
        final hasFile = url.isNotEmpty;

        return Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white10,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            children: [
              TextField(
                controller: ctrl,
                decoration: InputDecoration(
                  labelText: '$label URL',
                  hintText: 'mock://doc/... ou https://...',
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  const Icon(Icons.description_outlined, color: Colors.white70),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      hasFile ? '$label disponible' : 'Aucun fichier',
                      style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.w700),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 10),
                  TextButton.icon(
                    onPressed: hasFile ? () => _openDoc(label, url) : null,
                    icon: const Icon(Icons.visibility, size: 18),
                    label: const Text('Voir'),
                  ),
                  const SizedBox(width: 6),
                  TextButton.icon(
                    onPressed: hasFile ? () => _downloadDoc(label, url) : null,
                    icon: const Icon(Icons.download, size: 18),
                    label: const Text('Télécharger'),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  // ------------------- Contract UI
  Widget _contractLockedCard() {
    return Container(
      decoration: BoxDecoration(color: _card, borderRadius: BorderRadius.circular(22)),
      padding: const EdgeInsets.all(14),
      child: const Text(
        'Contrat disponible uniquement à partir de CONTRACT_PROPOSAL / CONTRACT_SIGNED',
        style: TextStyle(color: Colors.white70),
      ),
    );
  }

  Widget _contractCard() {
    return Container(
      decoration: BoxDecoration(color: _card, borderRadius: BorderRadius.circular(22)),
      padding: const EdgeInsets.all(14),
      child: Column(
        children: [
          DropdownButtonFormField<ContractStatus>(
            value: _contractStatus,
            decoration: const InputDecoration(labelText: 'Statut du contrat'),
            items: const [
              DropdownMenuItem(value: ContractStatus.DRAFT, child: Text('Brouillon')),
              DropdownMenuItem(value: ContractStatus.SIGNED, child: Text('Signé')),
              DropdownMenuItem(value: ContractStatus.CANCELLED, child: Text('Annulé')),
            ],
            onChanged: (v) => setState(() => _contractStatus = v ?? ContractStatus.DRAFT),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _salaryCtrl,
            decoration: const InputDecoration(
              labelText: 'Salaire (texte)',
              hintText: 'Ex: 60k-70k / mois / brut ...',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _startCtrl,
            decoration: const InputDecoration(
              labelText: 'Date de début (texte)',
              hintText: 'Ex: 01/03/2026',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _notesCtrl,
            maxLines: 4,
            decoration: const InputDecoration(
              labelText: 'Notes',
              hintText: 'Clauses / remarques...',
            ),
          ),
        ],
      ),
    );
  }

  // ------------------- Helpers
  String _fmtDate(DateTime? d) {
    if (d == null) return '';
    final y = d.year.toString().padLeft(4, '0');
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '$y-$m-$day';
  }

  DateTime? _parseDateFlexible(String s) {
    if (s.trim().isEmpty) return null;

    final iso = DateTime.tryParse(s);
    if (iso != null) return iso;

    final parts = s.split('/');
    if (parts.length == 3) {
      final dd = int.tryParse(parts[0]);
      final mm = int.tryParse(parts[1]);
      final yy = int.tryParse(parts[2]);
      if (dd != null && mm != null && yy != null) {
        return DateTime(yy, mm, dd);
      }
    }
    return null;
  }
}
