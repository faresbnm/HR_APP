import 'dart:async';
import 'dart:typed_data';

import '../models/utilisateur.dart';
import '../models/offre.dart';
import '../models/candidature.dart';
import '../models/entretien.dart';
import 'auth_storage.dart';
import 'profile_completion.dart';

enum OfferSort { recent, salaryDesc, salaryAsc, titleAZ }

class OfferAlert {
  final String id;
  final String userId;
  final String name;
  final String? query;
  final String? lieu;
  final ModeTravail? modeTravail;
  final TypeContrat? typeContrat;
  final String? categorie;
  final int? minSalaireK;
  bool enabled;
  final DateTime createdAt;

  OfferAlert({
    required this.id,
    required this.userId,
    required this.name,
    this.query,
    this.lieu,
    this.modeTravail,
    this.typeContrat,
    this.categorie,
    this.minSalaireK,
    this.enabled = true,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();
}

class ApiClient {
  // ---------------------------
  // Mock Data
  // ---------------------------
  static final List<Utilisateur> _users = [
    Utilisateur(
      id: '1',
      nom: 'Candidat',
      prenom: 'Test',
      email: 'candidat@test.com',
      role: UserRole.CANDIDAT,
      age: 25,
      telephone: '',
      jobTitle: '',
      gender: null,
      situationFamiliale: null,
      childrend: false,
      nmbrChildren: null,
      degree: null,
    ),
    Utilisateur(
      id: '2',
      nom: 'Employe',
      prenom: 'Test',
      email: 'employe@test.com',
      role: UserRole.EMPLOYE,
      age: 30,
      telephone: '',
      jobTitle: '',
      gender: null,
      situationFamiliale: null,
      childrend: false,
      nmbrChildren: null,
      degree: null,
    ),
    Utilisateur(
      id: '3',
      nom: 'Manager',
      prenom: 'Test',
      email: 'manager@test.com',
      role: UserRole.MANAGER,
      age: 35,
      telephone: '',
      jobTitle: '',
      gender: null,
      situationFamiliale: null,
      childrend: false,
      nmbrChildren: null,
      degree: null,
    ),
    Utilisateur(
      id: '4',
      nom: 'Admin',
      prenom: 'Test',
      email: 'admin@test.com',
      role: UserRole.ADMIN,
      age: 40,
      telephone: '',
      jobTitle: '',
      gender: null,
      situationFamiliale: null,
      childrend: false,
      nmbrChildren: null,
      degree: null,
    ),
  ];

  // ---------------------------
  // OFFRES / CANDIDATURES / ENTRETIENS
  // ---------------------------

  // ✅ OFFRES (au moins 1 avec champs internes pour tester)
  static final List<Offre> _offers = [
    Offre(
      id: 'o1',
      titre: 'Senior Product Designer',
      description: 'Conception produit, design system, collaboration avec PM & dev.',
      entreprise: 'Google',
      lieu: 'Paris, FR',
      modeTravail: ModeTravail.HYBRIDE,
      competences: ['Figma', 'Design System', 'UX Research'],
      statut: OffreStatut.PUBLIEE,
      categorie: 'Design',
      typeContrat: TypeContrat.CDI,
      tempsTravail: TempsTravail.TEMPS_PLEIN,
      salaireMinK: 65,
      salaireMaxK: 85,
      datePublication: DateTime.now().subtract(const Duration(hours: 2)),

      // internes
      department: 'Design',
      recruiter: 'admin@test.com',
      interviewers: ['manager@test.com'],
      companySize: '1000+',
      openings: 2,
      internalNotes: 'Priorité Q1',
    ),
    Offre(
      id: 'o2',
      titre: 'Développeur Fullstack JS',
      description: 'Développement web, APIs, qualité et performance.',
      entreprise: 'Spotify',
      lieu: 'Remote',
      modeTravail: ModeTravail.REMOTE,
      competences: ['Node.js', 'React', 'SQL'],
      statut: OffreStatut.PUBLIEE,
      categorie: 'Tech',
      typeContrat: TypeContrat.CDI,
      tempsTravail: TempsTravail.TEMPS_PLEIN,
      salaireMinK: 55,
      salaireMaxK: 70,
      datePublication: DateTime.now().subtract(const Duration(hours: 5)),
    ),
    Offre(
      id: 'o3',
      titre: 'Growth Manager',
      description: 'Acquisition, funnels, expérimentation, analytics.',
      entreprise: 'Airbnb',
      lieu: 'Lyon, FR',
      modeTravail: ModeTravail.HYBRIDE,
      competences: ['SEO', 'Ads', 'Analytics'],
      statut: OffreStatut.PUBLIEE,
      categorie: 'Marketing',
      typeContrat: TypeContrat.CDI,
      tempsTravail: TempsTravail.TEMPS_PLEIN,
      salaireMinK: 48,
      salaireMaxK: 60,
      datePublication: DateTime.now().subtract(const Duration(days: 1, hours: 3)),
    ),
    Offre(
      id: 'o4',
      titre: 'Ingénieur DevOps',
      description: 'Kubernetes, CI/CD, observabilité.',
      entreprise: 'Digiwevs',
      lieu: 'Alger, DZ',
      modeTravail: ModeTravail.HYBRIDE,
      competences: ['Kubernetes', 'Docker', 'CI/CD'],
      statut: OffreStatut.PUBLIEE,
      categorie: 'Tech',
      typeContrat: TypeContrat.CDI,
      salaireMinK: 50,
      salaireMaxK: 65,
      datePublication: DateTime.now().subtract(const Duration(days: 3)),
    ),
    Offre(
      id: 'o5',
      titre: 'UI/UX Designer',
      description: 'Maquettes, tests utilisateurs, prototypage.',
      entreprise: 'Digiwevs',
      lieu: 'Oran, DZ',
      modeTravail: ModeTravail.PRESENTIEL,
      competences: ['Figma', 'Wireframes', 'Prototyping'],
      statut: OffreStatut.PUBLIEE,
      categorie: 'Design',
      typeContrat: TypeContrat.CDD,
      salaireMinK: 35,
      salaireMaxK: 45,
      datePublication: DateTime.now().subtract(const Duration(days: 6)),
    ),
    // non publiée (test)
    Offre(
      id: 'o6',
      titre: 'Offre Interne Secrète',
      description: 'Projet confidentiel.',
      entreprise: 'Digiwevs',
      lieu: 'Paris',
      modeTravail: ModeTravail.PRESENTIEL,
      competences: ['Secret'],
      statut: OffreStatut.BROUILLON,

      // internes
      department: 'R&D',
      recruiter: 'admin@test.com',
      interviewers: ['manager@test.com'],
      companySize: '50-200',
      openings: 1,
      internalNotes: 'Ne pas afficher aux candidats',
    ),
  ];

  static final List<Candidature> _applications = [
    Candidature(
      id: 'c1',
      offreId: 'o1',
      candidatId: '1',
      statut: CandidatureStatut.EN_REVISION,
      appliedAt: DateTime.now().subtract(const Duration(days: 3)),
      stepCurrent: 2,
      stepTotal: 5,
      nextStepLabel: 'Entretien technique',
    ),
    Candidature(
      id: 'c2',
      offreId: 'o2',
      candidatId: '1',
      statut: CandidatureStatut.ENVOYEE,
      appliedAt: DateTime.now().subtract(const Duration(days: 5)),
      stepCurrent: 1,
      stepTotal: 5,
      nextStepLabel: 'Screening RH',
    ),
    Candidature(
      id: 'c3',
      offreId: 'o1',
      candidatId: '2',
      statut: CandidatureStatut.ENTRETIEN,
      appliedAt: DateTime.now().subtract(const Duration(days: 2)),
      stepCurrent: 4,
      stepTotal: 5,
      nextStepLabel: 'Entretien final',
    ),
    Candidature(
      id: 'c4',
      offreId: 'o3',
      candidatId: '2',
      statut: CandidatureStatut.ACCEPTEE,
      appliedAt: DateTime.now().subtract(const Duration(days: 9)),
      stepCurrent: 5,
      stepTotal: 5,
      nextStepLabel: 'Onboarding',
    ),
    Candidature(
      id: 'c5',
      offreId: 'o4',
      candidatId: '1',
      statut: CandidatureStatut.REFUSEE,
      appliedAt: DateTime.now().subtract(const Duration(days: 8)),
      stepCurrent: 2,
      stepTotal: 5,
      feedbackMessage:
          "Merci pour votre intérêt. Après examen de votre profil, nous avons décidé de ne pas poursuivre votre candidature pour ce poste.",
    ),
  ];

  static final List<Entretien> _interviews = [
    Entretien(
      id: 'e1',
      candidatureId: 'c3',
      debut: DateTime.now().add(const Duration(days: 2)),
      fin: DateTime.now().add(const Duration(days: 2, hours: 1)),
      mode: EntretienMode.VISIO,
      lienOuLieu: 'https://zoom.us/j/123',
      statut: EntretienStatut.PLANIFIE,
    ),
    Entretien(
      id: 'e2',
      candidatureId: 'c1',
      debut: DateTime.now().subtract(const Duration(days: 1)),
      fin: DateTime.now().subtract(const Duration(days: 1)).add(const Duration(hours: 1)),
      mode: EntretienMode.PRESENTIEL,
      lienOuLieu: 'Bureau 402, Paris',
      statut: EntretienStatut.TERMINE,
    ),
    Entretien(
      id: 'e3',
      candidatureId: 'c2',
      debut: DateTime.now().add(const Duration(days: 5)),
      fin: DateTime.now().add(const Duration(days: 5, hours: 1)),
      mode: EntretienMode.TELEPHONE,
      lienOuLieu: '+33 6 00 00 00 00',
      statut: EntretienStatut.PLANIFIE,
    ),
  ];

  // Favoris offres (par user)
  static final Map<String, Set<String>> _favoritesByUser = {};
  static Set<String> _favSet(String userId) =>
      _favoritesByUser.putIfAbsent(userId, () => <String>{});

  // Favoris candidatures (par user)
  static final Map<String, Set<String>> _favoriteApplicationsByUser = {};
  static Set<String> _favAppSet(String userId) =>
      _favoriteApplicationsByUser.putIfAbsent(userId, () => <String>{});

  // Alertes (par user)
  static final Map<String, List<OfferAlert>> _alertsByUser = {};
  static List<OfferAlert> _alertList(String userId) =>
      _alertsByUser.putIfAbsent(userId, () => <OfferAlert>[]);

  // ---------------------------
  // Auth Methods
  // ---------------------------
  static Future<Utilisateur?> login(String email, String password) async {
    await Future.delayed(const Duration(milliseconds: 400));

    final e = email.trim().toLowerCase();
    final p = password.trim();

    if (p != 'Test1234') return null;

    Utilisateur? user;
    for (final u in _users) {
      if (u.email.trim().toLowerCase() == e) {
        user = u;
        break;
      }
    }
    if (user == null) return null;

    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final role = user.role.toString().split('.').last;

    await AuthStorage.saveTokens(
      'mock_access_${role}_$timestamp',
      'mock_refresh_${role}_$timestamp',
    );
    await AuthStorage.saveUser(user);

    return user;
  }

  // ---------------------------
  // Offer Methods (CORRIGÉES)
  // ---------------------------

  // ✅ helpers
  static bool _isStaffRole(UserRole? r) =>
      r == UserRole.ADMIN || r == UserRole.MANAGER;

  static bool _isPublicRole(UserRole? r) =>
      r == UserRole.CANDIDAT || r == UserRole.EMPLOYE;

  // ✅ getOffers(): candidat voit seulement PUBLIEE
  static List<Offre> getOffers() {
    final role = AuthStorage.currentUser?.role;
    if (_isPublicRole(role)) {
      return _offers.where((o) => o.statut == OffreStatut.PUBLIEE).toList();
    }
    return List<Offre>.from(_offers);
  }

  // ✅ getOfferById(): candidat ne peut pas ouvrir une offre non publiée
  static Offre? getOfferById(String offerId) {
    final role = AuthStorage.currentUser?.role;
    try {
      final o = _offers.firstWhere((x) => x.id == offerId);
      if (_isPublicRole(role) && o.statut != OffreStatut.PUBLIEE) return null;
      return o;
    } catch (_) {
      return null;
    }
  }

  // (optionnel mais safe) : seul staff peut ajouter
  static bool addOffer(Offre offer) {
    final role = AuthStorage.currentUser?.role;
    if (!_isStaffRole(role)) return false;
    _offers.add(offer);
    return true;
  }

  // ✅ updateOffer(): seul staff
  static bool updateOffer(Offre offer) {
    final role = AuthStorage.currentUser?.role;
    if (!_isStaffRole(role)) return false;

    final idx = _offers.indexWhere((o) => o.id == offer.id);
    if (idx == -1) return false;

    _offers[idx] = offer;
    return true;
  }

  // ✅ setOfferStatus(): seul staff
  static bool setOfferStatus(String offerId, OffreStatut statut) {
    final role = AuthStorage.currentUser?.role;
    if (!_isStaffRole(role)) return false;

    final idx = _offers.indexWhere((o) => o.id == offerId);
    if (idx == -1) return false;

    _offers[idx] = _offers[idx].copyWith(statut: statut);
    return true;
  }

  // ✅ deleteOffer(): seul staff + nettoyage favoris
  static bool deleteOffer(String offerId) {
    final role = AuthStorage.currentUser?.role;
    if (!_isStaffRole(role)) return false;

    final existed = _offers.any((o) => o.id == offerId);
    if (!existed) return false;

    _offers.removeWhere((o) => o.id == offerId);

    // nettoyer favoris offres
    for (final entry in _favoritesByUser.entries) {
      entry.value.remove(offerId);
    }

    return true;
  }

  // ---------------------------
  // AJOUTS ENTRETIENS (ne cassent rien)
  // ---------------------------
  static Candidature? getCandidatureById(String candidatureId) {
    try {
      return _applications.firstWhere((c) => c.id == candidatureId);
    } catch (_) {
      return null;
    }
  }

  static Offre? getOfferByCandidatureId(String candidatureId) {
    final c = getCandidatureById(candidatureId);
    if (c == null) return null;
    return getOfferById(c.offreId);
  }

  static void rescheduleInterview(
      String interviewId, DateTime newDebut, DateTime newFin) {
    final idx = _interviews.indexWhere((e) => e.id == interviewId);
    if (idx == -1) return;

    final old = _interviews[idx];
    _interviews[idx] = Entretien(
      id: old.id,
      candidatureId: old.candidatureId,
      debut: newDebut,
      fin: newFin,
      mode: old.mode,
      lienOuLieu: old.lienOuLieu,
      statut: EntretienStatut.PLANIFIE,
    );
  }

  static void cancelInterview(String interviewId) {
    final idx = _interviews.indexWhere((e) => e.id == interviewId);
    if (idx == -1) return;

    final old = _interviews[idx];
    _interviews[idx] = Entretien(
      id: old.id,
      candidatureId: old.candidatureId,
      debut: old.debut,
      fin: old.fin,
      mode: old.mode,
      lienOuLieu: old.lienOuLieu,
      statut: EntretienStatut.ANNULE,
    );
  }

  // ---------------------------
  // Recherche/Filtres/Tri Offres
  // ---------------------------
  static List<Offre> searchPublishedOffers({
    String? query,
    String? lieu,
    ModeTravail? modeTravail,
    TypeContrat? typeContrat,
    String? categorie,
    int? minSalaireK,
    OfferSort sort = OfferSort.recent,
  }) {
    final q = (query ?? '').trim().toLowerCase();
    Iterable<Offre> results = _offers.where((o) => o.statut == OffreStatut.PUBLIEE);

    if (q.isNotEmpty) {
      results = results.where((o) {
        final hay = [
          o.titre,
          o.description,
          o.entreprise,
          o.lieu,
          o.categorie,
          ...o.competences,
        ].join(' ').toLowerCase();
        return hay.contains(q);
      });
    }

    if (lieu != null && lieu.trim().isNotEmpty) {
      final l = lieu.trim().toLowerCase();
      results = results.where((o) => o.lieu.toLowerCase().contains(l));
    }

    if (modeTravail != null) {
      results = results.where((o) => o.modeTravail == modeTravail);
    }

    if (typeContrat != null) {
      results = results.where((o) => o.typeContrat == typeContrat);
    }

    if (categorie != null && categorie.trim().isNotEmpty) {
      final c = categorie.trim().toLowerCase();
      results = results.where((o) => o.categorie.toLowerCase() == c);
    }

    if (minSalaireK != null) {
      results = results.where((o) => o.salaireMaxK >= minSalaireK);
    }

    final list = results.toList();

    switch (sort) {
      case OfferSort.recent:
        list.sort((a, b) => b.datePublication.compareTo(a.datePublication));
        break;
      case OfferSort.salaryDesc:
        list.sort((a, b) => b.salaireMaxK.compareTo(a.salaireMaxK));
        break;
      case OfferSort.salaryAsc:
        list.sort((a, b) => a.salaireMinK.compareTo(b.salaireMinK));
        break;
      case OfferSort.titleAZ:
        list.sort((a, b) =>
            a.titre.toLowerCase().compareTo(b.titre.toLowerCase()));
        break;
    }

    return list;
  }

  // ---------------------------
  // Favoris offres
  // ---------------------------
  static bool isFavorite(String offerId) {
    final userId = AuthStorage.currentUser?.id;
    if (userId == null) return false;
    return _favSet(userId).contains(offerId);
  }

  static void toggleFavorite(String offerId) {
    final userId = AuthStorage.currentUser?.id;
    if (userId == null) return;
    final set = _favSet(userId);
    if (set.contains(offerId)) {
      set.remove(offerId);
    } else {
      set.add(offerId);
    }
  }

  static List<Offre> getMyFavoriteOffers() {
    final userId = AuthStorage.currentUser?.id;
    if (userId == null) return [];
    final fav = _favSet(userId);
    return _offers
        .where((o) => o.statut == OffreStatut.PUBLIEE && fav.contains(o.id))
        .toList();
  }

  // ---------------------------
  // Application Methods (Suivi)
  // ---------------------------
  static List<Candidature> getMyApplications() {
    final userId = AuthStorage.currentUser?.id;
    return _applications.where((c) => c.candidatId == userId).toList();
  }

  static List<Candidature> getAllApplications() {
    return _applications;
  }

  static List<Candidature> getMyApplicationsInProgress() {
    final userId = AuthStorage.currentUser?.id;
    if (userId == null) return [];
    final list = _applications.where((c) {
      if (c.candidatId != userId) return false;
      return c.statut != CandidatureStatut.ACCEPTEE &&
          c.statut != CandidatureStatut.REFUSEE;
    }).toList();

    list.sort((a, b) => b.appliedAt.compareTo(a.appliedAt));
    return list;
  }

  static List<Candidature> getMyApplicationsFinished() {
    final userId = AuthStorage.currentUser?.id;
    if (userId == null) return [];
    final list = _applications.where((c) {
      if (c.candidatId != userId) return false;
      return c.statut == CandidatureStatut.ACCEPTEE ||
          c.statut == CandidatureStatut.REFUSEE;
    }).toList();

    list.sort((a, b) => b.appliedAt.compareTo(a.appliedAt));
    return list;
  }

  static bool isApplicationFavorite(String applicationId) {
    final userId = AuthStorage.currentUser?.id;
    if (userId == null) return false;
    return _favAppSet(userId).contains(applicationId);
  }

  static void toggleApplicationFavorite(String applicationId) {
    final userId = AuthStorage.currentUser?.id;
    if (userId == null) return;
    final set = _favAppSet(userId);
    if (set.contains(applicationId)) {
      set.remove(applicationId);
    } else {
      set.add(applicationId);
    }
  }

  static List<Candidature> getMyFavoriteApplications() {
    final userId = AuthStorage.currentUser?.id;
    if (userId == null) return [];
    final fav = _favAppSet(userId);

    final list = _applications
        .where((c) => c.candidatId == userId && fav.contains(c.id))
        .toList();
    list.sort((a, b) => b.appliedAt.compareTo(a.appliedAt));
    return list;
  }

  static void deleteMyApplication(String applicationId) {
    final userId = AuthStorage.currentUser?.id;
    if (userId == null) return;

    _applications.removeWhere((c) => c.id == applicationId && c.candidatId == userId);
    _favAppSet(userId).remove(applicationId);
  }

  static bool hasAppliedToOffer(String offerId) {
    final userId = AuthStorage.currentUser?.id;
    if (userId == null) return false;
    return _applications.any((c) => c.candidatId == userId && c.offreId == offerId);
  }

  static Candidature? applyToOffer(String offerId, {bool quickApply = true}) {
    final userId = AuthStorage.currentUser?.id;
    if (userId == null) return null;

    if (hasAppliedToOffer(offerId)) return null;

    // Empêche de postuler à une offre non publiée (sécurité)
    final offer = getOfferById(offerId);
    if (offer == null || offer.statut != OffreStatut.PUBLIEE) return null;

    final newId = 'c${_applications.length + 1}_${DateTime.now().millisecondsSinceEpoch}';

    final c = Candidature(
      id: newId,
      offreId: offerId,
      candidatId: userId,
      statut: CandidatureStatut.ENVOYEE,
      quickApply: quickApply,
      appliedAt: DateTime.now(),
      stepCurrent: 1,
      stepTotal: 5,
      nextStepLabel: 'Screening RH',
    );

    _applications.add(c);
    return c;
  }

  static void updateApplicationStatus(String id, CandidatureStatut status) {
    final index = _applications.indexWhere((c) => c.id == id);
    if (index != -1) {
      final old = _applications[index];
      _applications[index] = Candidature(
        id: old.id,
        offreId: old.offreId,
        candidatId: old.candidatId,
        statut: status,
        cvUrl: old.cvUrl,
        lmUrl: old.lmUrl,
        quickApply: old.quickApply,
        appliedAt: old.appliedAt,
        stepCurrent: old.stepCurrent,
        stepTotal: old.stepTotal,
        nextStepLabel: old.nextStepLabel,
        feedbackMessage: old.feedbackMessage,
      );
    }
  }

  // ---------------------------
  // Alertes
  // ---------------------------
  static List<OfferAlert> getMyAlerts() {
    final userId = AuthStorage.currentUser?.id;
    if (userId == null) return [];
    final list = _alertList(userId);
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return List<OfferAlert>.from(list);
  }

  static OfferAlert? addAlert({
    required String name,
    String? query,
    String? lieu,
    ModeTravail? modeTravail,
    TypeContrat? typeContrat,
    String? categorie,
    int? minSalaireK,
  }) {
    final userId = AuthStorage.currentUser?.id;
    if (userId == null) return null;

    final id = 'a${DateTime.now().millisecondsSinceEpoch}';
    final alert = OfferAlert(
      id: id,
      userId: userId,
      name: name,
      query: query,
      lieu: lieu,
      modeTravail: modeTravail,
      typeContrat: typeContrat,
      categorie: categorie,
      minSalaireK: minSalaireK,
    );
    _alertList(userId).add(alert);
    return alert;
  }

  static void deleteAlert(String alertId) {
    final userId = AuthStorage.currentUser?.id;
    if (userId == null) return;
    _alertList(userId).removeWhere((a) => a.id == alertId);
  }

  static void toggleAlert(String alertId) {
    final userId = AuthStorage.currentUser?.id;
    if (userId == null) return;
    final list = _alertList(userId);
    final idx = list.indexWhere((a) => a.id == alertId);
    if (idx == -1) return;
    list[idx].enabled = !list[idx].enabled;
  }

  // ---------------------------
  // Interview Methods
  // ---------------------------
  static List<Entretien> getMyInterviews() {
    final userId = AuthStorage.currentUser?.id;
    final myAppIds =
        _applications.where((c) => c.candidatId == userId).map((c) => c.id).toList();
    return _interviews.where((e) => myAppIds.contains(e.candidatureId)).toList();
  }

  static List<Entretien> getAllInterviews() {
    return _interviews;
  }

  static void addInterview(Entretien interview) {
    _interviews.add(interview);
  }

  // ---------------------------
  // User Methods
  // ---------------------------
  static List<Utilisateur> getAllUsers() {
    return _users;
  }

  // ---------------------------
  // Profil candidat (AJOUTS)
  // ---------------------------
  static Utilisateur? getMyProfile() {
    return AuthStorage.currentUser;
  }

  static int getMyProfileCompletionPercent() {
    final u = AuthStorage.currentUser;
    if (u == null) return 0;
    return ProfileCompletion.percent(u);
  }

  static void updateMyProfile({
    String? nom,
    String? prenom,
    String? telephone,
    String? jobTitle,
    int? age,
    Gender? gender,
    SituationFamiliale? situationFamiliale,
    bool? childrend,
    int? nmbrChildren,
    Degree? degree,
    List<String>? experiences,
  }) {
    final u = AuthStorage.currentUser;
    if (u == null) return;

    final updated = u.copyWith(
      nom: nom ?? u.nom,
      prenom: prenom ?? u.prenom,
      telephone: telephone ?? u.telephone,
      jobTitle: jobTitle ?? u.jobTitle,
      age: age ?? u.age,
      gender: gender ?? u.gender,
      situationFamiliale: situationFamiliale ?? u.situationFamiliale,
      childrend: childrend ?? u.childrend,
      nmbrChildren: nmbrChildren ?? u.nmbrChildren,
      degree: degree ?? u.degree,
      experiences: experiences ?? u.experiences,
    );

    _replaceUserEverywhere(updated);
  }

  static void setMyAvatarBytes(Uint8List? bytes) {
    final u = AuthStorage.currentUser;
    if (u == null) return;

    final updated = u.copyWith(avatarBytes: bytes);
    _replaceUserEverywhere(updated);
  }

  static void addMyDocument(ProfileDocument doc) {
    final u = AuthStorage.currentUser;
    if (u == null) return;

    final docs = List<ProfileDocument>.from(u.documents);
    docs.insert(0, doc.copyWith(updatedAt: DateTime.now()));

    final updated = u.copyWith(documents: docs);
    _replaceUserEverywhere(updated);
  }

  static void removeMyDocument(String docId) {
    final u = AuthStorage.currentUser;
    if (u == null) return;

    final docs = u.documents.where((d) => d.id != docId).toList();
    final updated = u.copyWith(documents: docs);
    _replaceUserEverywhere(updated);
  }

  static void _replaceUserEverywhere(Utilisateur updated) {
    // Update AuthStorage
    unawaited(AuthStorage.saveUser(updated));

    // Update liste mock _users
    final idx = _users.indexWhere((x) => x.id == updated.id);
    if (idx != -1) {
      _users[idx] = updated;
    }
  }
}
