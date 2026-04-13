import 'package:flutter/material.dart';

import '../../../core/api_client.dart';
import '../../../core/auth_storage.dart';
import '../../../core/candidatures_api.dart';
import '../../../core/users_management_api.dart';
import '../../../models/candidature.dart';
import '../../../models/entretien.dart';
import '../../../models/utilisateur.dart';

class AdminInterviewCreateScreen extends StatefulWidget {
  const AdminInterviewCreateScreen({super.key});

  @override
  State<AdminInterviewCreateScreen> createState() =>
      _AdminInterviewCreateScreenState();
}

class _AdminInterviewCreateScreenState
    extends State<AdminInterviewCreateScreen> {
  static const _bg = Color(0xFF0B141B);
  static const _card = Color(0xFF0E1B24);

  final _msgCtrl = TextEditingController();
  final _searchCtrl = TextEditingController();

  bool _saving = false;
  late Future<_InterviewCreateData> _future;

  String? _selectedCandidatureId;
  EntretienMode _mode = EntretienMode.VISIO;
  DateTime _selectedDate = DateTime.now().add(const Duration(days: 3));
  TimeOfDay _startTime = const TimeOfDay(hour: 9, minute: 0);
  TimeOfDay _endTime = const TimeOfDay(hour: 10, minute: 0);

  final Set<String> _selectedInterviewerIds = {};

  @override
  void dispose() {
    _msgCtrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _future = _loadData();
  }

  Future<_InterviewCreateData> _loadData() async {
    final candidatures = await CandidaturesApi.instance.listAll();
    final currentUser = AuthStorage.currentUser;
    final isManager = AuthStorage.currentUser?.role == UserRole.MANAGER;
    final managerDepartmentId =
        (AuthStorage.currentUser?.departmentId ?? '').trim();
    if (isManager) {
      candidatures.removeWhere((c) {
        final dep = (c.offer?.departmentId?.toString() ?? '').trim();
        return managerDepartmentId.isEmpty || dep != managerDepartmentId;
      });
    }
    candidatures.sort((a, b) => b.appliedAt.compareTo(a.appliedAt));

    List<Utilisateur> recruiters;
    if (isManager) {
      if (currentUser != null) {
        recruiters = [currentUser];
        _selectedInterviewerIds
          ..clear()
          ..add(currentUser.id);
      } else {
        recruiters = const [];
      }
    } else {
      final users = await UsersManagementApi.adminFetchUsers();
      recruiters =
          users
              .where(
                (u) => u.role == UserRole.ADMIN || u.role == UserRole.MANAGER,
              )
              .toList()
            ..sort(
              (a, b) =>
                  ('${a.prenom} ${a.nom}').compareTo('${b.prenom} ${b.nom}'),
            );
    }

    return _InterviewCreateData(
      candidatures: candidatures,
      recruiters: recruiters,
    );
  }

  @override
  Widget build(BuildContext context) {
    final api = ApiClient.instance;
    return FutureBuilder<_InterviewCreateData>(
      future: _future,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Scaffold(
            backgroundColor: _bg,
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (snap.hasError || snap.data == null) {
          return Scaffold(
            backgroundColor: _bg,
            appBar: AppBar(
              backgroundColor: _bg,
              title: const Text(
                'Créer une invitation',
                style: TextStyle(fontWeight: FontWeight.w900),
              ),
            ),
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  'Erreur: ${snap.error}',
                  style: const TextStyle(color: Colors.white70),
                ),
              ),
            ),
          );
        }

        final candidatures = snap.data!.candidatures;
        final recruiters = snap.data!.recruiters;

        Utilisateur? recruiterById(String id) {
          for (final u in recruiters) {
            if (u.id == id) return u;
          }
          return null;
        }

        String candidatureLabel(Candidature c) {
          final name = (c.userFullName ?? '').trim().isEmpty
              ? c.candidatId
              : c.userFullName!.trim();
          final title = c.offer?.titre ?? c.offreId;
          final company = c.offer?.entreprise;
          final right = (company != null && company.trim().isNotEmpty)
              ? ' • $company'
              : '';
          return '$name — $title$right';
        }

        final selectedRecruiters =
            _selectedInterviewerIds
                .map(recruiterById)
                .whereType<Utilisateur>()
                .toList()
              ..sort(
                (a, b) =>
                    ('${a.prenom} ${a.nom}').compareTo('${b.prenom} ${b.nom}'),
              );

        final q = _searchCtrl.text.trim().toLowerCase();
        final suggestions = (q.isEmpty)
            ? <Utilisateur>[]
            : recruiters
                  .where((u) {
                    final hay = '${u.prenom} ${u.nom} ${u.email}'.toLowerCase();
                    return hay.contains(q) &&
                        !_selectedInterviewerIds.contains(u.id);
                  })
                  .take(6)
                  .toList();

        return Scaffold(
          backgroundColor: _bg,
          appBar: AppBar(
            backgroundColor: _bg,
            title: const Text(
              'Créer une invitation',
              style: TextStyle(fontWeight: FontWeight.w900),
            ),
            actions: [
              IconButton(
                tooltip: 'Info',
                onPressed: () => _showInfo(context),
                icon: const Icon(Icons.info_outline),
              ),
            ],
          ),
          body: Stack(
            children: [
              ListView(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 110),
                children: [
                  _stepHeader(),
                  const SizedBox(height: 14),

                  _sectionTitle('CANDIDATURE CONCERNÉE'),
                  const SizedBox(height: 8),
                  _cardBox(
                    child: DropdownButtonFormField<String>(
                      value: _selectedCandidatureId,
                      isExpanded: true,
                      items: candidatures
                          .map(
                            (c) => DropdownMenuItem<String>(
                              value: c.id,
                              child: Text(
                                candidatureLabel(c),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: _saving
                          ? null
                          : (v) => setState(() => _selectedCandidatureId = v),
                      decoration: InputDecoration(
                        hintText: candidatures.isEmpty
                            ? 'Aucune candidature'
                            : 'Sélectionner un candidat…',
                        hintStyle: const TextStyle(
                          color: Colors.white54,
                          fontWeight: FontWeight.w800,
                        ),
                        filled: true,
                        fillColor: Colors.white10,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(color: Colors.white12),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(
                            color: Colors.lightBlueAccent,
                          ),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 12,
                        ),
                      ),
                      dropdownColor: _card,
                      iconEnabledColor: Colors.white70,
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),

                  const SizedBox(height: 16),
                  _sectionTitle('TYPE D\'ENTRETIEN'),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _modeCard(
                          icon: Icons.call,
                          label: 'Téléphone',
                          selected: _mode == EntretienMode.TELEPHONE,
                          onTap: _saving
                              ? null
                              : () => setState(
                                  () => _mode = EntretienMode.TELEPHONE,
                                ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _modeCard(
                          icon: Icons.videocam_rounded,
                          label: 'Vidéo',
                          selected: _mode == EntretienMode.VISIO,
                          onTap: _saving
                              ? null
                              : () =>
                                    setState(() => _mode = EntretienMode.VISIO),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _modeCard(
                          icon: Icons.place_rounded,
                          label: 'Sur site',
                          selected: _mode == EntretienMode.PRESENTIEL,
                          onTap: _saving
                              ? null
                              : () => setState(
                                  () => _mode = EntretienMode.PRESENTIEL,
                                ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(child: _sectionTitle('RECRUTEURS')),
                      TextButton.icon(
                        onPressed: _saving
                            ? null
                            : () => _openRecruitersPicker(context, recruiters),
                        icon: const Icon(Icons.add, size: 18),
                        label: const Text(
                          'Ajouter',
                          style: TextStyle(fontWeight: FontWeight.w900),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  _cardBox(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            if (selectedRecruiters.isEmpty)
                              const Text(
                                'Aucun recruteur sélectionné',
                                style: TextStyle(
                                  color: Colors.white54,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ...selectedRecruiters.map((u) => _recruiterChip(u)),
                          ],
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: _searchCtrl,
                          enabled: !_saving,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                          ),
                          decoration: InputDecoration(
                            hintText: 'Rechercher…',
                            hintStyle: const TextStyle(
                              color: Colors.white54,
                              fontWeight: FontWeight.w800,
                            ),
                            prefixIcon: const Icon(
                              Icons.search,
                              color: Colors.white54,
                            ),
                            filled: true,
                            fillColor: Colors.white10,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: const BorderSide(
                                color: Colors.white12,
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: const BorderSide(
                                color: Colors.lightBlueAccent,
                              ),
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 12,
                            ),
                          ),
                          onChanged: (_) => setState(() {}),
                        ),
                        if (suggestions.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          ...suggestions.map((u) => _suggestionRow(u)),
                        ],
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),
                  _sectionTitle('PLANIFICATION'),
                  const SizedBox(height: 8),
                  _cardBox(
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: _saving ? null : _pickDate,
                                icon: const Icon(Icons.calendar_month_outlined),
                                label: Text(_fmtDate(_selectedDate)),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: _saving
                                    ? null
                                    : () => _pickTime(isStart: true),
                                icon: const Icon(Icons.schedule),
                                label: Text('Debut: ${_fmtTime(_startTime)}'),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: _saving
                                    ? null
                                    : () => _pickTime(isStart: false),
                                icon: const Icon(Icons.schedule_outlined),
                                label: Text('Fin: ${_fmtTime(_endTime)}'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),
                  _sectionTitle('MESSAGE D\'INVITATION'),
                  const SizedBox(height: 8),
                  _cardBox(
                    child: TextField(
                      controller: _msgCtrl,
                      enabled: !_saving,
                      minLines: 4,
                      maxLines: 6,
                      maxLength: 245,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                      decoration: InputDecoration(
                        hintText:
                            'Ajoutez des détails sur le lien de connexion, les documents à préparer ou le déroulement de l’entretien…',
                        hintStyle: const TextStyle(
                          color: Colors.white54,
                          fontWeight: FontWeight.w800,
                        ),
                        filled: true,
                        fillColor: Colors.white10,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(color: Colors.white12),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(
                            color: Colors.lightBlueAccent,
                          ),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 12,
                        ),
                        counterStyle: const TextStyle(
                          color: Colors.white54,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ],
              ),

              // Bouton bas fixe
              Align(
                alignment: Alignment.bottomCenter,
                child: SafeArea(
                  top: false,
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
                    decoration: BoxDecoration(
                      color: _bg.withOpacity(0.95),
                      border: const Border(
                        top: BorderSide(color: Colors.white12),
                      ),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: FilledButton(
                            onPressed: _saving ? null : () => _submit(api),
                            child: _saving
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Text(
                                    "ENVOYER L'INVITATION  >",
                                    style: TextStyle(
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          "Un email de confirmation sera également envoyé aux recruteurs sélectionnés.",
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white54,
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // -------------------- ACTIONS --------------------

  Future<void> _submit(ApiClient api) async {
    if (_selectedCandidatureId == null) {
      _snack('Sélectionne une candidature.');
      return;
    }
    if (_selectedInterviewerIds.isEmpty) {
      _snack('Ajoute au moins un recruteur.');
      return;
    }
    final debut = _combine(_selectedDate, _startTime);
    final fin = _combine(_selectedDate, _endTime);
    if (!fin.isAfter(debut)) {
      _snack('Horaire invalide: la fin doit etre apres le debut.');
      return;
    }

    setState(() => _saving = true);
    try {
      final created = await api.createInvitation(
        candidatureId: _selectedCandidatureId!,
        mode: _mode,
        interviewerIds: _selectedInterviewerIds.toList(),
        messageInvitation: _msgCtrl.text.trim(),
        debut: debut,
        fin: fin,
        statut: EntretienStatut.PLANIFIE,
      );

      if (!mounted) return;
      Navigator.of(context).pop(created.id);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _openRecruitersPicker(
    BuildContext context,
    List<Utilisateur> recruiters,
  ) {
    final search = TextEditingController();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: _card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setLocal) {
            final q = search.text.trim().toLowerCase();
            final list = recruiters.where((u) {
              if (q.isEmpty) return true;
              final hay = '${u.prenom} ${u.nom} ${u.email}'.toLowerCase();
              return hay.contains(q);
            }).toList();

            final maxHeight = MediaQuery.of(ctx).size.height * 0.85;

            return SafeArea(
              top: false,
              child: AnimatedPadding(
                duration: const Duration(milliseconds: 120),
                padding: EdgeInsets.only(
                  bottom: MediaQuery.of(ctx).viewInsets.bottom,
                ),
                child: SizedBox(
                  height: maxHeight,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
                    child: Column(
                      mainAxisSize: MainAxisSize.max,
                      children: [
                        Container(
                          width: 44,
                          height: 5,
                          decoration: BoxDecoration(
                            color: Colors.white24,
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            const Expanded(
                              child: Text(
                                'Ajouter des recruteurs',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 16,
                                ),
                              ),
                            ),
                            IconButton(
                              onPressed: () => Navigator.pop(ctx),
                              icon: const Icon(
                                Icons.close,
                                color: Colors.white70,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: search,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                          ),
                          decoration: InputDecoration(
                            hintText: 'Rechercher…',
                            hintStyle: const TextStyle(
                              color: Colors.white54,
                              fontWeight: FontWeight.w800,
                            ),
                            prefixIcon: const Icon(
                              Icons.search,
                              color: Colors.white54,
                            ),
                            filled: true,
                            fillColor: Colors.white10,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: const BorderSide(
                                color: Colors.white12,
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: const BorderSide(
                                color: Colors.lightBlueAccent,
                              ),
                            ),
                          ),
                          onChanged: (_) => setLocal(() {}),
                        ),
                        const SizedBox(height: 10),
                        Expanded(
                          child: ListView.separated(
                            itemCount: list.length,
                            separatorBuilder: (_, __) =>
                                const Divider(color: Colors.white12, height: 1),
                            itemBuilder: (_, i) {
                              final u = list[i];
                              final checked = _selectedInterviewerIds.contains(
                                u.id,
                              );
                              return ListTile(
                                leading: _avatar(u),
                                title: Text(
                                  '${u.prenom} ${u.nom}'.trim(),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                subtitle: Text(
                                  u.email,
                                  style: const TextStyle(color: Colors.white70),
                                ),
                                trailing: Checkbox(
                                  value: checked,
                                  onChanged: _saving
                                      ? null
                                      : (v) {
                                          setState(() {
                                            if (v == true) {
                                              _selectedInterviewerIds.add(u.id);
                                            } else {
                                              _selectedInterviewerIds.remove(
                                                u.id,
                                              );
                                            }
                                          });
                                          setLocal(() {});
                                        },
                                ),
                                onTap: _saving
                                    ? null
                                    : () {
                                        setState(() {
                                          if (checked) {
                                            _selectedInterviewerIds.remove(
                                              u.id,
                                            );
                                          } else {
                                            _selectedInterviewerIds.add(u.id);
                                          }
                                        });
                                        setLocal(() {});
                                      },
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          height: 48,
                          child: FilledButton(
                            onPressed: () => Navigator.pop(ctx),
                            child: const Text(
                              'Terminer',
                              style: TextStyle(fontWeight: FontWeight.w900),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    ).whenComplete(() => search.dispose());
  }

  // -------------------- WIDGETS --------------------

  Widget _stepHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'ÉTAPE 2: CONFIGURATION',
                style: TextStyle(
                  color: Colors.white54,
                  fontWeight: FontWeight.w900,
                  fontSize: 12,
                ),
              ),
            ),
            const Text(
              '60% complété',
              style: TextStyle(
                color: Colors.white54,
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
            value: 0.6,
            minHeight: 6,
            backgroundColor: Colors.white10,
          ),
        ),
      ],
    );
  }

  Widget _sectionTitle(String text) {
    return Text(
      text,
      style: const TextStyle(
        color: Colors.white54,
        fontWeight: FontWeight.w900,
        fontSize: 12,
      ),
    );
  }

  Widget _cardBox({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white12),
      ),
      child: child,
    );
  }

  Widget _modeCard({
    required IconData icon,
    required String label,
    required bool selected,
    required VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        height: 74,
        decoration: BoxDecoration(
          color: selected ? Colors.lightBlueAccent.withOpacity(0.18) : _card,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? Colors.lightBlueAccent : Colors.white12,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              color: selected ? Colors.lightBlueAccent : Colors.white70,
            ),
            const SizedBox(height: 6),
            Text(
              label,
              style: TextStyle(
                color: selected ? Colors.lightBlueAccent : Colors.white70,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _recruiterChip(Utilisateur u) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white10,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _avatar(u, small: true),
          const SizedBox(width: 8),
          Text(
            '${u.prenom} ${u.nom}'.trim(),
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
              fontSize: 12,
            ),
          ),
          const SizedBox(width: 6),
          InkWell(
            onTap: _saving
                ? null
                : () => setState(() => _selectedInterviewerIds.remove(u.id)),
            child: const Icon(Icons.close, size: 16, color: Colors.white70),
          ),
        ],
      ),
    );
  }

  Widget _suggestionRow(Utilisateur u) {
    return ListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      leading: _avatar(u),
      title: Text(
        '${u.prenom} ${u.nom}'.trim(),
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w900,
        ),
      ),
      subtitle: Text(u.email, style: const TextStyle(color: Colors.white70)),
      trailing: IconButton(
        tooltip: 'Ajouter',
        onPressed: _saving
            ? null
            : () {
                setState(() {
                  _selectedInterviewerIds.add(u.id);
                  _searchCtrl.clear();
                });
              },
        icon: const Icon(
          Icons.add_circle_outline,
          color: Colors.lightBlueAccent,
        ),
      ),
      onTap: _saving
          ? null
          : () {
              setState(() {
                _selectedInterviewerIds.add(u.id);
                _searchCtrl.clear();
              });
            },
    );
  }

  Widget _avatar(Utilisateur u, {bool small = false}) {
    final text = _initials('${u.prenom} ${u.nom}'.trim());
    return CircleAvatar(
      radius: small ? 11 : 18,
      backgroundColor: Colors.white12,
      child: Text(
        text,
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w900,
          fontSize: small ? 10 : 12,
        ),
      ),
    );
  }

  String _initials(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    final a = parts.first.substring(0, 1).toUpperCase();
    final b = (parts.length >= 2) ? parts[1].substring(0, 1).toUpperCase() : '';
    return (a + b).trim();
  }

  // -------------------- HELPERS --------------------

  void _snack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  void _showInfo(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Créer une invitation'),
        content: const Text(
          'Sélectionne la candidature, le type d’entretien et au moins un recruteur, puis envoie l’invitation. '
          'Ensuite tu pourras proposer des créneaux et confirmer le planning.',
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  DateTime _combine(DateTime d, TimeOfDay t) =>
      DateTime(d.year, d.month, d.day, t.hour, t.minute);

  String _fmtDate(DateTime d) {
    String two(int v) => v.toString().padLeft(2, '0');
    return '${two(d.day)}/${two(d.month)}/${d.year}';
  }

  String _fmtTime(TimeOfDay t) {
    final h = t.hour.toString().padLeft(2, '0');
    final m = t.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 3),
    );
    if (picked == null) return;
    setState(() => _selectedDate = picked);
  }

  Future<void> _pickTime({required bool isStart}) async {
    final initial = isStart ? _startTime : _endTime;
    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked == null) return;
    setState(() {
      if (isStart) {
        _startTime = picked;
      } else {
        _endTime = picked;
      }
    });
  }
}

class _InterviewCreateData {
  final List<Candidature> candidatures;
  final List<Utilisateur> recruiters;
  const _InterviewCreateData({
    required this.candidatures,
    required this.recruiters,
  });
}
