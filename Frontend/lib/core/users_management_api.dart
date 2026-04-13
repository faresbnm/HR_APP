import 'http_client.dart';
import '../models/utilisateur.dart';
import '../models/department.dart';


class UsersManagementApi {

    static Future<List<Department>> fetchDepartments() async {
    final res = await HttpClient.instance.dio.get('/api/departments/');
    final data = res.data;
    final list = (data is Map && data['results'] is List) ? data['results'] as List : data as List;
    return list.map((e) => Department.fromJson(e as Map<String, dynamic>)).toList();
    }

  static Future<List<Utilisateur>> adminFetchUsers() async {
    final res = await HttpClient.instance.dio.get('/users/');
    final data = res.data;

    // DRF peut renvoyer List ou {results:[...]}
    final list = (data is Map && data['results'] is List) ? data['results'] as List : data as List;

    return list.map((e) => Utilisateur.fromJson(e)).toList();
  }

  static Future<Utilisateur> adminCreateUser(Map<String, dynamic> payload) async {
    final res = await HttpClient.instance.dio.post('/register/', data: payload);
    final id = res.data['user']['id'] as String;
    final userRes = await HttpClient.instance.dio.get('/users/$id/');
    return Utilisateur.fromJson(userRes.data);
  }

  static Future<Utilisateur> adminUpdateUser(String id, Map<String, dynamic> payload) async {
    final res = await HttpClient.instance.dio.patch('/users/$id/', data: payload);
    return Utilisateur.fromJson(res.data);
  }

  static Future<void> adminDeleteUserApi(String id) async {
    await HttpClient.instance.dio.delete('/users/$id/');
  }
}
