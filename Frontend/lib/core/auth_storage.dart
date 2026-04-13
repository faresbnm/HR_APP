import '../models/utilisateur.dart';

class AuthStorage {
  static String? _accessToken;
  static String? _refreshToken;
  static Utilisateur? _currentUser;

  static Future<void> saveTokens(String access, String refresh) async {
    _accessToken = access;
    _refreshToken = refresh;
  }

  static Future<void> saveUser(Utilisateur user) async {
    _currentUser = user;
  }

  static Future<void> updateUser(Utilisateur user) async {
    _currentUser = user;
  }

  static String? get accessToken => _accessToken;
  static String? get refreshToken => _refreshToken;
  static Utilisateur? get currentUser => _currentUser;

  static bool get isAuthenticated => _accessToken != null;

  static Future<void> logout() async {
    _accessToken = null;
    _refreshToken = null;
    _currentUser = null;
  }
}
