import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../../core/auth_storage.dart';
import '../../core/candidatures_api.dart';
import '../../models/offre.dart';
import '../../models/utilisateur.dart';
import '../dashboards/candidate/offer_apply_screen.dart';
import 'widgets/offer_logo.dart';

class OfferDetailScreen extends StatefulWidget {
  const OfferDetailScreen({super.key});

  @override
  State<OfferDetailScreen> createState() => _OfferDetailScreenState();
}

class _OfferDetailScreenState extends State<OfferDetailScreen> {
  Offre? _offer;
  bool _isFavorite = false;
  bool _hasApplied = false;
  bool _changed = false;

  static const _bg = Color(0xFF0B141B);
  static const _card = Color(0xFF101F2A);
  static const _muted = Color(0xFF7D8A97);
  static const _accent = Color(0xFF1FB6FF);
  static const _salary = Color(0xFF4ADE80);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is Offre) {
      _offer = args;
      _isFavorite = ApiClient.isFavorite(args.id);
      // HasApplied doit venir du backend
      _hasApplied = false;
      _checkHasApplied(args.id);
    }
  }

  Future<void> _checkHasApplied(String offerId) async {
    try {
      final applied = await CandidaturesApi.instance.hasApplied(offerId);
      if (!mounted) return;
      setState(() => _hasApplied = applied);
    } catch (_) {
      // silencieux: ne bloque pas l'UI
    }
  }

  bool get _isCandidate => AuthStorage.currentUser?.role == UserRole.CANDIDAT;

  String _enumLabel(Object e) => e.toString().split('.').last.replaceAll('_', ' ');

  @override
  Widget build(BuildContext context) {
    final offer = _offer;

    if (offer == null) {
      return const Scaffold(
        backgroundColor: _bg,
        body: Center(
          child: Text(
            "Aucune offre fournie à l'écran détail.",
            style: TextStyle(color: Colors.white70),
          ),
        ),
      );
    }

    return WillPopScope(
      onWillPop: () async {
        Navigator.pop(context, _changed);
        return false;
      },
      child: Scaffold(
        backgroundColor: _bg,
        appBar: AppBar(
          backgroundColor: _bg,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new, size: 18),
            onPressed: () => Navigator.pop(context, _changed),
          ),
          title: Text(offer.titre),
          actions: [
            IconButton(
              onPressed: () {
                ApiClient.toggleFavorite(offer.id);
                setState(() => _isFavorite = ApiClient.isFavorite(offer.id));
              },
              icon: Icon(_isFavorite ? Icons.bookmark : Icons.bookmark_border),
            ),
          ],
        ),
        body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: _card,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  OfferLogo(offer: offer, size: 46, radius: 14),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          offer.titre,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${offer.entreprise} • ${offer.lieu}',
                          style: const TextStyle(color: _muted, fontSize: 13),
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _pill(_enumLabel(offer.typeContrat)),
                            _pill(_enumLabel(offer.tempsTravail)),
                            _pill(_enumLabel(offer.modeTravail)),
                            _pill(offer.categorie),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          '${offer.salaireMinK}k€ - ${offer.salaireMaxK}k€ / an',
                          style: const TextStyle(
                            color: _salary,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            _sectionTitle('Description'),
            const SizedBox(height: 6),
            _sectionBody(offer.description),

            const SizedBox(height: 16),

            _sectionTitle('Compétences'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: offer.competences.map((c) => _pill(c)).toList(),
            ),

            const SizedBox(height: 28),

            if (_isCandidate)
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _hasApplied
                      ? null
                      : () async {
                          final applied = await Navigator.of(context).push<bool>(
                            MaterialPageRoute(
                              builder: (_) => OfferApplyScreen(offer: offer),
                            ),
                          );

                          if (applied == true) {
                            setState(() {
                              _hasApplied = true;
                              _changed = true;
                            });
                          } else {
                            _checkHasApplied(offer.id);
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _accent,
                    disabledBackgroundColor: Colors.white12,
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(52),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: Text(_hasApplied ? 'Déjà postulé' : 'Postuler'),
                ),
              ),
          ],
        ),
        ),
      ),
    );
  }

  Widget _sectionTitle(String text) {
    return Text(
      text,
      style: const TextStyle(
        color: Colors.white,
        fontSize: 16,
        fontWeight: FontWeight.w700,
      ),
    );
  }

  Widget _sectionBody(String text) {
    return Text(
      text,
      style: const TextStyle(
        color: Color(0xFFB9C2CC),
        height: 1.35,
      ),
    );
  }

  Widget _pill(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white10,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Color(0xFFB9C2CC),
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
