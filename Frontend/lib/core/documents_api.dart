import 'dart:typed_data';
import 'package:dio/dio.dart';

import '../models/utilisateur.dart';
import 'http_client.dart';

class DocumentsApiException implements Exception {
  final String message;
  DocumentsApiException(this.message);
}

class DocumentsApi {
  DocumentsApi._();
  static final instance = DocumentsApi._();

  Dio get _dio => HttpClient.instance.dio;

  String _err(dynamic data) {
    if (data is Map) {
      if (data['detail'] != null) return data['detail'].toString();
      if (data['message'] != null) return data['message'].toString();
      // erreurs DRF field-based
      final first = data.entries.isNotEmpty ? data.entries.first.value : null;
      if (first is List && first.isNotEmpty) return first.first.toString();
    }
    return "Erreur API documents.";
  }

  Future<List<ProfileDocument>> list({
    String? ownerId,
    String? kind,
    String? demandeId,
  }) async {
    try {
      final res = await _dio.get(
        '/documents/',
        queryParameters: {
          if (ownerId != null) 'owner': ownerId,
          if (kind != null) 'kind': kind,
          if (demandeId != null) 'demandeId': demandeId,
        },
      );

      final data = res.data;
      if (data is List) {
        return data
            .map((e) => ProfileDocument.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }
      return const [];
    } on DioException catch (e) {
      throw DocumentsApiException(_err(e.response?.data));
    }
  }

  Future<ProfileDocument> upload({
    required Uint8List bytes,
    required String filename,
    required String
    kind, // 'cv' | 'document' | 'payslip' | 'shared_document' | 'demande_attachment'
    String? demandeId,
    String? ownerId,
  }) async {
    try {
      final form = FormData.fromMap({
        'kind': kind,
        if (demandeId != null && demandeId.trim().isNotEmpty)
          'demandeId': demandeId.trim(),
        if (ownerId != null && ownerId.trim().isNotEmpty)
          'ownerId': ownerId.trim(),
        'file': MultipartFile.fromBytes(bytes, filename: filename),
      });

      final res = await _dio.post(
        '/documents/',
        data: form,
        options: Options(contentType: 'multipart/form-data'),
      );

      return ProfileDocument.fromJson(Map<String, dynamic>.from(res.data));
    } on DioException catch (e) {
      throw DocumentsApiException(_err(e.response?.data));
    }
  }

  Future<void> delete(String docId) async {
    try {
      await _dio.delete('/documents/$docId/');
    } on DioException catch (e) {
      throw DocumentsApiException(_err(e.response?.data));
    }
  }

  Future<Uint8List> downloadBytes(String docId) async {
    try {
      final res = await _dio.get(
        '/documents/$docId/download/',
        options: Options(responseType: ResponseType.bytes),
      );
      return Uint8List.fromList(res.data as List<int>);
    } on DioException catch (e) {
      throw DocumentsApiException(_err(e.response?.data));
    }
  }
}
