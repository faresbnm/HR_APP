import 'package:flutter/material.dart';

import '../../../core/api_client.dart';
import '../../../core/auth_storage.dart';
import '../../../core/file_actions.dart';
import '../../../core/profile_completion.dart';

import '../../../models/utilisateur.dart';

import '../../common/widgets/profile_avatar_ring.dart';
import '../../common/widgets/profile_document_tile.dart';
import 'candidate_profile_edit_screen.dart';

class CandidateProfile extends StatefulWidget {
  const CandidateProfile({super.key});

  @override
  State<CandidateProfile> createState() => _CandidateProfileState();
}

class _CandidateProfileState extends State<CandidateProfile> {
  static const _bg = Color(0xFF0B141B);
  static const _accent = Color(0xFF1FB6FF);
  static const _muted = Color(0xFF7D8A97);

  @override
  Widget build(BuildContext context) {
    final user = ApiClient.getMyProfile() ?? AuthStorage.currentUser;

    if (user == null) {
      return const Scaffold(
        backgroundColor: _bg,
        body: Center(
          child: Text(
            'Utilisateur introuvable.',
            style: TextStyle(color: _muted),
          ),
        ),
      );
    }

    final percent = ProfileCompletion.percent(user);
    final progressLabel = (percent >= 100) ? 'Complet' : 'Bientôt complet';

    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 18),
          onPressed: () => Navigator.maybePop(context),
        ),
        title: const Text('Profil Candidat'),
        actions: [
          IconButton(
            tooltip: 'Modifier',
            onPressed: _openEdit,
            icon: const Icon(Icons.edit, color: Colors.white70),
          ),
          IconButton(
            tooltip: 'Déconnexion',
            onPressed: () {
              AuthStorage.logout();
              Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
            },
            icon: const Icon(Icons.logout, color: Colors.white70),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
        children: [
          Center(
            child: Column(
              children: [
                ProfileAvatarRing(
                  avatarBytes: user.avatarBytes,
                  initials: _initials(user),
                  percent: percent,
                  size: 102,
                ),
                const SizedBox(height: 10),
                Text(
                  '${user.prenom} ${user.nom}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),

                // ✅ On ne montre plus "Titre / jobTitle" ici
              ],
            ),
          ),

          const SizedBox(height: 16),

          _card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Text(
                      'Complétude du profil',
                      style: TextStyle(
                        color: Colors.white70,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '$percent% • $progressLabel',
                      style: const TextStyle(
                        color: _accent,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: percent / 100.0,
                    minHeight: 8,
                    backgroundColor: Colors.white10,
                    valueColor: const AlwaysStoppedAnimation<Color>(_accent),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          _sectionTitle('Informations Personnelles', onEdit: _openEdit),
          _card(
            child: Column(
              children: [
                _rowInfo('Nom', user.nom),
                const Divider(color: Colors.white12),
                _rowInfo('Prénom', user.prenom),
                const Divider(color: Colors.white12),
                _rowInfo('Email', user.email),
                const Divider(color: Colors.white12),
                _rowInfo('Téléphone', _strOrDash(user.telephone)),
                const Divider(color: Colors.white12),
                _rowInfo('Âge', (user.age > 0) ? '${user.age}' : '-'),
                const Divider(color: Colors.white12),
                _rowInfo('Diplôme', _degreeLabel(user.degree)),
                const Divider(color: Colors.white12),
                _rowInfo('Genre', _genderLabel(user.gender)),
                const Divider(color: Colors.white12),
                _rowInfo('Situation familiale', _situationLabel(user.situationFamiliale)),
                const Divider(color: Colors.white12),
                _rowInfo('Enfants', user.childrend ? 'Oui' : 'Non'),
                if (user.childrend) ...[
                  const Divider(color: Colors.white12),
                  _rowInfo(
                    'Nombre d’enfants',
                    (user.nmbrChildren != null && user.nmbrChildren! >= 0) ? '${user.nmbrChildren}' : '-',
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(height: 14),

          _sectionTitle('CV & Documents', onEdit: _openEdit),
          _card(
            child: user.documents.isEmpty
                ? const Text('Aucun document.', style: TextStyle(color: _muted))
                : Column(
                    children: user.documents.map((d) {
                      return ProfileDocumentTile(
                        doc: d,
                        onOpen: () => FileActions.open(d),
                        onDownload: () => FileActions.download(d),
                        onDelete: () => setState(() => ApiClient.removeMyDocument(d.id)),
                      );
                    }).toList(),
                  ),
          ),

          const SizedBox(height: 14),

          _sectionTitle('Expériences', onEdit: _openEdit),
          _card(
            child: user.experiences.isEmpty
                ? const Text('Aucune expérience.', style: TextStyle(color: _muted))
                : Column(
                    children: user.experiences.map((e) {
                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white10,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.white12),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.work_outline, color: Colors.white70, size: 18),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                e,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
          ),
        ],
      ),
    );
  }

  String _strOrDash(String? s) => (s == null || s.trim().isEmpty) ? '-' : s.trim();

  String _genderLabel(Gender? g) {
    if (g == null) return '-';
    switch (g) {
      case Gender.M:
        return 'M';
      case Gender.F:
        return 'F';
    }
  }

  String _situationLabel(SituationFamiliale? s) {
    if (s == null) return '-';
    switch (s) {
      case SituationFamiliale.CELIBATAIRE:
        return 'Célibataire';
      case SituationFamiliale.MARIE:
        return 'Marié';
      case SituationFamiliale.DIVORCE:
        return 'Divorcé';
      case SituationFamiliale.VEUF:
        return 'Veuf';
      case SituationFamiliale.AUTRE:
        return 'Autre';
    }
  }

  String _degreeLabel(Degree? d) {
    if (d == null) return '-';
    switch (d) {
      case Degree.BAC:
        return 'Bac';
      case Degree.LICENCE:
        return 'Licence';
      case Degree.MASTER:
        return 'Master';
      case Degree.DOCTORAT:
        return 'Doctorat';
      case Degree.AUTRE:
        return 'Autre';
    }
  }

  Future<void> _openEdit() async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const CandidateProfileEditScreen()),
    );
    if (changed == true) setState(() {});
  }

  Widget _sectionTitle(String title, {required VoidCallback onEdit}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
            ),
          ),
          const Spacer(),
          IconButton(
            onPressed: onEdit,
            icon: const Icon(Icons.edit, color: Colors.white70, size: 18),
          ),
        ],
      ),
    );
  }

  Widget _card({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF101F2A),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white12),
      ),
      child: child,
    );
  }

  Widget _rowInfo(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 160,
          child: Text(
            label,
            style: const TextStyle(
              color: _muted,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.left,
            style: const TextStyle(
              color: Colors.white70,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );
  }

  String _initials(Utilisateur user) {
    final a = user.prenom.isNotEmpty ? user.prenom[0] : 'U';
    final b = user.nom.isNotEmpty ? user.nom[0] : 'U';
    return (a + b).toUpperCase();
  }
}
