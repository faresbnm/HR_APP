import 'package:dio/dio.dart';

import '../models/entretien.dart';
import 'http_client.dart';

class InterviewsApiException implements Exception {
  final String message;
  InterviewsApiException(this.message);
  @override
  String toString() => message;
}

class InterviewsApi {
  InterviewsApi._();
  static final InterviewsApi instance = InterviewsApi._();

  Dio get _dio => HttpClient.instance.dio;

  String _err(dynamic data) {
    if (data is Map) {
      if (data['detail'] != null) return data['detail'].toString();
      final first = data.entries.isNotEmpty ? data.entries.first.value : null;
      if (first is List && first.isNotEmpty) return first.first.toString();
    }
    return 'Erreur entretien.';
  }

  Future<List<Entretien>> listAll({String? candidatureId}) async {
    try {
      final res = await _dio.get(
        '/api/interviews/',
        queryParameters: {
          if (candidatureId != null && candidatureId.trim().isNotEmpty)
            'candidatureId': candidatureId.trim(),
        },
      );
      final data = res.data;
      if (data is List) {
        return data
            .map((e) => Entretien.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }
      return const [];
    } on DioException catch (e) {
      throw InterviewsApiException(_err(e.response?.data));
    }
  }

  Future<List<Entretien>> listMine() => listAll();

  Future<Entretien?> getById(String id) async {
    try {
      final res = await _dio.get('/api/interviews/$id/');
      return Entretien.fromJson(Map<String, dynamic>.from(res.data));
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) return null;
      throw InterviewsApiException(_err(e.response?.data));
    }
  }

  Future<Entretien> create({
    required String candidatureId,
    required EntretienMode mode,
    required List<String> interviewerIds,
    required String messageInvitation,
    DateTime? debut,
    DateTime? fin,
    EntretienStatut statut = EntretienStatut.A_PLANIFIER,
    List<EntretienCreneau> creneauxProposes = const [],
  }) async {
    try {
      final now = DateTime.now();
      final start =
          debut ??
          DateTime(
            now.year,
            now.month,
            now.day,
            9,
            0,
          ).add(const Duration(days: 7));
      final end = fin ?? start.add(const Duration(hours: 1));

      final res = await _dio.post(
        '/api/interviews/',
        data: {
          'candidatureId': candidatureId,
          'debut': start.toIso8601String(),
          'fin': end.toIso8601String(),
          'mode': mode.toString().split('.').last,
          'lienOuLieu': '',
          'statut': statut.toString().split('.').last,
          'interviewerIds': interviewerIds,
          'messageInvitation': messageInvitation.trim(),
          'creneauxProposes': creneauxProposes.map((c) => c.toJson()).toList(),
        },
      );
      return Entretien.fromJson(Map<String, dynamic>.from(res.data));
    } on DioException catch (e) {
      throw InterviewsApiException(_err(e.response?.data));
    }
  }

  Future<Entretien?> patch(
    String interviewId,
    Map<String, dynamic> payload,
  ) async {
    try {
      final res = await _dio.patch(
        '/api/interviews/$interviewId/',
        data: payload,
      );
      final data = Map<String, dynamic>.from(res.data as Map);
      if (data['id'] == null) {
        return getById(interviewId);
      }
      return Entretien.fromJson(data);
    } on DioException catch (e) {
      throw InterviewsApiException(_err(e.response?.data));
    }
  }

  Future<void> delete(String interviewId) async {
    try {
      await _dio.delete('/api/interviews/$interviewId/');
    } on DioException catch (e) {
      throw InterviewsApiException(_err(e.response?.data));
    }
  }
}
