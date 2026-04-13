import 'package:flutter/material.dart';

enum NotificationCategory {
  approvals,
  updates,
  info,
  offers,
}

class AppNotification {
  final String id;
  final String title;
  final String body;
  final DateTime createdAt;
  final NotificationCategory category;
  final bool isRead;

  const AppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.createdAt,
    required this.category,
    this.isRead = false,
  });

  AppNotification copyWith({
    String? id,
    String? title,
    String? body,
    DateTime? createdAt,
    NotificationCategory? category,
    bool? isRead,
  }) {
    return AppNotification(
      id: id ?? this.id,
      title: title ?? this.title,
      body: body ?? this.body,
      createdAt: createdAt ?? this.createdAt,
      category: category ?? this.category,
      isRead: isRead ?? this.isRead,
    );
  }

  static IconData iconFor(NotificationCategory c) {
    switch (c) {
      case NotificationCategory.approvals:
        return Icons.check_circle_outline;
      case NotificationCategory.updates:
        return Icons.refresh;
      case NotificationCategory.info:
        return Icons.info_outline;
      case NotificationCategory.offers:
        return Icons.campaign_outlined;
    }
  }
}
