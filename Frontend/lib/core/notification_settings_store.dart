import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class NotificationSettingsStore extends ChangeNotifier {
  NotificationSettingsStore._();
  static final NotificationSettingsStore instance = NotificationSettingsStore._();

  static const _kEnabled = 'notif_enabled';
  static const _kApprovals = 'notif_cat_approvals';
  static const _kUpdates = 'notif_cat_updates';

  bool _loaded = false;

  bool _enabled = true;
  bool _approvals = true;
  bool _updates = true;

  bool get loaded => _loaded;

  bool get enabled => _enabled;
  bool get approvalsEnabled => _approvals;
  bool get updatesEnabled => _updates;

  Future<void> init() async {
    if (_loaded) return;
    final p = await SharedPreferences.getInstance();

    _enabled = p.getBool(_kEnabled) ?? true;
    _approvals = p.getBool(_kApprovals) ?? true;
    _updates = p.getBool(_kUpdates) ?? true;

    _loaded = true;
    notifyListeners();
  }

  Future<void> setEnabled(bool v) async {
    _enabled = v;
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setBool(_kEnabled, v);
  }

  Future<void> setApprovalsEnabled(bool v) async {
    _approvals = v;
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setBool(_kApprovals, v);
  }

  Future<void> setUpdatesEnabled(bool v) async {
    _updates = v;
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setBool(_kUpdates, v);
  }
}
