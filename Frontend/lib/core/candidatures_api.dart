import 'dart:typed_data';
import 'package:dio/dio.dart';

import '../models/candidature.dart';
import 'http_client.dart';

class CandidaturesApiException implements Exception {
  final String message;
  CandidaturesApiException(this.message);
  @override
  String toString() => message;
}

class CandidaturesApi {
  CandidaturesApi._();
  static final CandidaturesApi instance = CandidaturesApi._();

  Dio get _dio => HttpClient.instance.dio;

  String _err(dynamic data) {
    if (data is Map) {
      if (data['detail'] != null) return data['detail'].toString();
      final first = data.entries.isNotEmpty ? data.entries.first.value : null;
      if (first is List && first.isNotEmpty) return first.first.toString();
    }
    return 'Erreur candidature.';
  }

  /// Liste role-aware.
  /// - candidate -> uniquement ses candidatures (backend filtre)
  /// - manager -> candidatures des offres de son département
  /// - admin -> toutes les candidatures
  Future<List<Candidature>> listAll({String? offerId}) async {
    try {
      final res = await _dio.get(
        '/api/candidatures/',
        queryParameters: {
          if (offerId != null && offerId.trim().isNotEmpty) 'offer': offerId.trim(),
        },
      );
      final data = res.data;
      if (data is List) {
        return data.map((e) => Candidature.fromJson(Map<String, dynamic>.from(e))).toList();
      }
      return const [];
    } on DioException catch (e) {
      throw CandidaturesApiException(_err(e.response?.data));
    }
  }

  /// Alias (compat ancien code)
  Future<List<Candidature>> listMine({String? offerId}) => listAll(offerId: offerId);

  Future<Candidature> getById(String id) async {
    try {
      final res = await _dio.get('/api/candidatures/$id/');
      return Candidature.fromJson(Map<String, dynamic>.from(res.data));
    } on DioException catch (e) {
      throw CandidaturesApiException(_err(e.response?.data));
    }
  }

  Future<Candidature> patchStatus(String id, CandidatureStatut statut) async {
    try {
      final res = await _dio.patch(
        '/api/candidatures/$id/',
        data: {
          'statut': statut.toString().split('.').last,
        },
      );
      return Candidature.fromJson(Map<String, dynamic>.from(res.data));
    } on DioException catch (e) {
      throw CandidaturesApiException(_err(e.response?.data));
    }
  }

  // Compat avec l'UI (AdminUpdateStatusSheet)
  Future<Candidature> updateStatus({
    required String candidatureId,
    required CandidatureStatut statut,
  }) async {
    return patchStatus(candidatureId, statut);
  }

  Future<Uint8List> downloadCvBytes(String candidatureId) async {
    try {
      final res = await _dio.get(
        '/api/candidatures/$candidatureId/cv/',
        options: Options(responseType: ResponseType.bytes),
      );
      return Uint8List.fromList(res.data as List<int>);
    } on DioException catch (e) {
      throw CandidaturesApiException(_err(e.response?.data));
    }
  }

  Future<bool> hasApplied(String offerId) async {
    final list = await listMine(offerId: offerId);
    return list.isNotEmpty;
  }

  Future<Candidature> apply({
    required String offerId,
    String? motivationMessage,
    String? cvDocumentId,
    Uint8List? cvBytes,
    String? cvFilename,
    bool saveToProfile = false,
    bool quickApply = true,
  }) async {
    try {
      final form = FormData();

      form.fields.add(MapEntry('offerId', offerId));
      form.fields.add(MapEntry('motivationMessage', (motivationMessage ?? '').trim()));
      form.fields.add(MapEntry('quickApply', quickApply ? 'true' : 'false'));
      form.fields.add(MapEntry('saveToProfile', saveToProfile ? 'true' : 'false'));

      if (cvDocumentId != null && cvDocumentId.trim().isNotEmpty) {
        form.fields.add(MapEntry('cvDocumentId', cvDocumentId.trim()));
      }

      if (cvBytes != null && cvFilename != null && cvFilename.trim().isNotEmpty) {
        form.files.add(
          MapEntry(
            'cvFile',
            MultipartFile.fromBytes(cvBytes, filename: cvFilename),
          ),
        );
      }

      final res = await _dio.post(
        '/api/candidatures/',
        data: form,
        options: Options(contentType: 'multipart/form-data'),
      );

      return Candidature.fromJson(Map<String, dynamic>.from(res.data));
    } on DioException catch (e) {
      throw CandidaturesApiException(_err(e.response?.data));
    }
  }

  Future<void> delete(String id) async {
    try {
      await _dio.delete('/api/candidatures/$id/');
    } on DioException catch (e) {
      throw CandidaturesApiException(_err(e.response?.data));
    }
  }
}
