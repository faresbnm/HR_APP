import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';

import '../models/utilisateur.dart';
import '../models/offre.dart';
import '../models/candidature.dart';
import '../models/entretien.dart';
import '../models/contract.dart';
import '../models/demande.dart';
import '../models/integration.dart';
import '../models/onboarding_config.dart';
import 'auth_storage.dart';
import 'candidatures_api.dart';
import 'documents_api.dart';
import 'employee_api.dart';
import 'interviews_api.dart';
import 'profile_completion.dart';
import 'users_management_api.dart';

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

enum EmployeePayslipStatus { available, pending }

class EmployeePayslipItem {
  final String id;
  final String monthLabel;
  final double netAmount;
  final DateTime issuedAt;
  final EmployeePayslipStatus status;
  final String fileName;
  final Uint8List? fileBytes;
  final String? fileMimeType;

  const EmployeePayslipItem({
    required this.id,
    required this.monthLabel,
    required this.netAmount,
    required this.issuedAt,
    this.status = EmployeePayslipStatus.available,
    required this.fileName,
    this.fileBytes,
    this.fileMimeType,
  });
}

class EmployeeDocumentFolder {
  final String id;
  final String label;

  const EmployeeDocumentFolder({required this.id, required this.label});
}

enum EmployeeInboundDocumentStatus {
  pending,
  approved,
  rejected,
  correctionRequested,
}

class EmployeeInboundDocument {
  final String id;
  final String employeeId;
  final String requiredDocLabel;
  final EmployeeInboundDocumentStatus status;
  final DateTime submittedAt;
  final String fileName;
  final String? managerComment;

  const EmployeeInboundDocument({
    required this.id,
    required this.employeeId,
    required this.requiredDocLabel,
    required this.status,
    required this.submittedAt,
    required this.fileName,
    this.managerComment,
  });
}

class ApiClient {
  // ===========================================================
  // AJOUT: instance + wrappers (compat ApiClient.instance.xxx)
  // ===========================================================
  ApiClient._();
  static final ApiClient instance = ApiClient._();

  static List<Demande> _employeeDemandes = const [];
  static List<Integration> _employeeIntegrations = const [];
  static OnboardingConfig? _employeeOnboardingConfig;

  // Wrappers async (pratique si tes écrans utilisent FutureBuilder)
  Future<List<Entretien>> fetchAllInterviews() async =>
      InterviewsApi.instance.listAll();

  Future<Entretien?> fetchInterviewById(String interviewId) async =>
      InterviewsApi.instance.getById(interviewId);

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
      lieuResidence: null,
      dateNaissance: null,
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
      lieuResidence: null,
      dateNaissance: null,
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
      lieuResidence: null,
      dateNaissance: null,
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
      lieuResidence: null,
      dateNaissance: null,
    ),
  ];

  // ===========================================================
  // ADMIN USERS: meta mock (createdAt, lastLoginAt, department, active)
  // ===========================================================
  static bool _usersMetaInitDone = false;
  static final Map<String, DateTime> _userCreatedAt = {};
  static final Map<String, DateTime> _userLastLoginAt = {};
  static final Map<String, String> _userDepartment = {};
  static final Map<String, bool> _userIsActive = {};

  static void _ensureUsersMeta() {
    if (_usersMetaInitDone) return;
    _usersMetaInitDone = true;

    final now = DateTime.now();

    for (int i = 0; i < _users.length; i++) {
      final u = _users[i];

      _userCreatedAt.putIfAbsent(
        u.id,
        () => now.subtract(Duration(days: 10 + i * 7)),
      );
      _userLastLoginAt.putIfAbsent(u.id, () => now.subtract(Duration(days: i)));

      _userDepartment.putIfAbsent(u.id, () {
        if (u.role == UserRole.ADMIN) return 'Direction';
        if (u.role == UserRole.MANAGER) return 'Ressources Humaines';
        if (u.role == UserRole.EMPLOYE) return 'Tech';
        return 'Externe';
      });

      _userIsActive.putIfAbsent(u.id, () => true);
    }
  }

  static DateTime getUserCreatedAt(String userId) {
    _ensureUsersMeta();
    return _userCreatedAt[userId] ?? DateTime.now();
  }

  static DateTime? getUserLastLoginAt(String userId) {
    _ensureUsersMeta();
    return _userLastLoginAt[userId];
  }

  static String getUserDepartment(String userId) {
    _ensureUsersMeta();
    return _userDepartment[userId] ?? '';
  }

  static bool getUserIsActive(String userId) {
    _ensureUsersMeta();
    return _userIsActive[userId] ?? true;
  }

  static List<String> adminGetAllDepartments() {
    _ensureUsersMeta();
    final set = <String>{};
    for (final v in _userDepartment.values) {
      if (v.trim().isNotEmpty) set.add(v.trim());
    }
    final list = set.toList()..sort();
    return list;
  }

  static List<Utilisateur> adminSearchUsers({
    String query = '',
    UserRole? role,
    bool? isActive,
    String? department,
    DateTime? createdFrom,
    DateTime? createdTo,
    DateTime? lastLoginFrom,
    DateTime? lastLoginTo,
  }) {
    final currentRole = AuthStorage.currentUser?.role;
    if (!_isStaffRole(currentRole)) return [];

    _ensureUsersMeta();

    final q = query.trim().toLowerCase();

    bool matches(Utilisateur u) {
      if (q.isNotEmpty) {
        final hay = '${u.prenom} ${u.nom} ${u.email}'.toLowerCase();
        if (!hay.contains(q)) return false;
      }

      if (role != null && u.role != role) return false;

      if (isActive != null) {
        final active = _userIsActive[u.id] ?? true;
        if (active != isActive) return false;
      }

      if (department != null && department.trim().isNotEmpty) {
        final dep = (_userDepartment[u.id] ?? '').trim().toLowerCase();
        if (dep != department.trim().toLowerCase()) return false;
      }

      final created = _userCreatedAt[u.id] ?? DateTime(2000);
      if (createdFrom != null && created.isBefore(createdFrom)) return false;
      if (createdTo != null && created.isAfter(createdTo)) return false;

      final last = _userLastLoginAt[u.id];
      if (lastLoginFrom != null) {
        if (last == null || last.isBefore(lastLoginFrom)) return false;
      }
      if (lastLoginTo != null) {
        if (last == null || last.isAfter(lastLoginTo)) return false;
      }

      return true;
    }

    final list = _users.where(matches).toList();

    list.sort((a, b) {
      final la = _userLastLoginAt[a.id];
      final lb = _userLastLoginAt[b.id];
      final da = la ?? DateTime(1970);
      final db = lb ?? DateTime(1970);
      return db.compareTo(da);
    });

    return list;
  }

  // ===========================================================
  // ADMIN: UPSERT USER (VERSION ÉTENDUE)
  // ===========================================================
  static Utilisateur? adminUpsertUser({
    String? userId, // null => création
    required String nom,
    required String prenom,
    required String email,
    required UserRole role,

    // champs étendus
    int? age,
    String? telephone,
    String? jobTitle,
    Gender? gender,
    SituationFamiliale? situationFamiliale,
    Degree? degree,
    bool? childrend,
    int? nmbrChildren,
    List<String>? experiences,
    List<ProfileDocument>? documents,
    Uint8List? avatarBytes,

    // AJOUTS
    String? lieuResidence,
    DateTime? dateNaissance,

    // meta
    String? department,
    bool? isActive,
  }) {
    final currentRole = AuthStorage.currentUser?.role;
    if (!_isStaffRole(currentRole)) return null;

    _ensureUsersMeta();

    final cleanedEmail = email.trim().toLowerCase();

    // email unique
    final conflict = _users.any(
      (u) => u.email.trim().toLowerCase() == cleanedEmail && u.id != userId,
    );
    if (conflict) return null;

    String? _cleanOpt(String? s) {
      final v = s?.trim() ?? '';
      return v.isEmpty ? null : v;
    }

    // --------------------
    // CREATE
    // --------------------
    if (userId == null) {
      final newId = 'u_${DateTime.now().millisecondsSinceEpoch}';
      final hasChild = childrend ?? false;

      final created = Utilisateur(
        id: newId,
        nom: nom.trim(),
        prenom: prenom.trim(),
        email: cleanedEmail,
        role: role,
        age: age ?? 0,
        telephone: _cleanOpt(telephone),
        jobTitle: _cleanOpt(jobTitle),
        avatarBytes: avatarBytes,
        gender: gender,
        situationFamiliale: situationFamiliale,
        childrend: hasChild,
        nmbrChildren: hasChild ? nmbrChildren : null,
        degree: degree,
        lieuResidence: lieuResidence,
        dateNaissance: dateNaissance,
        documents: documents ?? const [],
        experiences: experiences ?? const [],
      );

      _users.add(created);

      // meta init
      _userCreatedAt[newId] = DateTime.now();
      _userLastLoginAt[newId] = DateTime.now().subtract(
        const Duration(days: 1),
      );
      _userDepartment[newId] = (department ?? '').trim();
      _userIsActive[newId] = isActive ?? true;

      return created;
    }

    // --------------------
    // UPDATE
    // --------------------
    final idx = _users.indexWhere((u) => u.id == userId);
    if (idx == -1) return null;

    final old = _users[idx];

    final nextChild = childrend ?? old.childrend;

    final updated = old.copyWith(
      nom: nom.trim(),
      prenom: prenom.trim(),
      email: cleanedEmail,
      role: role,

      age: age ?? old.age,
      telephone: (telephone == null) ? old.telephone : _cleanOpt(telephone),
      jobTitle: (jobTitle == null) ? old.jobTitle : _cleanOpt(jobTitle),

      gender: gender ?? old.gender,
      situationFamiliale: situationFamiliale ?? old.situationFamiliale,
      degree: degree ?? old.degree,

      childrend: nextChild,
      nmbrChildren: nextChild ? (nmbrChildren ?? old.nmbrChildren) : null,

      experiences: experiences ?? old.experiences,
      documents: documents ?? old.documents,
      avatarBytes: avatarBytes ?? old.avatarBytes,

      // AJOUTS (comme demandé)
      lieuResidence: lieuResidence,
      dateNaissance: dateNaissance,
    );

    _users[idx] = updated;

    // meta update
    if (department != null) _userDepartment[userId] = department.trim();
    if (isActive != null) _userIsActive[userId] = isActive;

    // si on modifie le user courant
    if (AuthStorage.currentUser?.id == updated.id) {
      unawaited(AuthStorage.saveUser(updated));
    }

    return updated;
  }

  // ===========================================================
  // ADMIN USERS: DELETE (AJOUT)
  // ===========================================================
  static bool adminDeleteUser(String userId) {
    final currentRole = AuthStorage.currentUser?.role;
    if (!_isStaffRole(currentRole)) return false;

    // éviter suppression de soi-même
    if (AuthStorage.currentUser?.id == userId) return false;

    final existed = _users.any((u) => u.id == userId);
    if (!existed) return false;

    _users.removeWhere((u) => u.id == userId);

    // nettoyer meta
    _userCreatedAt.remove(userId);
    _userLastLoginAt.remove(userId);
    _userDepartment.remove(userId);
    _userIsActive.remove(userId);

    return true;
  }

  // ---------------------------
  // OFFRES / CANDIDATURES / ENTRETIENS
  // ---------------------------
  static final List<Offre> _offers = [
    Offre(
      id: 'o1',
      titre: 'Senior Product Designer',
      description:
          'Conception produit, design system, collaboration avec PM & dev.',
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
      datePublication: DateTime.now().subtract(
        const Duration(days: 1, hours: 3),
      ),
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
    Offre(
      id: 'o6',
      titre: 'Offre Interne Secrète',
      description: 'Projet confidentiel.',
      entreprise: 'Digiwevs',
      lieu: 'Paris',
      modeTravail: ModeTravail.PRESENTIEL,
      competences: ['Secret'],
      statut: OffreStatut.BROUILLON,
      department: 'R&D',
      recruiter: 'admin@test.com',
      interviewers: ['manager@test.com'],
      companySize: '50-200',
      openings: 1,
      internalNotes: 'Ne pas afficher aux candidats',
    ),
  ];

  // Pipeline admin total = 6 (inclut Qualification interne)
  static final List<Candidature> _applications = [
    Candidature(
      id: 'c1',
      offreId: 'o1',
      candidatId: '1',
      statut: CandidatureStatut.QUALIFICATION_INTERNE,
      appliedAt: DateTime.now().subtract(const Duration(days: 3)),
      stepCurrent: 2,
      stepTotal: 6,
      nextStepLabel: 'First Interview',
    ),
    Candidature(
      id: 'c2',
      offreId: 'o2',
      candidatId: '1',
      statut: CandidatureStatut.ENVOYEE,
      appliedAt: DateTime.now().subtract(const Duration(days: 5)),
      stepCurrent: 1,
      stepTotal: 6,
      nextStepLabel: 'Qualification (Interne)',
    ),
    Candidature(
      id: 'c3',
      offreId: 'o1',
      candidatId: '2',
      statut: CandidatureStatut.FIRST_INTERVIEW,
      appliedAt: DateTime.now().subtract(const Duration(days: 2)),
      stepCurrent: 3,
      stepTotal: 6,
      nextStepLabel: 'Second Interview',
    ),
    Candidature(
      id: 'c4',
      offreId: 'o3',
      candidatId: '2',
      statut: CandidatureStatut.CONTRACT_SIGNED,
      appliedAt: DateTime.now().subtract(const Duration(days: 9)),
      stepCurrent: 6,
      stepTotal: 6,
      nextStepLabel: 'Terminé',
    ),
    Candidature(
      id: 'c5',
      offreId: 'o4',
      candidatId: '1',
      statut: CandidatureStatut.REFUSEE,
      appliedAt: DateTime.now().subtract(const Duration(days: 8)),
      stepCurrent: 0,
      stepTotal: 6,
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
      fin: DateTime.now()
          .subtract(const Duration(days: 1))
          .add(const Duration(hours: 1)),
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

  // ---------------------------
  // CONTRATS (NOUVEAU)
  // ---------------------------
  static final List<Contract> _contracts = [];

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

  // ===========================
  // MOCK DOCUMENTS (CV/LM)
  // ===========================
  static const String _mockDocPrefix = 'mock://doc/';
  static final Map<String, ProfileDocument> _mockDocs = {};

  static String _storeMockDoc(ProfileDocument doc) {
    _mockDocs[doc.id] = doc;
    return '$_mockDocPrefix${doc.id}';
  }

  static bool isMockDocUrl(String? url) {
    return url != null && url.startsWith(_mockDocPrefix);
  }

  static ProfileDocument? getMockDocFromUrl(String? url) {
    if (!isMockDocUrl(url)) return null;
    final id = url!.substring(_mockDocPrefix.length);
    return _mockDocs[id];
  }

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

    _ensureUsersMeta();
    _userLastLoginAt[user.id] = DateTime.now();

    return user;
  }

  // ---------------------------
  // Offer Methods
  // ---------------------------
  static bool _isStaffRole(UserRole? r) =>
      r == UserRole.ADMIN || r == UserRole.MANAGER;
  static bool _isPublicRole(UserRole? r) =>
      r == UserRole.CANDIDAT || r == UserRole.EMPLOYE;

  static List<Offre> getOffers() {
    final role = AuthStorage.currentUser?.role;
    if (_isPublicRole(role)) {
      return _offers.where((o) => o.statut == OffreStatut.PUBLIEE).toList();
    }
    return List<Offre>.from(_offers);
  }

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

  static bool addOffer(Offre offer) {
    final role = AuthStorage.currentUser?.role;
    if (!_isStaffRole(role)) return false;
    _offers.add(offer);
    return true;
  }

  static bool updateOffer(Offre offer) {
    final role = AuthStorage.currentUser?.role;
    if (!_isStaffRole(role)) return false;

    final idx = _offers.indexWhere((o) => o.id == offer.id);
    if (idx == -1) return false;

    _offers[idx] = offer;
    return true;
  }

  static bool setOfferStatus(String offerId, OffreStatut statut) {
    final role = AuthStorage.currentUser?.role;
    if (!_isStaffRole(role)) return false;

    final idx = _offers.indexWhere((o) => o.id == offerId);
    if (idx == -1) return false;

    final old = _offers[idx];

    const order = [
      OffreStatut.BROUILLON,
      OffreStatut.PUBLIEE,
      OffreStatut.CLOTUREE,
      OffreStatut.ARCHIVEE,
    ];
    final fromIndex = order.indexOf(old.statut);
    final toIndex = order.indexOf(statut);

    if (fromIndex == -1 || toIndex == -1) return false;
    if (toIndex < fromIndex) return false;

    DateTime newDatePub = old.datePublication;
    if (old.statut != OffreStatut.PUBLIEE && statut == OffreStatut.PUBLIEE) {
      newDatePub = DateTime.now();
    }

    _offers[idx] = old.copyWith(statut: statut, datePublication: newDatePub);
    return true;
  }

  static bool deleteOffer(String offerId) {
    final role = AuthStorage.currentUser?.role;
    if (!_isStaffRole(role)) return false;

    final existed = _offers.any((o) => o.id == offerId);
    if (!existed) return false;

    _offers.removeWhere((o) => o.id == offerId);

    for (final entry in _favoritesByUser.entries) {
      entry.value.remove(offerId);
    }

    return true;
  }

  // ---------------------------
  // Applications / Candidatures
  // ---------------------------
  static List<Candidature> getMyApplications() {
    final userId = AuthStorage.currentUser?.id;
    return _applications.where((c) => c.candidatId == userId).toList();
  }

  static List<Candidature> getAllApplications() => _applications;

  static int countCandidaturesForOffer(String offerId) {
    return _applications.where((c) => c.offreId == offerId).length;
  }

  // ---------------------------
  // Helpers Candidature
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

  // ---------------------------
  // Interview Methods (ADMIN + STAFF)
  // ---------------------------
  static Entretien? getInterviewByIdSync(String interviewId) {
    try {
      return _interviews.firstWhere((e) => e.id == interviewId);
    } catch (_) {
      return null;
    }
  }

  static List<Entretien> getMyInterviews() {
    final userId = AuthStorage.currentUser?.id;
    final myAppIds = _applications
        .where((c) => c.candidatId == userId)
        .map((c) => c.id)
        .toList();
    return _interviews
        .where((e) => myAppIds.contains(e.candidatureId))
        .toList();
  }

  static List<Entretien> getAllInterviews() => _interviews;

  static Entretien createInterviewInvitation({
    required String candidatureId,
    required EntretienMode mode,
    required List<String> interviewerIds,
    required String messageInvitation,
  }) {
    final now = DateTime.now();

    final debut = DateTime(
      now.year,
      now.month,
      now.day,
      9,
      0,
    ).add(const Duration(days: 7));
    final fin = debut.add(const Duration(hours: 1));

    final id = 'e_${DateTime.now().millisecondsSinceEpoch}';

    final entretien = Entretien(
      id: id,
      candidatureId: candidatureId,
      debut: debut,
      fin: fin,
      mode: mode,
      lienOuLieu: '',
      statut: EntretienStatut.A_PLANIFIER,
      interviewerIds: interviewerIds,
      messageInvitation: messageInvitation.trim(),
      creneauxProposes: const [],
    );

    _interviews.add(entretien);
    return entretien;
  }

  static Entretien? proposeInterviewSlots({
    required String interviewId,
    required List<EntretienCreneau> slots,
  }) {
    final idx = _interviews.indexWhere((e) => e.id == interviewId);
    if (idx == -1) return null;

    final old = _interviews[idx];
    final updated = old.copyWith(creneauxProposes: slots);

    _interviews[idx] = updated;
    return updated;
  }

  static Entretien? confirmInterviewSlot({
    required String interviewId,
    required EntretienCreneau chosen,
  }) {
    final idx = _interviews.indexWhere((e) => e.id == interviewId);
    if (idx == -1) return null;

    final old = _interviews[idx];

    final updated = old.copyWith(
      debut: chosen.debut,
      fin: chosen.fin,
      statut: EntretienStatut.PLANIFIE,
    );

    _interviews[idx] = updated;

    _syncCandidatureOnInterviewPlanned(updated.candidatureId, updated.debut);

    return updated;
  }

  static Entretien? rescheduleInterview(
    String interviewId,
    DateTime newDebut,
    DateTime newFin, {
    String? reason,
  }) {
    final idx = _interviews.indexWhere((e) => e.id == interviewId);
    if (idx == -1) return null;

    final old = _interviews[idx];

    final updated = old.copyWith(
      debut: newDebut,
      fin: newFin,
      statut: EntretienStatut.PLANIFIE,
      notesInterviewer: (reason != null && reason.trim().isNotEmpty)
          ? reason.trim()
          : old.notesInterviewer,
    );

    _interviews[idx] = updated;

    _syncCandidatureOnInterviewPlanned(updated.candidatureId, updated.debut);

    return updated;
  }

  static Entretien? cancelInterview(String interviewId, {String? motif}) {
    final idx = _interviews.indexWhere((e) => e.id == interviewId);
    if (idx == -1) return null;

    final old = _interviews[idx];

    final updated = old.copyWith(
      statut: EntretienStatut.ANNULE,
      motifAnnulation: (motif != null && motif.trim().isNotEmpty)
          ? motif.trim()
          : old.motifAnnulation,
    );

    _interviews[idx] = updated;
    return updated;
  }

  static Entretien? updateInterviewLogistics({
    required String interviewId,
    required String lienOuLieu,
  }) {
    final idx = _interviews.indexWhere((e) => e.id == interviewId);
    if (idx == -1) return null;

    final old = _interviews[idx];
    final updated = old.copyWith(lienOuLieu: lienOuLieu.trim());

    _interviews[idx] = updated;
    return updated;
  }

  static String generateVideoLink({String provider = 'meet'}) {
    final token = DateTime.now().millisecondsSinceEpoch.toString();
    if (provider == 'zoom') return 'https://zoom.us/j/$token';
    if (provider == 'teams')
      return 'https://teams.microsoft.com/l/meetup-join/$token';
    return 'https://meet.google.com/$token';
  }

  static Entretien? completeInterviewSync({
    required String interviewId,
    double? scoreSoft,
    double? scoreTech,
    double? scoreCulture,
    String? notes,
  }) {
    final idx = _interviews.indexWhere((e) => e.id == interviewId);
    if (idx == -1) return null;

    final old = _interviews[idx];
    final updated = old.copyWith(
      statut: EntretienStatut.TERMINE,
      scoreSoft: scoreSoft ?? old.scoreSoft,
      scoreTech: scoreTech ?? old.scoreTech,
      scoreCulture: scoreCulture ?? old.scoreCulture,
      notesInterviewer: (notes != null && notes.trim().isNotEmpty)
          ? notes.trim()
          : old.notesInterviewer,
    );

    _interviews[idx] = updated;
    return updated;
  }

  static void _syncCandidatureOnInterviewPlanned(
    String candidatureId,
    DateTime dateEntretien,
  ) {
    final c = getCandidatureById(candidatureId);
    if (c == null) return;

    final stage = c.normalizedStage();

    CandidatureStatut? next;
    if (stage == CandidatureStatut.ENVOYEE ||
        stage == CandidatureStatut.QUALIFICATION_INTERNE ||
        stage == CandidatureStatut.EN_REVISION) {
      next = CandidatureStatut.FIRST_INTERVIEW;
    } else if (stage == CandidatureStatut.FIRST_INTERVIEW ||
        stage == CandidatureStatut.ENTRETIEN) {
      next = CandidatureStatut.SECOND_INTERVIEW;
    }

    adminUpdateCandidatureDetails(
      candidatureId: candidatureId,
      dateEntretien: dateEntretien,
    );

    if (next != null && stage != next) {
      adminUpdateApplicationStage(candidatureId: candidatureId, newStage: next);
    }
  }

  // ---------------------------
  // WRAPPERS INSTANCE (FutureBuilder + await)
  // ---------------------------
  Future<Entretien?> getInterviewById(String interviewId) async {
    return InterviewsApi.instance.getById(interviewId);
  }

  Future<Entretien?> fetchInterviewByIdCompat(String interviewId) async {
    return InterviewsApi.instance.getById(interviewId);
  }

  Future<Entretien> createInvitation({
    required String candidatureId,
    required EntretienMode mode,
    required List<String> interviewerIds,
    required String messageInvitation,
    DateTime? debut,
    DateTime? fin,
    EntretienStatut statut = EntretienStatut.A_PLANIFIER,
    List<EntretienCreneau> creneauxProposes = const [],
  }) async {
    return InterviewsApi.instance.create(
      candidatureId: candidatureId,
      mode: mode,
      interviewerIds: interviewerIds,
      messageInvitation: messageInvitation,
      debut: debut,
      fin: fin,
      statut: statut,
      creneauxProposes: creneauxProposes,
    );
  }

  Future<void> deleteInterview(String interviewId) async {
    await InterviewsApi.instance.delete(interviewId);
  }

  Future<Entretien?> proposeSlots({
    required String interviewId,
    required List<dynamic> slots,
  }) async {
    final converted = slots.map<EntretienCreneau>((s) {
      if (s is EntretienCreneau) return s;
      final d = (s as dynamic).debut as DateTime;
      final f = (s as dynamic).fin as DateTime;
      return EntretienCreneau(debut: d, fin: f);
    }).toList();

    return InterviewsApi.instance.patch(interviewId, {
      'creneauxProposes': converted.map((c) => c.toJson()).toList(),
    });
  }

  Future<Entretien?> confirmSlot({
    required String interviewId,
    required dynamic chosen,
  }) async {
    final c = (chosen is EntretienCreneau)
        ? chosen
        : EntretienCreneau(
            debut: (chosen as dynamic).debut as DateTime,
            fin: (chosen as dynamic).fin as DateTime,
          );

    return InterviewsApi.instance.patch(interviewId, {
      'debut': c.debut.toIso8601String(),
      'fin': c.fin.toIso8601String(),
      'statut': EntretienStatut.PLANIFIE.toString().split('.').last,
    });
  }

  Future<Entretien?> saveLogistics({
    required String interviewId,
    required String lienOuLieu,
  }) async {
    return InterviewsApi.instance.patch(interviewId, {
      'lienOuLieu': lienOuLieu.trim(),
    });
  }

  Future<Entretien?> cancel(String interviewId, {String? motif}) async {
    return InterviewsApi.instance.patch(interviewId, {
      'statut': EntretienStatut.ANNULE.toString().split('.').last,
      'motifAnnulation': (motif ?? '').trim(),
    });
  }

  Future<Entretien?> reschedule(
    String interviewId,
    DateTime newDebut,
    DateTime newFin, {
    String? reason,
  }) async {
    return InterviewsApi.instance.patch(interviewId, {
      'debut': newDebut.toIso8601String(),
      'fin': newFin.toIso8601String(),
      'statut': EntretienStatut.PLANIFIE.toString().split('.').last,
      if ((reason ?? '').trim().isNotEmpty) 'notesInterviewer': reason!.trim(),
    });
  }

  Future<Entretien?> completeInterview({
    required String interviewId,
    required Map<String, double> scores,
    String? note,
  }) async {
    return InterviewsApi.instance.patch(interviewId, {
      'statut': EntretienStatut.TERMINE.toString().split('.').last,
      'scoreSoft': scores['soft'],
      'scoreTech': scores['tech'],
      'scoreCulture': scores['culture'],
      if ((note ?? '').trim().isNotEmpty) 'notesInterviewer': note!.trim(),
    });
  }

  Future<Entretien?> closeInterview({
    required String interviewId,
    double? scoreSoft,
    double? scoreTech,
    double? scoreCulture,
    String? notes,
  }) async {
    return InterviewsApi.instance.patch(interviewId, {
      'statut': EntretienStatut.TERMINE.toString().split('.').last,
      'scoreSoft': scoreSoft,
      'scoreTech': scoreTech,
      'scoreCulture': scoreCulture,
      if ((notes ?? '').trim().isNotEmpty) 'notesInterviewer': notes!.trim(),
    });
  }

  static Demande _mapDemandeFromApi(Map<String, dynamic> json) {
    DemandeType parseType(String? v) {
      for (final t in DemandeType.values) {
        if (t.name == (v ?? '')) return t;
      }
      return DemandeType.GENERAL;
    }

    DemandeStatut parseStatut(String? v) {
      for (final s in DemandeStatut.values) {
        if (s.name == (v ?? '')) return s;
      }
      return DemandeStatut.EN_ATTENTE;
    }

    DemandePriorite parsePriorite(String? v) {
      for (final p in DemandePriorite.values) {
        if (p.name == (v ?? '')) return p;
      }
      return DemandePriorite.NORMALE;
    }

    final pj = ((json['piecesJointes'] as List?) ?? const [])
        .map(
          (e) => DemandePieceJointe(
            name: (e['name'] ?? '').toString(),
            url: e['url']?.toString(),
            localPath: e['localPath']?.toString(),
            documentId: e['documentId']?.toString(),
          ),
        )
        .toList();

    final hist = ((json['historique'] as List?) ?? const [])
        .map(
          (e) => DemandeHistoriqueItem(
            titre: (e['titre'] ?? '').toString(),
            date:
                DateTime.tryParse((e['date'] ?? '').toString()) ??
                DateTime.now(),
            details: e['details']?.toString(),
          ),
        )
        .toList();

    return Demande(
      id: (json['id'] ?? '').toString(),
      type: parseType(json['type']?.toString()),
      statut: parseStatut(json['statut']?.toString()),
      priorite: parsePriorite(json['priorite']?.toString()),
      requesterUserId: (json['requesterUserId'] ?? '').toString(),
      titre: (json['titre'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      dateDebut: json['dateDebut'] == null
          ? null
          : DateTime.tryParse(json['dateDebut'].toString()),
      dateFin: json['dateFin'] == null
          ? null
          : DateTime.tryParse(json['dateFin'].toString()),
      piecesJointes: pj,
      historique: hist,
      managerComment: json['managerComment']?.toString(),
    );
  }

  static Integration _mapIntegrationFromApi(Map<String, dynamic> json) {
    return Integration.fromJson(json);
  }

  static OnboardingConfig _mapOnboardingConfigFromApi(
    Map<String, dynamic> json,
  ) {
    List<OnboardingConfigTask> tasks =
        ((json['defaultTasks'] as List?) ?? const [])
            .map(
              (e) => OnboardingConfigTask(
                id: (e['id'] ?? '').toString(),
                title: (e['title'] ?? '').toString(),
                subtitle: (e['subtitle'] ?? '').toString(),
                required: e['required'] == true,
                ownerTag: (e['ownerTag'] ?? '').toString(),
                doneByDefault: e['doneByDefault'] == true,
              ),
            )
            .toList();
    List<OnboardingConfigDocument> req =
        ((json['requiredDocuments'] as List?) ?? const [])
            .map(
              (e) => OnboardingConfigDocument(
                id: (e['id'] ?? '').toString(),
                label: (e['label'] ?? '').toString(),
                iconKey: (e['iconKey'] ?? '').toString(),
              ),
            )
            .toList();
    List<OnboardingDepartmentTraining> dep =
        ((json['departmentTrainings'] as List?) ?? const [])
            .map(
              (e) => OnboardingDepartmentTraining(
                id: (e['id'] ?? '').toString(),
                department: (e['department'] ?? '').toString(),
                modules: (e['modules'] as num?)?.toInt() ?? 0,
                highlighted: e['highlighted'] == true,
                iconKey: (e['iconKey'] ?? '').toString(),
              ),
            )
            .toList();

    return OnboardingConfig(
      welcomeMessage: (json['welcomeMessage'] ?? '').toString(),
      defaultTasks: tasks,
      requiredDocuments: req,
      departmentTrainings: dep,
      updatedAt:
          DateTime.tryParse((json['updatedAt'] ?? '').toString()) ??
          DateTime.now(),
    );
  }

  Future<List<Demande>> fetchAllDemandes() async {
    final list = await EmployeeApi.instance.listDemandes();
    _employeeDemandes = list;
    return list;
  }

  static List<Demande> getAllDemandes() => _employeeDemandes;

  static Demande? getDemandeById(String id) {
    try {
      return _employeeDemandes.firstWhere((d) => d.id == id);
    } catch (_) {
      return null;
    }
  }

  Future<Demande?> createMyDemandeAsync({
    required DemandeType type,
    required String titre,
    required String description,
    required DemandePriorite priorite,
    DateTime? dateDebut,
    DateTime? dateFin,
    List<DemandePieceJointe> piecesJointes = const [],
  }) async {
    final d = await EmployeeApi.instance.createDemande(
      type: type,
      titre: titre,
      description: description,
      priorite: priorite,
      dateDebut: dateDebut,
      dateFin: dateFin,
      piecesJointes: piecesJointes,
    );
    _employeeDemandes = [d, ..._employeeDemandes.where((x) => x.id != d.id)];
    return d;
  }

  Future<bool> addJustificationToMyDemandeAsync({
    String? demandeId,
    DemandePieceJointe? pieceJointe,
    String? id,
    DemandePieceJointe? piece,
  }) async {
    final targetId = demandeId ?? id;
    final targetPiece = pieceJointe ?? piece;
    if (targetId == null || targetPiece == null) return false;
    final d = await EmployeeApi.instance.addDemandeJustification(
      demandeId: targetId,
      name: targetPiece.name,
      url: targetPiece.url,
      localPath: targetPiece.localPath,
      documentId: targetPiece.documentId,
    );
    _employeeDemandes = _employeeDemandes
        .map((x) => x.id == d.id ? d : x)
        .toList();
    return true;
  }

  Future<bool> removeJustificationFromMyDemandeAsync({
    required String demandeId,
    String? documentId,
    String? name,
  }) async {
    final d = await EmployeeApi.instance.removeDemandeJustification(
      demandeId: demandeId,
      documentId: documentId,
      name: name,
    );
    _employeeDemandes = _employeeDemandes
        .map((x) => x.id == d.id ? d : x)
        .toList();
    return true;
  }

  Future<bool> updateMyDemandeAsync({
    String? demandeId,
    String? id,
    String? titre,
    String? description,
    DemandePriorite? priorite,
    DateTime? dateDebut,
    DateTime? dateFin,
  }) async {
    final targetId = demandeId ?? id;
    if (targetId == null) return false;
    final d = await EmployeeApi.instance.updateDemande(
      demandeId: targetId,
      titre: titre,
      description: description,
      priorite: priorite,
      dateDebut: dateDebut,
      dateFin: dateFin,
    );
    _employeeDemandes = _employeeDemandes
        .map((x) => x.id == d.id ? d : x)
        .toList();
    return true;
  }

  Future<bool> reviewDemandeAsync({
    required String demandeId,
    required DemandeStatut statut,
    String? managerComment,
  }) async {
    final d = await EmployeeApi.instance.updateDemande(
      demandeId: demandeId,
      statut: statut,
      managerComment: managerComment,
    );
    final existed = _employeeDemandes.any((x) => x.id == d.id);
    if (existed) {
      _employeeDemandes = _employeeDemandes
          .map((x) => x.id == d.id ? d : x)
          .toList();
    } else {
      _employeeDemandes = [d, ..._employeeDemandes];
    }
    return true;
  }

  Future<bool> deleteMyDemandeAsync(String demandeId) async {
    await EmployeeApi.instance.deleteDemande(demandeId);
    _employeeDemandes = _employeeDemandes
        .where((d) => d.id != demandeId)
        .toList();
    return true;
  }

  bool doesUploadedDocMatchRequiredLabel({
    required String requiredLabel,
    ProfileDocument? document,
    String? uploadedDocName,
  }) {
    final req = requiredLabel.trim().toLowerCase();
    final rawName = uploadedDocName ?? document?.name ?? '';
    final name = rawName.trim().toLowerCase();
    if (req.isEmpty || name.isEmpty) return false;
    return name.contains(req);
  }

  Future<List<ProfileDocument>> getEmployeeProfileDocuments({
    String? employeeId,
  }) async {
    return DocumentsApi.instance.list(ownerId: employeeId);
  }

  Future<List<EmployeePayslipItem>> getEmployeePayslips({
    String? employeeId,
  }) async {
    final docs = await DocumentsApi.instance.list(
      kind: 'payslip',
      ownerId: employeeId,
    );
    final docsWithBytes = <ProfileDocument>[];
    for (final d in docs) {
      try {
        final bytes = await DocumentsApi.instance.downloadBytes(d.id);
        docsWithBytes.add(d.copyWith(bytes: bytes));
      } catch (_) {
        docsWithBytes.add(d);
      }
    }
    return docsWithBytes
        .map(
          (d) => EmployeePayslipItem(
            id: d.id,
            monthLabel: '${d.updatedAt.month}/${d.updatedAt.year}',
            netAmount: 0,
            issuedAt: d.updatedAt,
            fileName: d.name,
            fileMimeType: d.mimeType ?? 'application/pdf',
            fileBytes: d.bytes.isEmpty ? null : d.bytes,
          ),
        )
        .toList()
      ..sort((a, b) => b.issuedAt.compareTo(a.issuedAt));
  }

  Future<List<EmployeeDocumentFolder>> getEmployeeDocumentFolders({
    String? employeeId,
  }) async {
    return const [
      EmployeeDocumentFolder(id: 'shared', label: 'Documents partages'),
    ];
  }

  Future<List<ProfileDocument>> getEmployeeFolderDocuments({
    required String folderLabel,
    String? employeeId,
  }) async {
    final docs = await DocumentsApi.instance.list(
      kind: 'shared_document',
      ownerId: employeeId,
    );
    final docsWithBytes = <ProfileDocument>[];
    for (final d in docs) {
      try {
        final bytes = await DocumentsApi.instance.downloadBytes(d.id);
        docsWithBytes.add(d.copyWith(bytes: bytes));
      } catch (_) {
        docsWithBytes.add(d);
      }
    }
    return docsWithBytes;
  }

  Future<List<EmployeeInboundDocument>> getIncomingEmployeeDocuments({
    String? employeeId,
  }) async {
    final config = await getOnboardingConfigScoped();
    final docs = await DocumentsApi.instance.list(
      kind: 'onboarding_document',
      ownerId: employeeId,
    );
    final out = <EmployeeInboundDocument>[];
    for (final r in config.requiredDocuments) {
      final match = docs
          .where((d) => d.name.toLowerCase().contains(r.label.toLowerCase()))
          .toList();
      if (match.isEmpty) continue;
      final latest = match.first;
      final owner = (latest.ownerId ?? employeeId ?? '').trim();
      out.add(
        EmployeeInboundDocument(
          id: latest.id,
          employeeId: owner,
          requiredDocLabel: r.label,
          status: EmployeeInboundDocumentStatus.pending,
          submittedAt: latest.updatedAt,
          fileName: latest.name,
        ),
      );
    }
    return out;
  }

  Future<Map<String, String>> _departmentNamesByIdAsync() async {
    try {
      final deps = await UsersManagementApi.fetchDepartments();
      final map = <String, String>{};
      for (final d in deps) {
        final id = d.id.trim();
        final name = d.name.trim();
        if (id.isEmpty || name.isEmpty) continue;
        map[id] = name;
      }
      return map;
    } catch (_) {
      return const {};
    }
  }

  Future<Integration> _normalizeIntegrationDepartmentAsync(
    Integration integration,
  ) async {
    final raw = integration.department.trim();
    if (raw.isEmpty) return integration;
    final map = await _departmentNamesByIdAsync();
    if (map.isEmpty) return integration;
    final name = map[raw];
    if (name == null || name.isEmpty || name == raw) return integration;
    return integration.copyWith(department: name);
  }

  Future<List<Integration>> _normalizeIntegrationsDepartmentsAsync(
    List<Integration> integrations,
  ) async {
    if (integrations.isEmpty) return integrations;
    final map = await _departmentNamesByIdAsync();
    if (map.isEmpty) return integrations;
    return integrations.map((it) {
      final raw = it.department.trim();
      final name = map[raw];
      if (name == null || name.isEmpty || name == raw) return it;
      return it.copyWith(department: name);
    }).toList();
  }

  Future<List<Integration>> getEmployeeIntegrations() async {
    final list = await EmployeeApi.instance.listIntegrations();
    final normalized = await _normalizeIntegrationsDepartmentsAsync(list);
    _employeeIntegrations = normalized;
    return normalized;
  }

  Future<OnboardingConfig> getOnboardingConfigScoped() async {
    final cfg = await EmployeeApi.instance.getOnboardingConfig();
    _employeeOnboardingConfig = cfg;
    return cfg;
  }

  Future<Integration?> updateIntegrationTaskStatus({
    required String integrationId,
    required String taskId,
    required bool isDone,
  }) async {
    final updated = await EmployeeApi.instance.updateIntegrationTaskStatus(
      integrationId: integrationId,
      taskId: taskId,
      isDone: isDone,
    );
    final normalized = await _normalizeIntegrationDepartmentAsync(updated);
    _employeeIntegrations = _employeeIntegrations
        .map((i) => i.id == normalized.id ? normalized : i)
        .toList();
    return normalized;
  }

  Future<List<Integration>> getIntegrations({String? employeeId}) async {
    final list = await EmployeeApi.instance.listIntegrations(employeeId: employeeId);
    final normalized = await _normalizeIntegrationsDepartmentsAsync(list);
    _employeeIntegrations = normalized;
    return normalized;
  }

  Future<Integration?> getIntegrationById(String integrationId) async {
    final list = await getIntegrations();
    for (final i in list) {
      if (i.id == integrationId) return i;
    }
    return null;
  }

  Future<OnboardingConfig> getOnboardingConfig() => getOnboardingConfigScoped();

  Future<List<String>> getIntegrationEmployees() async {
    final users = await UsersManagementApi.adminFetchUsers();
    final integrations = await getIntegrations();
    final integratedIds = integrations
        .map((i) => (i.employeeId ?? '').trim())
        .where((id) => id.isNotEmpty)
        .toSet();
    final isManager = AuthStorage.currentUser?.role == UserRole.MANAGER;
    final managerDepartmentId =
        (AuthStorage.currentUser?.departmentId ?? '').trim();
    return users
        .where((u) {
          if (u.role != UserRole.EMPLOYE) return false;
          if (integratedIds.contains(u.id)) return false;
          if (!isManager) return true;
          return managerDepartmentId.isNotEmpty &&
              (u.departmentId ?? '').trim() == managerDepartmentId;
        })
        .map((u) => '${u.prenom} ${u.nom}'.trim())
        .where((s) => s.isNotEmpty)
        .toList();
  }

  Future<List<String>> getIntegrationJobs() async {
    final users = await UsersManagementApi.adminFetchUsers();
    final set = <String>{};
    for (final u in users) {
      final j = (u.jobTitle ?? '').trim();
      if (j.isNotEmpty) set.add(j);
    }
    return set.toList()..sort();
  }

  Future<List<String>> getIntegrationDepartments() async {
    final isManager = AuthStorage.currentUser?.role == UserRole.MANAGER;
    final managerDepartmentId =
        (AuthStorage.currentUser?.departmentId ?? '').trim();
    try {
      final deps = await UsersManagementApi.fetchDepartments();
      if (isManager) {
        final managerDep = deps.where((d) => d.id.trim() == managerDepartmentId);
        final names = managerDep
            .map((d) => d.name.trim())
            .where((n) => n.isNotEmpty)
            .toList();
        if (names.isNotEmpty) return names;
      }
      final names = deps
          .map((d) => d.name.trim())
          .where((n) => n.isNotEmpty)
          .toSet()
          .toList();
      names.sort();
      return names;
    } catch (_) {
      if (isManager && managerDepartmentId.isNotEmpty) {
        return [managerDepartmentId];
      }
      final users = await UsersManagementApi.adminFetchUsers();
      final set = <String>{};
      for (final u in users) {
        final d = (u.departmentId ?? '').trim();
        if (d.isNotEmpty) set.add(d);
      }
      return set.toList()..sort();
    }
  }

  Future<List<String>> getIntegrationManagers() async {
    if (AuthStorage.currentUser?.role == UserRole.MANAGER) {
      final current = AuthStorage.currentUser;
      if (current == null) return const [];
      final full = '${current.prenom} ${current.nom}'.trim();
      return full.isEmpty ? const [] : [full];
    }
    final users = await UsersManagementApi.adminFetchUsers();
    return users
        .where((u) => u.role == UserRole.ADMIN || u.role == UserRole.MANAGER)
        .map((u) => '${u.prenom} ${u.nom}'.trim())
        .where((s) => s.isNotEmpty)
        .toList();
  }

  Future<Integration> createIntegration({
    required String employeeName,
    required String jobTitle,
    required String department,
    required DateTime startDate,
    required String managerName,
  }) async {
    final users = await UsersManagementApi.adminFetchUsers();
    final current = AuthStorage.currentUser;
    final isManager = current?.role == UserRole.MANAGER;
    final managerDepartmentId = (current?.departmentId ?? '').trim();
    Utilisateur? employee;
    Utilisateur? manager;
    final eName = employeeName.trim().toLowerCase();
    final mName = managerName.trim().toLowerCase();
    for (final u in users) {
      final full = '${u.prenom} ${u.nom}'.trim().toLowerCase();
      if (employee == null && u.role == UserRole.EMPLOYE && full == eName) {
        employee = u;
      }
      if (manager == null &&
          (u.role == UserRole.ADMIN || u.role == UserRole.MANAGER) &&
          full == mName) {
        manager = u;
      }
    }
    if (employee == null || manager == null) {
      throw Exception('Employee/manager not found.');
    }
    if (isManager) {
      if (managerDepartmentId.isEmpty ||
          (employee.departmentId ?? '').trim() != managerDepartmentId) {
        throw Exception('Employee out of manager department.');
      }
      if (current == null || manager.id != current.id) {
        throw Exception('Manager can only assign to self.');
      }
    }
    final created = await EmployeeApi.instance.createIntegration(
      employeeId: employee.id,
      managerId: manager.id,
      jobTitle: jobTitle,
      department: isManager && managerDepartmentId.isNotEmpty
          ? managerDepartmentId
          : department,
      startDate: startDate,
    );
    final normalized = await _normalizeIntegrationDepartmentAsync(created);
    _employeeIntegrations = [normalized, ..._employeeIntegrations];
    return normalized;
  }

  Future<Integration?> addIntegrationTask({
    required String integrationId,
    required String title,
    required String tag,
    DateTime? dueDate,
  }) async {
    final updated = await EmployeeApi.instance.addIntegrationTask(
      integrationId: integrationId,
      title: title,
      tag: tag,
      dueDate: dueDate,
    );
    final normalized = await _normalizeIntegrationDepartmentAsync(updated);
    _employeeIntegrations = _employeeIntegrations
        .map((i) => i.id == normalized.id ? normalized : i)
        .toList();
    return normalized;
  }

  Future<Integration?> removeIntegrationTask({
    required String integrationId,
    required String taskId,
  }) async {
    final updated = await EmployeeApi.instance.removeIntegrationTask(
      integrationId: integrationId,
      taskId: taskId,
    );
    final normalized = await _normalizeIntegrationDepartmentAsync(updated);
    _employeeIntegrations = _employeeIntegrations
        .map((i) => i.id == normalized.id ? normalized : i)
        .toList();
    return normalized;
  }

  Future<Integration?> addIntegrationTraining({
    required String integrationId,
    required String title,
    required List<String> steps,
  }) async {
    final updated = await EmployeeApi.instance.addIntegrationTraining(
      integrationId: integrationId,
      title: title,
      steps: steps,
    );
    final normalized = await _normalizeIntegrationDepartmentAsync(updated);
    _employeeIntegrations = _employeeIntegrations
        .map((i) => i.id == normalized.id ? normalized : i)
        .toList();
    return normalized;
  }

  Future<Integration?> removeIntegrationTraining({
    required String integrationId,
    required String trainingId,
  }) async {
    final updated = await EmployeeApi.instance.removeIntegrationTraining(
      integrationId: integrationId,
      trainingId: trainingId,
    );
    final normalized = await _normalizeIntegrationDepartmentAsync(updated);
    _employeeIntegrations = _employeeIntegrations
        .map((i) => i.id == normalized.id ? normalized : i)
        .toList();
    return normalized;
  }

  Future<Integration?> advanceIntegrationTrainingStep({
    required String integrationId,
    required String trainingId,
    required int delta,
  }) async {
    final updated = await EmployeeApi.instance.advanceIntegrationTrainingStep(
      integrationId: integrationId,
      trainingId: trainingId,
      delta: delta,
    );
    final normalized = await _normalizeIntegrationDepartmentAsync(updated);
    _employeeIntegrations = _employeeIntegrations
        .map((i) => i.id == normalized.id ? normalized : i)
        .toList();
    return normalized;
  }

  Future<Integration?> setIntegrationTrainingDoneSteps({
    required String integrationId,
    required String trainingId,
    required int doneSteps,
  }) async {
    final updated = await EmployeeApi.instance.setIntegrationTrainingDoneSteps(
      integrationId: integrationId,
      trainingId: trainingId,
      doneSteps: doneSteps,
    );
    final normalized = await _normalizeIntegrationDepartmentAsync(updated);
    _employeeIntegrations = _employeeIntegrations
        .map((i) => i.id == normalized.id ? normalized : i)
        .toList();
    return normalized;
  }

  Future<Integration?> addIntegrationTrainingStep({
    required String integrationId,
    required String trainingId,
    required String step,
  }) async {
    final updated = await EmployeeApi.instance.addIntegrationTrainingStep(
      integrationId: integrationId,
      trainingId: trainingId,
      step: step,
    );
    final normalized = await _normalizeIntegrationDepartmentAsync(updated);
    _employeeIntegrations = _employeeIntegrations
        .map((i) => i.id == normalized.id ? normalized : i)
        .toList();
    return normalized;
  }

  Future<Integration?> updateIntegrationTrainingStep({
    required String integrationId,
    required String trainingId,
    required int stepIndex,
    required String step,
  }) async {
    final updated = await EmployeeApi.instance.updateIntegrationTrainingStep(
      integrationId: integrationId,
      trainingId: trainingId,
      stepIndex: stepIndex,
      step: step,
    );
    final normalized = await _normalizeIntegrationDepartmentAsync(updated);
    _employeeIntegrations = _employeeIntegrations
        .map((i) => i.id == normalized.id ? normalized : i)
        .toList();
    return normalized;
  }

  Future<Integration?> removeIntegrationTrainingStep({
    required String integrationId,
    required String trainingId,
    required int stepIndex,
  }) async {
    final updated = await EmployeeApi.instance.removeIntegrationTrainingStep(
      integrationId: integrationId,
      trainingId: trainingId,
      stepIndex: stepIndex,
    );
    final normalized = await _normalizeIntegrationDepartmentAsync(updated);
    _employeeIntegrations = _employeeIntegrations
        .map((i) => i.id == normalized.id ? normalized : i)
        .toList();
    return normalized;
  }

  Future<Integration?> updateIntegrationObjective({
    required String integrationId,
    required int days,
    String? title,
    double? progress,
  }) async {
    final updated = await EmployeeApi.instance.updateIntegrationObjective(
      integrationId: integrationId,
      days: days,
      title: title,
      progress: progress,
    );
    final normalized = await _normalizeIntegrationDepartmentAsync(updated);
    _employeeIntegrations = _employeeIntegrations
        .map((i) => i.id == normalized.id ? normalized : i)
        .toList();
    return normalized;
  }

  Future<bool> deleteIntegration(String integrationId) async {
    try {
      await EmployeeApi.instance.deleteIntegration(integrationId: integrationId);
      _employeeIntegrations = _employeeIntegrations
          .where((i) => i.id != integrationId)
          .toList();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<OnboardingConfig?> addOnboardingRequiredDocument({
    required String label,
  }) async {
    final cfg = await getOnboardingConfigScoped();
    final next = [
      ...cfg.requiredDocuments,
      OnboardingConfigDocument(
        id: 'req_${DateTime.now().millisecondsSinceEpoch}',
        label: label,
        iconKey: 'description',
      ),
    ];
    return EmployeeApi.instance.updateOnboardingConfig({
      "welcomeMessage": cfg.welcomeMessage,
      "defaultTasks": cfg.defaultTasks.map((e) => e.toJson()).toList(),
      "requiredDocuments": next.map((e) => e.toJson()).toList(),
      "departmentTrainings": cfg.departmentTrainings.map((e) => e.toJson()).toList(),
    });
  }

  Future<OnboardingConfig?> updateOnboardingRequiredDocument(
    OnboardingConfigDocument item,
  ) async {
    final cfg = await getOnboardingConfigScoped();
    final next = cfg.requiredDocuments
        .map((e) => e.id == item.id ? item : e)
        .toList();
    return EmployeeApi.instance.updateOnboardingConfig({
      "welcomeMessage": cfg.welcomeMessage,
      "defaultTasks": cfg.defaultTasks.map((e) => e.toJson()).toList(),
      "requiredDocuments": next.map((e) => e.toJson()).toList(),
      "departmentTrainings": cfg.departmentTrainings.map((e) => e.toJson()).toList(),
    });
  }

  Future<OnboardingConfig?> removeOnboardingRequiredDocument(String id) async {
    final cfg = await getOnboardingConfigScoped();
    final next = cfg.requiredDocuments.where((e) => e.id != id).toList();
    return EmployeeApi.instance.updateOnboardingConfig({
      "welcomeMessage": cfg.welcomeMessage,
      "defaultTasks": cfg.defaultTasks.map((e) => e.toJson()).toList(),
      "requiredDocuments": next.map((e) => e.toJson()).toList(),
      "departmentTrainings": cfg.departmentTrainings.map((e) => e.toJson()).toList(),
    });
  }

  Future<OnboardingConfig?> updateOnboardingWelcomeMessage(String message) async {
    final cfg = await getOnboardingConfigScoped();
    final updated = await EmployeeApi.instance.updateOnboardingConfig({
      "welcomeMessage": message,
      "defaultTasks": cfg.defaultTasks.map((e) => e.toJson()).toList(),
      "requiredDocuments": cfg.requiredDocuments.map((e) => e.toJson()).toList(),
      "departmentTrainings": cfg.departmentTrainings.map((e) => e.toJson()).toList(),
    });
    _employeeOnboardingConfig = updated;
    return updated;
  }

  Future<OnboardingConfig?> addOnboardingDepartmentTraining({
    required String department,
    required int modules,
    bool highlighted = false,
    String iconKey = 'school',
  }) async {
    final cfg = await getOnboardingConfigScoped();
    final next = [
      ...cfg.departmentTrainings,
      OnboardingDepartmentTraining(
        id: 'dep_tr_${DateTime.now().millisecondsSinceEpoch}',
        department: department,
        modules: modules,
        highlighted: highlighted,
        iconKey: iconKey,
      ),
    ];
    final updated = await EmployeeApi.instance.updateOnboardingConfig({
      "welcomeMessage": cfg.welcomeMessage,
      "defaultTasks": cfg.defaultTasks.map((e) => e.toJson()).toList(),
      "requiredDocuments": cfg.requiredDocuments.map((e) => e.toJson()).toList(),
      "departmentTrainings": next.map((e) => e.toJson()).toList(),
    });
    _employeeOnboardingConfig = updated;
    return updated;
  }

  Future<OnboardingConfig?> updateOnboardingDepartmentTraining(
    OnboardingDepartmentTraining item,
  ) async {
    final cfg = await getOnboardingConfigScoped();
    final next = cfg.departmentTrainings
        .map((e) => e.id == item.id ? item : e)
        .toList();
    final updated = await EmployeeApi.instance.updateOnboardingConfig({
      "welcomeMessage": cfg.welcomeMessage,
      "defaultTasks": cfg.defaultTasks.map((e) => e.toJson()).toList(),
      "requiredDocuments": cfg.requiredDocuments.map((e) => e.toJson()).toList(),
      "departmentTrainings": next.map((e) => e.toJson()).toList(),
    });
    _employeeOnboardingConfig = updated;
    return updated;
  }

  Future<OnboardingConfig?> removeOnboardingDepartmentTraining(String id) async {
    final cfg = await getOnboardingConfigScoped();
    final next = cfg.departmentTrainings.where((e) => e.id != id).toList();
    final updated = await EmployeeApi.instance.updateOnboardingConfig({
      "welcomeMessage": cfg.welcomeMessage,
      "defaultTasks": cfg.defaultTasks.map((e) => e.toJson()).toList(),
      "requiredDocuments": cfg.requiredDocuments.map((e) => e.toJson()).toList(),
      "departmentTrainings": next.map((e) => e.toJson()).toList(),
    });
    _employeeOnboardingConfig = updated;
    return updated;
  }

  Future<bool> adminReviewIncomingEmployeeDocument({
    required String employeeId,
    required String documentId,
    required EmployeeInboundDocumentStatus status,
  }) async {
    if (status == EmployeeInboundDocumentStatus.rejected) {
      try {
        await DocumentsApi.instance.delete(documentId);
      } catch (_) {}
    }
    return true;
  }

  Future<bool> adminUploadEmployeePersonalDocument({
    required String employeeId,
    required String folderLabel,
    required String fileName,
    Uint8List? fileBytes,
    String? mimeType,
  }) async {
    final bytes = fileBytes;
    if (bytes == null || bytes.isEmpty) return false;
    await DocumentsApi.instance.upload(
      bytes: bytes,
      filename: fileName,
      kind: 'shared_document',
      ownerId: employeeId,
    );
    return true;
  }

  static Candidature? updateMyApplicationDraft({
    required String applicationId,
    String? fullName,
    String? email,
    String? phone,
    String? motivationText,
  }) {
    final idx = _applications.indexWhere((a) => a.id == applicationId);
    if (idx == -1) return null;
    final old = _applications[idx];
    final form = Map<String, String>.from(old.formAnswers);
    if (fullName != null) form['full_name'] = fullName;
    if (email != null) form['email'] = email;
    if (phone != null) form['phone'] = phone;
    final updated = old.copyWith(
      userFullName: fullName ?? old.userFullName,
      userEmail: email ?? old.userEmail,
      userPhone: phone ?? old.userPhone,
      motivationText: motivationText ?? old.motivationText,
      formAnswers: form,
    );
    _applications[idx] = updated;
    return updated;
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
    Iterable<Offre> results = _offers.where(
      (o) => o.statut == OffreStatut.PUBLIEE,
    );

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
        list.sort(
          (a, b) => a.titre.toLowerCase().compareTo(b.titre.toLowerCase()),
        );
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
  static List<Candidature> getMyApplicationsInProgress() {
    final userId = AuthStorage.currentUser?.id;
    if (userId == null) return [];

    final list = _applications.where((c) {
      if (c.candidatId != userId) return false;
      return c.statut != CandidatureStatut.CONTRACT_SIGNED &&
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
      return c.statut == CandidatureStatut.CONTRACT_SIGNED ||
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

    _applications.removeWhere(
      (c) => c.id == applicationId && c.candidatId == userId,
    );
    _favAppSet(userId).remove(applicationId);
  }

  static bool hasAppliedToOffer(String offerId) {
    final userId = AuthStorage.currentUser?.id;
    if (userId == null) return false;
    return _applications.any(
      (c) => c.candidatId == userId && c.offreId == offerId,
    );
  }

  static Candidature? applyToOffer(
    String offerId, {
    bool quickApply = true,
    ProfileDocument? cv,
    ProfileDocument? lm,
  }) {
    final userId = AuthStorage.currentUser?.id;
    if (userId == null) return null;

    if (hasAppliedToOffer(offerId)) return null;

    final offer = getOfferById(offerId);
    if (offer == null || offer.statut != OffreStatut.PUBLIEE) return null;

    final newId =
        'c${_applications.length + 1}_${DateTime.now().millisecondsSinceEpoch}';

    final String? cvUrl = (cv == null) ? null : _storeMockDoc(cv);
    final String? lmUrl = (lm == null) ? null : _storeMockDoc(lm);

    final c = Candidature(
      id: newId,
      offreId: offerId,
      candidatId: userId,
      statut: CandidatureStatut.ENVOYEE,
      quickApply: quickApply,
      appliedAt: DateTime.now(),
      stepCurrent: 1,
      stepTotal: 6,
      nextStepLabel: 'Qualification (Interne)',
      cvUrl: cvUrl,
      lmUrl: lmUrl,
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

  // ===========================================================
  // AJOUTS ADMIN
  // ===========================================================
  static Utilisateur? getUserById(String id) {
    try {
      return _users.firstWhere((u) => u.id == id);
    } catch (_) {
      return null;
    }
  }

  static List<Utilisateur> getRecruiters() {
    return _users
        .where((u) => u.role == UserRole.ADMIN || u.role == UserRole.MANAGER)
        .toList();
  }

  static List<String> getDepartments() {
    final set = <String>{};
    for (final o in _offers) {
      if (o.department != null && o.department!.trim().isNotEmpty) {
        set.add(o.department!.trim());
      }
    }
    final list = set.toList();
    list.sort();
    return list;
  }

  // ===========================================================
  // ADMIN: Update User (Utilisateur) by id
  // ===========================================================
  static Utilisateur? adminUpdateUserById({
    required String userId,
    String? nom,
    String? prenom,
    String? email,
    String? telephone,
    int? age,
    Gender? gender,
    SituationFamiliale? situationFamiliale,
    Degree? degree,
    bool? childrend,
    int? nmbrChildren,

    // AJOUTS
    String? lieuResidence,
    DateTime? dateNaissance,
  }) {
    final role = AuthStorage.currentUser?.role;
    if (!_isStaffRole(role)) return null;

    final idx = _users.indexWhere((u) => u.id == userId);
    if (idx == -1) return null;

    final old = _users[idx];

    final updated = old.copyWith(
      nom: nom ?? old.nom,
      prenom: prenom ?? old.prenom,
      email: email ?? old.email,
      telephone: telephone ?? old.telephone,
      age: age ?? old.age,
      gender: gender ?? old.gender,
      situationFamiliale: situationFamiliale ?? old.situationFamiliale,
      degree: degree ?? old.degree,
      childrend: childrend ?? old.childrend,
      nmbrChildren: nmbrChildren ?? old.nmbrChildren,

      lieuResidence: lieuResidence ?? old.lieuResidence,
      dateNaissance: dateNaissance ?? old.dateNaissance,
    );

    _users[idx] = updated;

    if (AuthStorage.currentUser?.id == updated.id) {
      unawaited(AuthStorage.saveUser(updated));
    }

    return updated;
  }

  // ===========================================================
  // ADMIN: Update Candidature details by id
  // ===========================================================
  static Candidature? adminUpdateCandidatureDetails({
    required String candidatureId,
    CandidatureStatut? statut,
    String? recruteurId,
    String? intervieweurId,
    DateTime? datePostulation,
    int? salairePropose,
    int? salaireAttendu,
    String? source,
    DateTime? dateEntretien,
    String? cvUrl,
    String? lmUrl,
    bool? quickApply,
    int? stepCurrent,
    int? stepTotal,
    String? nextStepLabel,
    String? feedbackMessage,
    String? departement,
  }) {
    final role = AuthStorage.currentUser?.role;
    if (!_isStaffRole(role)) return null;

    final idx = _applications.indexWhere((c) => c.id == candidatureId);
    if (idx == -1) return null;

    final old = _applications[idx];

    int nextStepCurrent = old.stepCurrent;
    int nextStepTotal = old.stepTotal;
    String nextLabel = old.nextStepLabel ?? '';

    if (statut != null) {
      final mapped = _mapStageToProgress(statut);
      nextStepCurrent = mapped.stepCurrent;
      nextStepTotal = mapped.stepTotal;
      nextLabel = mapped.nextStepLabel;
    }

    final updated = old.copyWith(
      statut: statut ?? old.statut,
      recruteurId: recruteurId ?? old.recruteurId,
      intervieweurId: intervieweurId ?? old.intervieweurId,
      datePostulation: datePostulation ?? old.datePostulation,
      salairePropose: salairePropose ?? old.salairePropose,
      salaireAttendu: salaireAttendu ?? old.salaireAttendu,
      source: source ?? old.source,
      dateEntretien: dateEntretien ?? old.dateEntretien,
      cvUrl: cvUrl ?? old.cvUrl,
      lmUrl: lmUrl ?? old.lmUrl,
      quickApply: quickApply ?? old.quickApply,
      stepCurrent: stepCurrent ?? nextStepCurrent,
      stepTotal: stepTotal ?? nextStepTotal,
      nextStepLabel:
          nextStepLabel ?? (statut != null ? nextLabel : old.nextStepLabel),
      feedbackMessage: feedbackMessage ?? old.feedbackMessage,
      departement: departement ?? old.departement,
    );

    _applications[idx] = updated;

    if (statut == CandidatureStatut.CONTRACT_SIGNED) {
      _tryCreateEmployeeFromCandidature(updated);
    }

    return updated;
  }

  static List<Candidature> adminGetApplications({
    String query = '',
    CandidatureStatut? stageFilter,
    String? recruiterId,
    String? department,
    DateTime? appliedFrom,
    DateTime? appliedTo,
  }) {
    final q = query.trim().toLowerCase();

    bool matchesQuery(Candidature c) {
      if (q.isEmpty) return true;
      final user = getUserById(c.candidatId);
      final offer = getOfferById(c.offreId);
      final name = '${user?.prenom ?? ''} ${user?.nom ?? ''}'.toLowerCase();
      final title = (offer?.titre ?? '').toLowerCase();
      final email = (user?.email ?? '').toLowerCase();
      return name.contains(q) || title.contains(q) || email.contains(q);
    }

    bool matchesStage(Candidature c) {
      if (stageFilter == null) return true;
      return c.normalizedStage() == stageFilter;
    }

    bool matchesRecruiter(Candidature c) {
      if (recruiterId == null || recruiterId.isEmpty) return true;
      return c.recruteurId == recruiterId;
    }

    bool matchesDept(Candidature c) {
      if (department == null || department.isEmpty) return true;
      final offer = getOfferById(c.offreId);
      return (offer?.department ?? c.departement) == department;
    }

    bool matchesDate(Candidature c) {
      if (appliedFrom != null && c.appliedAt.isBefore(appliedFrom))
        return false;
      if (appliedTo != null && c.appliedAt.isAfter(appliedTo)) return false;
      return true;
    }

    final list = _applications
        .where(matchesQuery)
        .where(matchesStage)
        .where(matchesRecruiter)
        .where(matchesDept)
        .where(matchesDate)
        .toList();

    list.sort((a, b) => b.appliedAt.compareTo(a.appliedAt));
    return list;
  }

  static Candidature? adminUpdateApplicationStage({
    required String candidatureId,
    required CandidatureStatut newStage,
  }) {
    final index = _applications.indexWhere((c) => c.id == candidatureId);
    if (index == -1) return null;

    final old = _applications[index];
    final mapped = _mapStageToProgress(newStage);

    final updated = old.copyWith(
      statut: newStage,
      stepCurrent: mapped.stepCurrent,
      stepTotal: mapped.stepTotal,
      nextStepLabel: mapped.nextStepLabel,
      feedbackMessage: (newStage == CandidatureStatut.REFUSEE)
          ? 'Candidature refusée'
          : old.feedbackMessage,
    );

    _applications[index] = updated;

    if (newStage == CandidatureStatut.CONTRACT_SIGNED) {
      _tryCreateEmployeeFromCandidature(updated);
    }

    return updated;
  }

  static _StageProgress _mapStageToProgress(CandidatureStatut stage) {
    const total = 6;

    switch (stage) {
      case CandidatureStatut.ENVOYEE:
        return const _StageProgress(
          stepCurrent: 1,
          stepTotal: total,
          nextStepLabel: 'Qualification (Interne)',
        );
      case CandidatureStatut.QUALIFICATION_INTERNE:
      case CandidatureStatut.EN_REVISION:
        return const _StageProgress(
          stepCurrent: 2,
          stepTotal: total,
          nextStepLabel: 'First Interview',
        );
      case CandidatureStatut.FIRST_INTERVIEW:
      case CandidatureStatut.ENTRETIEN:
        return const _StageProgress(
          stepCurrent: 3,
          stepTotal: total,
          nextStepLabel: 'Second Interview',
        );
      case CandidatureStatut.SECOND_INTERVIEW:
        return const _StageProgress(
          stepCurrent: 4,
          stepTotal: total,
          nextStepLabel: 'Contract Proposal',
        );
      case CandidatureStatut.CONTRACT_PROPOSAL:
        return const _StageProgress(
          stepCurrent: 5,
          stepTotal: total,
          nextStepLabel: 'Contract Signed',
        );
      case CandidatureStatut.CONTRACT_SIGNED:
      case CandidatureStatut.ACCEPTEE:
        return const _StageProgress(
          stepCurrent: 6,
          stepTotal: total,
          nextStepLabel: 'Terminé',
        );
      case CandidatureStatut.REFUSEE:
        return const _StageProgress(
          stepCurrent: 0,
          stepTotal: total,
          nextStepLabel: 'Refusée',
        );
    }
  }

  static void _tryCreateEmployeeFromCandidature(Candidature c) {
    final candidate = getUserById(c.candidatId);
    if (candidate == null) return;

    if (candidate.role == UserRole.EMPLOYE) return;

    final updated = candidate.copyWith(role: UserRole.EMPLOYE);
    final idx = _users.indexWhere((u) => u.id == updated.id);
    if (idx != -1) {
      _users[idx] = updated;
    }
  }

  // ===========================================================
  // CONTRATS: CRUD MOCK + règles
  // ===========================================================
  static Contract? getContractByCandidatureId(String candidatureId) {
    try {
      return _contracts.firstWhere((c) => c.candidatureId == candidatureId);
    } catch (_) {
      return null;
    }
  }

  static List<Contract> getContractsByEmployeeId(String employeeId) {
    final list = _contracts.where((c) => c.candidatId == employeeId).toList();
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  static bool deleteContract(String contractId) {
    final role = AuthStorage.currentUser?.role;
    if (!_isStaffRole(role)) return false;

    final existed = _contracts.any((c) => c.id == contractId);
    if (!existed) return false;

    _contracts.removeWhere((c) => c.id == contractId);
    return true;
  }

  static Contract? upsertContractFromCandidature({
    required String candidatureId,
    required ContractStatus status,
    String? salaryText,
    String? startDateText,
    String? notes,
  }) {
    final role = AuthStorage.currentUser?.role;
    if (!_isStaffRole(role)) return null;

    final cand = getCandidatureById(candidatureId);
    if (cand == null) return null;

    final stage = cand.normalizedStage();
    final canCreate =
        stage == CandidatureStatut.CONTRACT_PROPOSAL ||
        stage == CandidatureStatut.CONTRACT_SIGNED;
    if (!canCreate) return null;

    final offer = getOfferById(cand.offreId);
    final user = getUserById(cand.candidatId);

    if (offer == null || user == null) return null;

    final existing = getContractByCandidatureId(candidatureId);
    if (existing != null) {
      final updated = existing.copyWith(
        status: status,
        salaryText: salaryText,
        startDateText: startDateText,
        notes: notes,
        updatedAt: DateTime.now(),
      );
      final idx = _contracts.indexWhere((c) => c.id == existing.id);
      if (idx != -1) _contracts[idx] = updated;

      if (status == ContractStatus.SIGNED &&
          cand.normalizedStage() != CandidatureStatut.CONTRACT_SIGNED) {
        adminUpdateApplicationStage(
          candidatureId: candidatureId,
          newStage: CandidatureStatut.CONTRACT_SIGNED,
        );
      }

      return updated;
    }

    final id = 'ct_${DateTime.now().millisecondsSinceEpoch}';
    final now = DateTime.now();

    final created = Contract(
      id: id,
      candidatureId: candidatureId,
      offerId: offer.id,
      candidatId: user.id,
      recruiterId: AuthStorage.currentUser?.id ?? 'staff',
      createdAt: now,
      updatedAt: now,
      status: status,
      candidatNom: user.nom,
      candidatPrenom: user.prenom,
      candidatEmail: user.email,
      candidatTelephone: user.telephone,
      candidatAge: user.age,
      candidatDegree: user.degree,
      candidatHasChildren: user.childrend,
      candidatChildrenCount: user.nmbrChildren,
      offerTitle: offer.titre,
      offerCompany: offer.entreprise,
      offerLocation: offer.lieu,
      salaryText: salaryText,
      startDateText: startDateText,
      notes: notes,
    );

    _contracts.add(created);

    if (status == ContractStatus.SIGNED &&
        cand.normalizedStage() != CandidatureStatut.CONTRACT_SIGNED) {
      adminUpdateApplicationStage(
        candidatureId: candidatureId,
        newStage: CandidatureStatut.CONTRACT_SIGNED,
      );
    }

    return created;
  }

  // ---------------------------
  // User Methods
  // ---------------------------
  static List<Utilisateur> getAllUsers() => _users;

  // ---------------------------
  // Profil candidat (AJOUTS)
  // ---------------------------
  static Utilisateur? getMyProfile() => AuthStorage.currentUser;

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

    // AJOUTS
    String? lieuResidence,
    DateTime? dateNaissance,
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

      lieuResidence: lieuResidence ?? u.lieuResidence,
      dateNaissance: dateNaissance ?? u.dateNaissance,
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
    unawaited(AuthStorage.saveUser(updated));

    final idx = _users.indexWhere((x) => x.id == updated.id);
    if (idx != -1) {
      _users[idx] = updated;
    }
  }
}

class _StageProgress {
  final int stepCurrent;
  final int stepTotal;
  final String nextStepLabel;

  const _StageProgress({
    required this.stepCurrent,
    required this.stepTotal,
    required this.nextStepLabel,
  });
}
