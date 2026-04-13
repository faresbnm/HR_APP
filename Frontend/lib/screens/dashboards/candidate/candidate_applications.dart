import 'package:flutter/material.dart';

import '../../../core/api_client.dart'; // favoris local
import '../../../core/candidatures_api.dart';
import '../../../models/candidature.dart';
import '../../common/widgets/application_card.dart';
import 'candidate_application_detail_screen.dart';

class CandidateApplications extends StatefulWidget {
  const CandidateApplications({super.key});

  @override
  State<CandidateApplications> createState() => CandidateApplicationsState();
}

class CandidateApplicationsState extends State<CandidateApplications> {
  static const _bg = Color(0xFF0B141B);
  static const _accent = Color(0xFF1FB6FF);
  static const _muted = Color(0xFF7D8A97);

  late Future<List<Candidature>> _future;

  @override
  void initState() {
    super.initState();
    _future = CandidaturesApi.instance.listMine();
  }

  void _reload() {
    setState(() {
      _future = CandidaturesApi.instance.listMine();
    });
  }

  // Appelé depuis CandidateShell quand l'onglet devient actif
  void reload() => _reload();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Candidature>>(
      future: _future,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Scaffold(
            backgroundColor: _bg,
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (snap.hasError) {
          return Scaffold(
            backgroundColor: _bg,
            body: Center(
              child: Text(snap.error.toString(), style: const TextStyle(color: _muted)),
            ),
          );
        }

        final all = snap.data ?? const <Candidature>[];
        final inProgress = all.where((c) => !c.isFinal).toList()
          ..sort((a, b) => b.appliedAt.compareTo(a.appliedAt));
        final finished = all.where((c) => c.isFinal).toList()
          ..sort((a, b) => b.appliedAt.compareTo(a.appliedAt));
        final favs = all.where((c) => ApiClient.isApplicationFavorite(c.id)).toList()
          ..sort((a, b) => b.appliedAt.compareTo(a.appliedAt));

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
              actions: [
                IconButton(
                  onPressed: _reload,
                  icon: const Icon(Icons.refresh),
                ),
              ],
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
      },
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
        final isFav = ApiClient.isApplicationFavorite(app.id);

        return ApplicationCard(
          app: app,
          offer: app.offer,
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
          onDelete: () async {
            try {
              await CandidaturesApi.instance.delete(app.id);
              _reload();
            } catch (e) {
              if (!mounted) return;
              ScaffoldMessenger.of(this.context)
                  .showSnackBar(SnackBar(content: Text(e.toString())));
            }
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
