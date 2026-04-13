import 'package:flutter/material.dart';

import '../../../core/auth_api.dart';
import '../../../core/api_client.dart';
import '../../../core/auth_storage.dart';
import '../../../core/documents_api.dart';
import '../../../core/file_actions.dart';
import '../../../core/profile_completion.dart';
import '../../../models/utilisateur.dart';
import '../../common/widgets/notification_bell.dart';
import '../../common/widgets/profile_avatar_ring.dart';
import '../../common/widgets/profile_document_tile.dart';
import '../../settings/security_password_screen.dart';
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

  late Future<List<ProfileDocument>> _docsFuture;

  @override
  void initState() {
    super.initState();
    _docsFuture = _loadDocuments();
  }

  Future<List<ProfileDocument>> _loadDocuments() async {
    // On charge depuis le backend pour afficher TOUT (CV + documents),
    // pas seulement ce qui est présent dans /me.
    try {
      final docs = await DocumentsApi.instance.list();
      docs.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));

      // Met à jour le cache local pour que le reste de l'app reste cohérent.
      final current = ApiClient.getMyProfile() ?? AuthStorage.currentUser;
      if (current != null) {
        AuthStorage.updateUser(current.copyWith(documents: docs));
      }

      return docs;
    } catch (_) {
      final current = ApiClient.getMyProfile() ?? AuthStorage.currentUser;
      return current?.documents ?? const <ProfileDocument>[];
    }
  }

  void _reloadDocuments() {
    setState(() {
      _docsFuture = _loadDocuments();
    });
  }

  Future<void> _openSecurity() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const SecurityPasswordScreen()),
    );
  }

  Future<void> _openEdit() async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const CandidateProfileEditScreen()),
    );
    // Quoi qu'il arrive (ajout/suppression), on refresh la liste serveur.
    _reloadDocuments();
  }

  Future<void> _openDoc(ProfileDocument d) async {
    if (d.bytes.isNotEmpty) {
      await FileActions.open(d);
      return;
    }
    try {
      final bytes = await DocumentsApi.instance.downloadBytes(d.id);
      await FileActions.open(d.copyWith(bytes: bytes));
    } catch (_) {}
  }

  Future<void> _downloadDoc(ProfileDocument d) async {
    if (d.bytes.isNotEmpty) {
      await FileActions.download(d);
      return;
    }
    try {
      final bytes = await DocumentsApi.instance.downloadBytes(d.id);
      await FileActions.download(d.copyWith(bytes: bytes));
    } catch (_) {}
  }

  Future<void> _deleteDoc(ProfileDocument d) async {
    try {
      await DocumentsApi.instance.delete(d.id);

      // mise à jour cache local
      final user = ApiClient.getMyProfile() ?? AuthStorage.currentUser;
      if (user != null) {
        final nextDocs = user.documents.where((x) => x.id != d.id).toList();
        AuthStorage.updateUser(user.copyWith(documents: nextDocs));
      }

      // recharge depuis le serveur pour être sûr
      _reloadDocuments();
    } catch (_) {}
  }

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
          NotificationBell(
            onPressed: () => Navigator.pushNamed(context, '/notifications'),
            iconColor: Colors.white70,
          ),
          IconButton(
            tooltip: 'Modifier',
            onPressed: _openEdit,
            icon: const Icon(Icons.edit, color: Colors.white70),
          ),
          IconButton(
            tooltip: 'Déconnexion',
            onPressed: () async {
              await AuthApi.instance.logout();
              if (!mounted) return;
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

                _rowInfo('Lieu de résidence', _strOrDash(user.lieuResidence)),
                const Divider(color: Colors.white12),
                _rowInfo('Date de naissance', _fmtDateOrDash(user.dateNaissance)),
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

          IconButton(
            tooltip: 'Sécurité',
            onPressed: _openSecurity,
            icon: const Icon(Icons.lock_outline, color: Colors.white70),
          ),

          const SizedBox(height: 14),

          _sectionTitle('CV & Documents', onEdit: _openEdit),
          _card(
            child: FutureBuilder<List<ProfileDocument>>(
              future: _docsFuture,
              builder: (context, snap) {
                if (snap.connectionState != ConnectionState.done) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: Center(
                      child: SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    ),
                  );
                }

                if (snap.hasError) {
                  return const Text(
                    'Erreur lors du chargement des documents.',
                    style: TextStyle(color: _muted),
                  );
                }

                final all = snap.data ?? const <ProfileDocument>[];
                if (all.isEmpty) {
                  return const Text('Aucun fichier.', style: TextStyle(color: _muted));
                }

                final cvs = all.where((d) => d.kind == 'cv').toList();
                final docs = all.where((d) => d.kind != 'cv').toList();

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (cvs.isNotEmpty) ...[
                      _subTitle('CV (${cvs.length})'),
                      const SizedBox(height: 8),
                      ...cvs.map((d) {
                        return ProfileDocumentTile(
                          doc: d,
                          onOpen: () => _openDoc(d),
                          onDownload: () => _downloadDoc(d),
                          onDelete: () => _deleteDoc(d),
                        );
                      }).toList(),
                    ],
                    if (docs.isNotEmpty) ...[
                      if (cvs.isNotEmpty) const Divider(color: Colors.white12),
                      _subTitle('Documents (${docs.length})'),
                      const SizedBox(height: 8),
                      ...docs.map((d) {
                        return ProfileDocumentTile(
                          doc: d,
                          onOpen: () => _openDoc(d),
                          onDownload: () => _downloadDoc(d),
                          onDelete: () => _deleteDoc(d),
                        );
                      }).toList(),
                    ],
                  ],
                );
              },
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

  Widget _subTitle(String text) {
    return Text(
      text,
      style: const TextStyle(
        color: Colors.white70,
        fontWeight: FontWeight.w900,
      ),
    );
  }

  String _strOrDash(String? s) => (s == null || s.trim().isEmpty) ? '-' : s.trim();

  String _fmtDateOrDash(DateTime? d) {
    if (d == null) return '-';
    final dd = d.day.toString().padLeft(2, '0');
    final mm = d.month.toString().padLeft(2, '0');
    final yy = d.year.toString();
    return '$dd/$mm/$yy';
  }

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
