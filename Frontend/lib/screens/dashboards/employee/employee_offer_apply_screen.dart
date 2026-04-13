import 'package:flutter/material.dart';
import '../../../models/offre.dart';
import '../candidate/offer_apply_screen.dart';

class EmployeeOfferApplyScreen extends StatelessWidget {
  final Offre offer;
  const EmployeeOfferApplyScreen({super.key, required this.offer});

  @override
  Widget build(BuildContext context) => OfferApplyScreen(offer: offer);
}
