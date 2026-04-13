import 'package:flutter/material.dart';
import '../../../core/api_client.dart';
import '../../common/offer_detail_screen.dart';
import '../../common/widgets/offer_card.dart';

class CandidateFavoritesScreen extends StatefulWidget {
  const CandidateFavoritesScreen({super.key});

  @override
  State<CandidateFavoritesScreen> createState() => _CandidateFavoritesScreenState();
}

class _CandidateFavoritesScreenState extends State<CandidateFavoritesScreen> {
  static const _bg = Color(0xFF0B141B);

  @override
  Widget build(BuildContext context) {
    final favs = ApiClient.getMyFavoriteOffers();

    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        elevation: 0,
        title: const Text('Favoris'),
      ),
      body: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        itemCount: favs.length,
        itemBuilder: (context, i) {
          final o = favs[i];
          final isFav = ApiClient.isFavorite(o.id);

          return OfferCard(
            offer: o,
            isFavorite: isFav,
            onToggleFavorite: () => setState(() => ApiClient.toggleFavorite(o.id)),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const OfferDetailScreen(),
                  settings: RouteSettings(arguments: o),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
