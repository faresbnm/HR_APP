import 'dart:typed_data';
import 'package:flutter/material.dart';

class ProfileAvatarRing extends StatelessWidget {
  final Uint8List? avatarBytes;
  final String initials;
  final int percent; // 0..100
  final double size;

  const ProfileAvatarRing({
    super.key,
    required this.avatarBytes,
    required this.initials,
    required this.percent,
    this.size = 92,
  });

  static const _accent = Color(0xFF1FB6FF);

  @override
  Widget build(BuildContext context) {
    final value = (percent.clamp(0, 100)) / 100.0;

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox(
            width: size,
            height: size,
            child: CircularProgressIndicator(
              value: value,
              strokeWidth: 6,
              backgroundColor: Colors.white10,
              valueColor: const AlwaysStoppedAnimation<Color>(_accent),
            ),
          ),
          CircleAvatar(
            radius: (size / 2) - 8,
            backgroundColor: Colors.white12,
            backgroundImage: (avatarBytes != null && avatarBytes!.isNotEmpty)
                ? MemoryImage(avatarBytes!)
                : null,
            child: (avatarBytes == null || avatarBytes!.isEmpty)
                ? Text(
                    initials,
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
                  )
                : null,
          ),
          Positioned(
            bottom: 2,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: _accent,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                '$percent%',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 11),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
