import 'package:dio/dio.dart';

import '../models/app_notification.dart';
import 'http_client.dart';


class NotificationsApi {
  static Dio get _dio => HttpClient.instance.dio;

  static NotificationCategory _parseCategory(String? v) {
    switch ((v ?? '').toLowerCase()) {
      case 'approvals':
        return NotificationCategory.approvals;
      case 'updates':
        return NotificationCategory.updates;
      case 'offers':
        return NotificationCategory.offers;
      case 'info':
      default:
        return NotificationCategory.info;
    }
  }

  static AppNotification _fromJson(Map<String, dynamic> j) {
    return AppNotification(
      id: (j['id'] ?? '').toString(),
      title: (j['title'] ?? '').toString(),
      body: (j['body'] ?? '').toString(),
      createdAt: DateTime.parse(j['createdAt'] as String),
      category: _parseCategory(j['category']?.toString()),
      isRead: (j['isRead'] as bool?) ?? false,
    );
  }

  static Future<List<AppNotification>> list({bool unreadOnly = false}) async {
    final res = await _dio.get(
      '/api/notifications/',
      queryParameters: unreadOnly ? {'unread': '1'} : null,
    );

    final data = res.data;
    if (data is List) {
      return data
          .whereType<Map>()
          .map((m) => _fromJson(Map<String, dynamic>.from(m)))
          .toList();
    }
    return [];
  }

  static Future<int> unreadCount() async {
    final res = await _dio.get('/api/notifications/unread_count/');
    final c = res.data is Map ? (res.data['count'] as int?) : null;
    return c ?? 0;
  }

  static Future<void> markRead(String id, {bool isRead = true}) async {
    await _dio.patch('/api/notifications/$id/', data: {'isRead': isRead});
  }

  static Future<void> markAllRead() async {
    await _dio.post('/api/notifications/mark_all_read/');
  }
}
