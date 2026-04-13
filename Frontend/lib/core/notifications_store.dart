import 'dart:async';

import 'package:flutter/foundation.dart';

import 'auth_storage.dart';
import '../models/app_notification.dart';
import 'local_notifications_service.dart';
import 'notification_settings_store.dart';
import 'notifications_api.dart';

class NotificationsStore extends ChangeNotifier {
  NotificationsStore._();
  static final NotificationsStore instance = NotificationsStore._();

  String? _loadedForUserId;

  bool _loaded = false;
  List<AppNotification> _all = [];
  final Set<String> _seenIds = {};
  static const Duration _dedupeWindow = Duration(seconds: 10);

  int _serverUnreadCount = 0;

  Timer? _pollTimer;
  Duration _pollInterval = const Duration(seconds: 5);

  bool get loaded => _loaded;

  /// Utilisé pour afficher un badge (red dot / compteur)
  /// même si la liste n'est pas chargée.
  int unreadBadgeCount() {
    final s = NotificationSettingsStore.instance;
    if (!s.enabled) return 0;
    return _serverUnreadCount;
  }

  Future<void> init({
    Duration pollInterval = const Duration(seconds: 5),
  }) async {
    final uid = AuthStorage.currentUser?.id;
    if (uid == null) return;

    _pollInterval = pollInterval;

    // Si l'utilisateur a changé (logout/login), on repart propre.
    if (_loadedForUserId != null && _loadedForUserId != uid) {
      _hardReset(keepSettings: true);
    }

    if (_loaded) {
      // Déjà initialisé pour ce user: on s'assure juste du polling.
      _ensurePolling();
      return;
    }

    _loadedForUserId = uid;

    await NotificationSettingsStore.instance.init();

    // Si les settings changent (enabled/approvals/updates), on rafraîchit l'UI.
    NotificationSettingsStore.instance.removeListener(_onSettingsChanged);
    NotificationSettingsStore.instance.addListener(_onSettingsChanged);

    // Charger une première fois (sans jamais casser l'app si réseau KO).
    try {
      await refresh();
      _seenIds
        ..clear()
        ..addAll(_all.map((n) => n.id));
    } catch (_) {}
    await refreshUnreadCount();

    _loaded = true;
    _ensurePolling();
    notifyListeners();
  }

  void _onSettingsChanged() {
    notifyListeners();
  }

  void _ensurePolling() {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(_pollInterval, (_) async {
      await _pollTick();
    });
  }

  Future<void> _pollTick() async {
    final before = _serverUnreadCount;
    await refreshUnreadCount();
    if (_serverUnreadCount > before) {
      await refresh(showLocalNotifications: true);
    }
  }

  void _sortDesc() {
    _all.sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  List<AppNotification> _dedupe(List<AppNotification> input) {
    if (input.length < 2) return input;

    final sorted = [...input]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final lastSeenByContent = <String, DateTime>{};
    final out = <AppNotification>[];

    for (final n in sorted) {
      final key = '${n.category}|${n.title}|${n.body}';
      final lastTs = lastSeenByContent[key];

      if (lastTs != null &&
          (lastTs.difference(n.createdAt)).abs() <= _dedupeWindow) {
        continue;
      }

      lastSeenByContent[key] = n.createdAt;
      out.add(n);
    }

    return out;
  }

  List<AppNotification> allVisible() {
    final s = NotificationSettingsStore.instance;

    if (!s.enabled) return [];

    bool allow(AppNotification n) {
      // MVP: on ne filtre que les 2 catégories réglables
      if (n.category == NotificationCategory.approvals)
        return s.approvalsEnabled;
      if (n.category == NotificationCategory.updates) return s.updatesEnabled;
      return true;
    }

    return _all.where(allow).toList();
  }

  List<AppNotification> unreadVisible() {
    return allVisible().where((n) => !n.isRead).toList();
  }

  int unreadCountFromList() => unreadVisible().length;

  Future<void> refresh({bool showLocalNotifications = false}) async {
    try {
      final list = await NotificationsApi.list();
      final deduped = _dedupe(list);
      final incomingById = <String, AppNotification>{
        for (final n in deduped) n.id: n,
      };
      final newIds = incomingById.keys
          .where((id) => !_seenIds.contains(id))
          .toList();

      _all = deduped;
      _sortDesc();

      if (showLocalNotifications && newIds.isNotEmpty) {
        final visible = allVisible();
        final visibleIds = visible.map((n) => n.id).toSet();
        for (final id in newIds) {
          final n = incomingById[id];
          if (n == null) continue;
          if (!visibleIds.contains(id)) continue;
          if (n.isRead) continue;
          await LocalNotificationsService.instance.show(n);
        }
      }

      _seenIds.addAll(incomingById.keys);
      notifyListeners();
    } catch (_) {
      // silencieux
    }
  }

  Future<void> refreshUnreadCount() async {
    // Source de vérité côté serveur.
    try {
      final c = await NotificationsApi.unreadCount();
      if (c != _serverUnreadCount) {
        _serverUnreadCount = c;
        notifyListeners();
      }
    } catch (_) {
      // silencieux: on ne casse pas l'app si réseau KO
    }
  }

  Future<void> markAsRead(String id) async {
    final idx = _all.indexWhere((n) => n.id == id);
    if (idx == -1) return;

    final old = _all[idx];
    if (old.isRead) return;

    await NotificationsApi.markRead(id, isRead: true);
    _all[idx] = old.copyWith(isRead: true);

    // garder le badge à jour
    await refreshUnreadCount();
    notifyListeners();
  }

  Future<void> markAllAsRead() async {
    await NotificationsApi.markAllRead();
    _all = _all.map((n) => n.copyWith(isRead: true)).toList();
    _serverUnreadCount = 0;
    notifyListeners();
  }

  /// À appeler sur logout (ou avant une nouvelle connexion).
  void reset() {
    _hardReset(keepSettings: true);
    notifyListeners();
  }

  void _hardReset({required bool keepSettings}) {
    _pollTimer?.cancel();
    _pollTimer = null;

    _loaded = false;
    _loadedForUserId = null;

    _all = [];
    _seenIds.clear();
    _serverUnreadCount = 0;

    if (!keepSettings) {
      // Si un jour tu veux reset aussi les prefs, tu peux l'ajouter.
    }

    NotificationSettingsStore.instance.removeListener(_onSettingsChanged);
  }
}
