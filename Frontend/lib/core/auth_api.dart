import 'package:dio/dio.dart';

import '../models/utilisateur.dart';
import 'auth_storage.dart';
import 'notifications_store.dart';
import 'http_client.dart';

class AuthApiException implements Exception {
  final String message;
  AuthApiException(this.message);
  @override
  String toString() => message;
}

class AuthApi {
  AuthApi._();
  static final AuthApi instance = AuthApi._();

  Dio get _dio => HttpClient.instance.dio;

  String _extractErrorMessage(dynamic data) {
    if (data == null) return "Erreur inconnue.";

    String? firstMsg(dynamic v) {
      if (v == null) return null;
      if (v is List && v.isNotEmpty) return v.first.toString();
      return v.toString();
    }

    if (data is String) return data;

    if (data is Map) {
      if (data.containsKey('message')) return firstMsg(data['message']) ?? "Erreur.";
      if (data.containsKey('detail')) return firstMsg(data['detail']) ?? "Erreur.";

      final parts = <String>[];
      data.forEach((k, v) {
        final msg = firstMsg(v);
        if (msg != null && msg.trim().isNotEmpty) {
          parts.add("$k: $msg");
        }
      });
      if (parts.isNotEmpty) return parts.join("\n");
    }

    return data.toString();
  }

  Future<Utilisateur> login({
    required String email,
    required String password,
  }) async {
    // Très important: vider l’état local avant une nouvelle connexion
    NotificationsStore.instance.reset();
    await AuthStorage.logout();

    try {
      final tokenRes = await _dio.post('/token/', data: {
        'email': email.trim(),
        'password': password,
      });

      final access = tokenRes.data['access'] as String?;
      final refresh = tokenRes.data['refresh'] as String?;
      if (access == null || refresh == null) {
        throw AuthApiException("Tokens manquants dans la réponse /token/.");
      }

      await AuthStorage.saveTokens(access, refresh);

      final meRes = await _dio.get('/me/');
      final userJson = Map<String, dynamic>.from(meRes.data as Map);
      final user = Utilisateur.fromJson(userJson);

      await AuthStorage.saveUser(user);
      return user;
    } on DioException catch (e) {
      // Si /me échoue après avoir sauvegardé les tokens, on nettoie.
      await AuthStorage.logout();
      throw AuthApiException(_extractErrorMessage(e.response?.data));
    } catch (e) {
      await AuthStorage.logout();
      throw AuthApiException(e.toString());
    }
  }

  Future<Utilisateur> register({
    required String nom,
    required String prenom,
    required String email,
    required String password,
    required String telephone,
    required int age,
    required String gender,
    required String situationFamilial,
    required bool children,
    required int nbrChildren,
    String? jobTitle,
    List<String>? experiences,
  }) async {
    try {
      final res = await _dio.post('/register/', data: {
        'nom': nom,
        'prenom': prenom,
        'email': email,
        'password': password,
        'telephone': telephone,
        'age': age,
        'gender': gender,
        'situation_familial': situationFamilial,
        'children': children,
        'nbr_children': children ? nbrChildren : 0,
        'jobTitle': jobTitle,
        'experiences': experiences ?? [],
      });

      final access = res.data['access'] as String?;
      final refresh = res.data['refresh'] as String?;
      if (access == null || refresh == null) {
        throw AuthApiException("Inscription OK, mais tokens manquants.");
      }

      await AuthStorage.saveTokens(access, refresh);

      final meRes = await _dio.get('/me/');
      final userJson = Map<String, dynamic>.from(meRes.data as Map);
      final user = Utilisateur.fromJson(userJson);

      await AuthStorage.saveUser(user);
      return user;
    } on DioException catch (e) {
      final msg = _extractErrorMessage(e.response?.data);
      throw AuthApiException(msg);
    }
  }

  Future<({String status, String? signupToken, Utilisateur? user})> googleStart({
    String? idToken,
    String? accessToken,
  }) async {
    if ((idToken == null || idToken.isEmpty) && (accessToken == null || accessToken.isEmpty)) {
      throw AuthApiException("idToken ou accessToken requis.");
    }

    try {
      final data = <String, dynamic>{};
      if (idToken != null && idToken.isNotEmpty) data['id_token'] = idToken;
      if (accessToken != null && accessToken.isNotEmpty) data['access_token'] = accessToken;

      final res = await _dio.post('/auth/google/start/', data: data);

      final status = (res.data['status'] as String?) ?? 'UNKNOWN';

      if (status == 'LOGIN') {
        final access = res.data['access'] as String?;
        final refresh = res.data['refresh'] as String?;
        if (access == null || refresh == null) {
          throw AuthApiException("Tokens manquants après LOGIN.");
        }

        await AuthStorage.saveTokens(access, refresh);

        final meRes = await _dio.get('/me/');
        final userJson = Map<String, dynamic>.from(meRes.data as Map);
        final user = Utilisateur.fromJson(userJson);
        await AuthStorage.saveUser(user);

        return (status: 'LOGIN', signupToken: null, user: user);
      }

      if (status == 'SIGNUP_REQUIRED') {
        final signupToken = res.data['signup_token'] as String?;
        if (signupToken == null) throw AuthApiException("signup_token manquant.");
        return (status: 'SIGNUP_REQUIRED', signupToken: signupToken, user: null);
      }

      throw AuthApiException("Réponse inattendue: $status");
    } on DioException catch (e) {
      throw AuthApiException(_extractErrorMessage(e.response?.data));
    }
  }

  Future<Utilisateur> googleComplete({
    required String signupToken,
    required String nom,
    required String prenom,
    required String telephone,
    required int age,
    required String gender,
    required String situationFamilial,
    required bool children,
    required int nbrChildren,
    String? jobTitle,
    List<String>? experiences,
    String? password,
  }) async {
    try {
      final res = await _dio.post('/auth/google/complete/', data: {
        'signup_token': signupToken,
        'nom': nom,
        'prenom': prenom,
        'telephone': telephone,
        'age': age,
        'gender': gender,
        'situation_familial': situationFamilial,
        'children': children,
        'nbr_children': children ? nbrChildren : 0,
        'jobTitle': jobTitle,
        'experiences': experiences ?? [],
        if (password != null && password.trim().isNotEmpty) 'password': password.trim(),
      });

      final access = res.data['access'] as String?;
      final refresh = res.data['refresh'] as String?;
      if (access == null || refresh == null) {
        throw AuthApiException("Inscription Google OK, mais tokens manquants.");
      }

      await AuthStorage.saveTokens(access, refresh);

      final meRes = await _dio.get('/me/');
      final userJson = Map<String, dynamic>.from(meRes.data as Map);
      final user = Utilisateur.fromJson(userJson);
      await AuthStorage.saveUser(user);

      return user;
    } on DioException catch (e) {
      throw AuthApiException(_extractErrorMessage(e.response?.data));
    }
  }

  Future<void> logout() async {
    final refresh = AuthStorage.refreshToken;
    try {
      if (refresh != null) {
        await _dio.post('/logout/', data: {'refresh': refresh});
      }
    } catch (_) {}
    await AuthStorage.logout();
    NotificationsStore.instance.reset();
  }

  Future<void> changePassword({
    required String oldPassword,
    required String newPassword,
  }) async {
    try {
      await _dio.post(
        '/password/change/',
        data: {
          'old_password': oldPassword,
          'new_password': newPassword,
        },
      );
    } on DioException catch (e) {
      final msg = _extractErrorMessage(e.response?.data);
      throw AuthApiException(msg);
    }
  }
}