import 'package:flutter/material.dart';

import '../../../core/api_client.dart';
import '../../../core/auth_storage.dart';
import '../../../models/offre.dart';
import '../../../models/utilisateur.dart';

class ManagerOffersScreen extends StatefulWidget {
  const ManagerOffersScreen({super.key});

  @override
  State<ManagerOffersScreen> createState() => _ManagerOffersScreenState();
}

class _ManagerOffersScreenState extends State<ManagerOffersScreen> {
  late List<Offre> _offers;

  @override
  void initState() {
    super.initState();
    _offers = ApiClient.getOffers();
  }

  void _reload() => setState(() => _offers = ApiClient.getOffers());

  bool get _allowed {
    final r = AuthStorage.currentUser?.role;
    return r == UserRole.MANAGER || r == UserRole.ADMIN;
  }

  @override
  Widget build(BuildContext context) {
    if (!_allowed) {
      return const Scaffold(
        body: Center(child: Text('Accès refusé')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Manager • Offres'),
      ),
      body: ListView.builder(
        itemCount: _offers.length,
        itemBuilder: (context, i) {
          final o = _offers[i];

          return ListTile(
            title: Text(o.titre),
            subtitle: Text(
              'Dept: ${o.department ?? '-'} • Postes: ${o.openings ?? '-'}',
            ),
            trailing: PopupMenuButton<String>(
              onSelected: (v) {
                // Manager: autoriser Publish/Draft (si tu veux limiter, enlève)
                if (v == 'publish') ApiClient.setOfferStatus(o.id, OffreStatut.PUBLIEE);
                if (v == 'draft') ApiClient.setOfferStatus(o.id, OffreStatut.BROUILLON);
                _reload();
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'publish', child: Text('Publier')),
                PopupMenuItem(value: 'draft', child: Text('Mettre en brouillon')),
              ],
            ),
            onTap: () => Navigator.pushNamed(context, '/offer-detail', arguments: o),
          );
        },
      ),
    );
  }
}
