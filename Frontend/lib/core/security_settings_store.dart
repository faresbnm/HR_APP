import 'package:shared_preferences/shared_preferences.dart';

class SecuritySettingsStore {
  const SecuritySettingsStore();

  static const String _kBiometricEnabled = 'biometricEnabled';
  static const String _kSessionTimeoutMinutes = 'sessionTimeoutMinutes';
  static const String _kScreenshotBlocked = 'screenshotBlocked';
  static const String _kHasPasswordChangedMock = 'hasPasswordChangedMock';

  Future<bool> getBiometricEnabled() async {
    final p = await SharedPreferences.getInstance();
    return p.getBool(_kBiometricEnabled) ?? false;
  }

  Future<void> setBiometricEnabled(bool v) async {
    final p = await SharedPreferences.getInstance();
    await p.setBool(_kBiometricEnabled, v);
  }

  Future<int> getSessionTimeoutMinutes() async {
    final p = await SharedPreferences.getInstance();
    return p.getInt(_kSessionTimeoutMinutes) ?? 15;
  }

  Future<void> setSessionTimeoutMinutes(int minutes) async {
    final p = await SharedPreferences.getInstance();
    await p.setInt(_kSessionTimeoutMinutes, minutes);
  }

  Future<bool> getScreenshotBlocked() async {
    final p = await SharedPreferences.getInstance();
    return p.getBool(_kScreenshotBlocked) ?? false;
  }

  Future<void> setScreenshotBlocked(bool v) async {
    final p = await SharedPreferences.getInstance();
    await p.setBool(_kScreenshotBlocked, v);
  }

  Future<bool> getHasPasswordChangedMock() async {
    final p = await SharedPreferences.getInstance();
    return p.getBool(_kHasPasswordChangedMock) ?? false;
  }

  Future<void> setHasPasswordChangedMock(bool v) async {
    final p = await SharedPreferences.getInstance();
    await p.setBool(_kHasPasswordChangedMock, v);
  }
}
