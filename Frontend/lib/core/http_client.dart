import 'dart:async';
import 'package:dio/dio.dart';

import 'api_config.dart';
import 'auth_storage.dart';

class HttpClient {
  HttpClient._() {
    _dio = Dio(BaseOptions(
      baseUrl: ApiConfig.baseUrl,
      headers: const {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      },
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 20),
    ));

    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) {
        final access = AuthStorage.accessToken;

        // Utilise uri.path (toujours normalisé avec un '/' au début)
        final path = options.uri.path;

        final isAuthEndpoint = _isAuthEndpoint(path);

        if (access != null && !isAuthEndpoint) {
          options.headers['Authorization'] = 'Bearer $access';
        } else {
          // Très important: ne jamais laisser traîner un vieux Authorization
          options.headers.remove('Authorization');
        }

        handler.next(options);
      },
      onError: (err, handler) async {
        final status = err.response?.statusCode;
        final req = err.requestOptions;
        final path = req.uri.path;

        final alreadyRetried = (req.extra['retried'] == true);
        final isRefreshCall = path.startsWith('/token/refresh');
        final isAuthFlowCall = _isAuthEndpoint(path);

        // Ne refresh JAMAIS pendant un login/register/google-start/etc.
        if (status == 401 && !alreadyRetried && !isRefreshCall && !isAuthFlowCall) {
          final ok = await _refreshAccessToken();
          if (ok) {
            req.extra['retried'] = true;

            // Retenter sans conserver un Authorization potentiellement ancien
            final headers = Map<String, dynamic>.from(req.headers);
            headers.remove('Authorization');

            final res = await _dio.request(
              req.path,
              data: req.data,
              queryParameters: req.queryParameters,
              options: Options(
                method: req.method,
                headers: headers,
                responseType: req.responseType,
                contentType: req.contentType,
              ),
            );
            return handler.resolve(res);
          } else {
            await AuthStorage.logout();
          }
        }

        handler.next(err);
      },
    ));
  }

  static final HttpClient instance = HttpClient._();
  late final Dio _dio;

  Dio get dio => _dio;

  Completer<bool>? _refreshLock;

  static bool _isAuthEndpoint(String path) {
    // Endpoints où il ne faut PAS injecter Authorization
    // et où il ne faut PAS lancer un refresh automatique
    return path.startsWith('/token') ||
        path.startsWith('/register') ||
        path.startsWith('/auth/google') ||
        path.startsWith('/password/reset');
  }

  Future<bool> _refreshAccessToken() async {
    final refresh = AuthStorage.refreshToken;
    if (refresh == null) return false;

    if (_refreshLock != null) return _refreshLock!.future;
    _refreshLock = Completer<bool>();

    try {
      final res = await _dio.post('/token/refresh/', data: {'refresh': refresh});
      final access = res.data['access'] as String?;
      if (access == null || access.isEmpty) {
        _refreshLock!.complete(false);
        return false;
      }
      await AuthStorage.saveTokens(access, refresh);
      _refreshLock!.complete(true);
      return true;
    } catch (_) {
      _refreshLock!.complete(false);
      return false;
    } finally {
      _refreshLock = null;
    }
  }
}