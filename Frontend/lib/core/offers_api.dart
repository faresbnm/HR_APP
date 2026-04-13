import 'package:dio/dio.dart';
import '../models/offre.dart';
import 'http_client.dart';

class OffersApi {
  OffersApi._();
  static final OffersApi instance = OffersApi._();

  Dio get _dio => HttpClient.instance.dio;

  Future<List<Offre>> listOffers({
    String? q,
    String? lieu,
    ModeTravail? modeTravail,
    TypeContrat? typeContrat,
    int? minSalaireK,
    String sort = 'recent', // recent | salaryAsc | salaryDesc | titleAZ
  }) async {
    final res = await _dio.get(
      '/api/offers/',
      queryParameters: {
        if (q != null && q.trim().isNotEmpty) 'q': q.trim(),
        if (lieu != null && lieu.trim().isNotEmpty) 'lieu': lieu.trim(),
        if (modeTravail != null) 'modeTravail': modeTravail.toString().split('.').last,
        if (typeContrat != null) 'typeContrat': typeContrat.toString().split('.').last,
        if (minSalaireK != null) 'minSalaireK': minSalaireK,
        'sort': sort,
      },
    );

    final data = res.data;
    if (data is List) {
      return data.map((e) => Offre.fromJson(Map<String, dynamic>.from(e))).toList();
    }
    return <Offre>[];
  }

  Future<Offre> createOffer(Offre offer, {int? departmentId, String? recruiterId}) async {
    final payload = offer.toJson();
    if (departmentId != null) payload['departmentId'] = departmentId;
    if (recruiterId != null) payload['recruiterId'] = recruiterId;

    final res = await _dio.post('/api/offers/', data: payload);
    return Offre.fromJson(Map<String, dynamic>.from(res.data));
  }

  Future<Offre> updateOffer(Offre offer, {int? departmentId, String? recruiterId}) async {
    final payload = offer.toJson();
    if (departmentId != null) payload['departmentId'] = departmentId;
    if (recruiterId != null) payload['recruiterId'] = recruiterId;

    final res = await _dio.put('/api/offers/${offer.id}/', data: payload);
    return Offre.fromJson(Map<String, dynamic>.from(res.data));
  }

  Future<void> deleteOffer(String id) async {
    await _dio.delete('/api/offers/$id/');
  }

  Future<Offre> patchStatus(String id, OffreStatut statut) async {
    final res = await _dio.patch('/api/offers/$id/', data: {
      'statut': statut.toString().split('.').last,
    });
    return Offre.fromJson(Map<String, dynamic>.from(res.data));
  }
}