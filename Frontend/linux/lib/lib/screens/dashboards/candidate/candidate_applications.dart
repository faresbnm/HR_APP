import 'package:flutter/material.dart';
import '../../../core/api_client.dart';
import '../../../models/candidature.dart';
import '../../../models/offre.dart';
import 'candidate_application_detail_screen.dart';
import '../../common/widgets/application_card.dart';

class CandidateApplications extends StatefulWidget {
  const CandidateApplications({super.key});

  @override
  State<CandidateApplications> createState() => _CandidateApplicationsState();
}

class _CandidateApplicationsState extends State<CandidateApplications> {
  static const _bg = Color(0xFF0B141B);
  static const _accent = Color(0xFF1FB6FF);
  static const _muted = Color(0xFF7D8A97);

  @override
  Widget build(BuildContext context) {
    final inProgress = ApiClient.getMyApplicationsInProgress();
    final finished = ApiClient.getMyApplicationsFinished();
    final favs = ApiClient.getMyFavoriteApplications();

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: _bg,
        appBar: AppBar(
          backgroundColor: _bg,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new, size: 18),
            onPressed: () => Navigator.maybePop(context),
          ),
          title: const Text('Suivi des Candidatures'),
          bottom: const TabBar(
            indicatorColor: _accent,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white54,
            labelStyle: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5),
            tabs: [
              Tab(text: 'En cours'),
              Tab(text: 'Terminées'),
              Tab(text: 'Favoris'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _list(inProgress, emptyText: 'Aucune candidature en cours.'),
            _list(finished, emptyText: 'Aucune candidature terminée.'),
            _list(favs, emptyText: 'Aucun favori.'),
          ],
        ),
      ),
    );
  }

  Widget _list(List<Candidature> apps, {required String emptyText}) {
    if (apps.isEmpty) {
      return Center(
        child: Text(emptyText, style: const TextStyle(color: _muted)),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
      itemCount: apps.length,
      itemBuilder: (context, i) {
        final app = apps[i];
        final Offre? offer = ApiClient.getOfferById(app.offreId);
        final isFav = ApiClient.isApplicationFavorite(app.id);

        return ApplicationCard(
          app: app,
          offer: offer,
          isFavorite: isFav,
          onOpenDetails: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => CandidateApplicationDetailScreen(app: app),
              ),
            );
          },
          onToggleFavorite: () {
            setState(() => ApiClient.toggleApplicationFavorite(app.id));
          },
          onDelete: () {
            setState(() => ApiClient.deleteMyApplication(app.id));
          },
          onFeedback: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => CandidateApplicationDetailScreen(app: app),
              ),
            );
          },
        );
      },
    );
  }
}
