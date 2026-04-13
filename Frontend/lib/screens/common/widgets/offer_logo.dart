import 'package:flutter/material.dart';
import '../../../models/offre.dart';

class OfferLogo extends StatelessWidget {
  final Offre offer;
  final double size;
  final double radius;

  const OfferLogo({
    super.key,
    required this.offer,
    this.size = 42,
    this.radius = 14,
  });

  IconData _iconForCategory(String c) {
    switch (c.trim().toLowerCase()) {
      case 'tech':
        return Icons.code_rounded;
      case 'design':
        return Icons.brush_rounded;
      case 'marketing':
        return Icons.campaign_rounded;
      default:
        return Icons.work_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final icon = _iconForCategory(offer.categorie);

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.white10,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: Colors.white12),
      ),
      alignment: Alignment.center,
      child: Icon(icon, color: Colors.white70, size: size * 0.55),
    );
  }
}
