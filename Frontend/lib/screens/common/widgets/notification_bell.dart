import 'package:flutter/material.dart';

import '../../../core/notifications_store.dart';

class NotificationBell extends StatefulWidget {
  final VoidCallback onPressed;
  final IconData icon;
  final Color? iconColor;
  final double? iconSize;

  /// Affiche un simple point rouge si > 0.
  final bool showDotOnly;

  const NotificationBell({
    super.key,
    required this.onPressed,
    this.icon = Icons.notifications_none,
    this.iconColor,
    this.iconSize,
    this.showDotOnly = true,
  });

  @override
  State<NotificationBell> createState() => _NotificationBellState();
}

class _NotificationBellState extends State<NotificationBell> {
  final _store = NotificationsStore.instance;

  @override
  void initState() {
    super.initState();
    // Démarre le store + polling (si auth)
    _store.init();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _store,
      builder: (context, _) {
        final count = _store.unreadBadgeCount();
        final show = count > 0;

        return IconButton(
          tooltip: 'Notifications',
          onPressed: widget.onPressed,
          icon: Stack(
            clipBehavior: Clip.none,
            children: [
              Icon(widget.icon, color: widget.iconColor, size: widget.iconSize),
              if (show)
                Positioned(
                  right: -1,
                  top: -1,
                  child: _dot(),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _dot() {
    return Container(
      width: 10,
      height: 10,
      decoration: BoxDecoration(
        color: Colors.redAccent,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.black54, width: 1.2),
      ),
    );
  }
}
