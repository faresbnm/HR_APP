import 'package:flutter/foundation.dart';

class ScreenshotProtection {
  /// Retourne true si appliqué réellement, false si non supporté
  static Future<bool> setBlocked(bool blocked) async {
    if (kIsWeb) return false;

    // Android only: flutter_windowmanager
    // Décommente si tu ajoutes la dépendance flutter_windowmanager
    /*
    try {
      if (defaultTargetPlatform == TargetPlatform.android) {
        if (blocked) {
          await FlutterWindowManager.addFlags(FlutterWindowManager.FLAG_SECURE);
        } else {
          await FlutterWindowManager.clearFlags(FlutterWindowManager.FLAG_SECURE);
        }
        return true;
      }
      return false;
    } catch (_) {
      return false;
    }
    */

    // Sans plugin: pas de blocage réel
    return false;
  }
}
