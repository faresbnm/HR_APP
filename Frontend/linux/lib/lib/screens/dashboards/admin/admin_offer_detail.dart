import 'package:flutter/material.dart';

import '../../../core/api_client.dart';
import '../../../core/auth_storage.dart';
import '../../../models/offre.dart';
import '../../../models/utilisateur.dart';
import 'admin_offers.dart';

class AdminOfferDetailScreen extends StatefulWidget {
  final Offre offer;
  const AdminOfferDetailScreen({super.key, required this.offer});

  @override
  State<AdminOfferDetailScreen> createState() => _AdminOfferDetailScreenState();
}

class _AdminOfferDetailScreenState extends State<AdminOfferDetailScreen> {
  static const _bg = Color(0xFF0B141B);
  static const _card = Color(0xFF101F2A);
  static const _muted = Color(0xFF7D8A97);
  static const _accent = Color(0xFF1FB6FF);

  late Offre _offer;

  bool get _allowed {
    final r = AuthStorage.currentUser?.role;
    return r == UserRole.ADMIN || r == UserRole.MANAGER;
  }

  @override
  void initState() {
    super.initState();
    _offer = widget.offer;
  }

  String _enumLabel(Object e) => e.toString().split('.').last.replaceAll('_', ' ');

  void _refreshFromStore() {
    final o = ApiClient.getOfferById(_offer.id);
    if (o != null) setState(() => _offer = o);
  }

  @override
  Widget build(BuildContext context) {
    if (!_allowed) {
      return const Scaffold(body: Center(child: Text('Accès refusé')));
    }

    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        title: const Text('Détails offre (Admin)'),
        actions: [
          IconButton(
            tooltip: 'Modifier',
            onPressed: () async {
              final updated = await Navigator.of(context).push<bool>(
                MaterialPageRoute(builder: (_) => OfferFormScreen(offer: _offer)),
              );
              if (updated == true) {
                _refreshFromStore();
                if (mounted) Navigator.pop(context, true);
              }
            },
            icon: const Icon(Icons.edit),
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert),
            onSelected: (v) async {
              if (v == 'publish') ApiClient.setOfferStatus(_offer.id, OffreStatut.PUBLIEE);
              if (v == 'draft') ApiClient.setOfferStatus(_offer.id, OffreStatut.BROUILLON);
              if (v == 'archive') ApiClient.setOfferStatus(_offer.id, OffreStatut.ARCHIVEE);

              if (v == 'delete') {
                final ok = await _confirmDelete(context, _offer.titre);
                if (!ok) return;
                ApiClient.deleteOffer(_offer.id);
                if (mounted) Navigator.pop(context, true);
                return;
              }

              _refreshFromStore();
              if (mounted) Navigator.pop(context, true);
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'publish', child: Text('Publier')),
              PopupMenuItem(value: 'draft', child: Text('Mettre en brouillon')),
              PopupMenuItem(value: 'archive', child: Text('Archiver')),
              PopupMenuDivider(),
              PopupMenuItem(value: 'delete', child: Text('Supprimer')),
            ],
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
        children: [
          _box(
            title: 'Public (candidat)',
            children: [
              _row('Titre', _offer.titre),
              _row('Entreprise', _offer.entreprise),
              _row('Lieu', _offer.lieu),
              _row('Mode', _enumLabel(_offer.modeTravail)),
              _row('Contrat', _enumLabel(_offer.typeContrat)),
              _row('Temps', _enumLabel(_offer.tempsTravail)),
              _row('Catégorie', _offer.categorie),
              _row('Salaire', '${_offer.salaireMinK}k€ - ${_offer.salaireMaxK}k€'),
              _row('Statut', _enumLabel(_offer.statut)),
              _row('Compétences', _offer.competences.isEmpty ? '-' : _offer.competences.join(', ')),
              const SizedBox(height: 10),
              const Text('Description', style: TextStyle(color: Colors.white70, fontWeight: FontWeight.w900)),
              const SizedBox(height: 6),
              Text(_offer.description, style: const TextStyle(color: Colors.white70)),
            ],
          ),
          const SizedBox(height: 14),
          _box(
            title: 'Interne (admin/manager)',
            children: [
              _row('Département', (_offer.department ?? '').isEmpty ? '-' : _offer.department!),
              _row('Recruteur', (_offer.recruiter ?? '').isEmpty ? '-' : _offer.recruiter!),
              _row('Interviewers', _offer.interviewers.isEmpty ? '-' : _offer.interviewers.join(', ')),
              _row('Taille société', (_offer.companySize ?? '').isEmpty ? '-' : _offer.companySize!),
              _row('Nombre de postes', _offer.openings == null ? '-' : '${_offer.openings}'),
              _row('Notes internes', (_offer.internalNotes ?? '').isEmpty ? '-' : _offer.internalNotes!),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white10,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white12),
            ),
            child: const Text(
              "Ici tu peux afficher tout pour l’admin/manager. Plus tard tu remplaceras department/recruiter/interviewers par des IDs venant du backend.",
              style: TextStyle(color: _muted, fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(height: 18),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: _accent,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            onPressed: () async {
              final updated = await Navigator.of(context).push<bool>(
                MaterialPageRoute(builder: (_) => OfferFormScreen(offer: _offer)),
              );
              if (updated == true) {
                _refreshFromStore();
                if (mounted) Navigator.pop(context, true);
              }
            },
            child: const Text('Modifier cette offre', style: TextStyle(fontWeight: FontWeight.w900)),
          ),
        ],
      ),
    );
  }

  Widget _box({required String title, required List<Widget> children}) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900)),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 140,
            child: Text(label, style: const TextStyle(color: _muted, fontWeight: FontWeight.w800)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(value, style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
  }

  static Future<bool> _confirmDelete(BuildContext context, String title) async {
    final res = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Supprimer ?'),
        content: Text('Supprimer l’offre “$title” ?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Annuler')),
          ElevatedButton(onPressed: () => Navigator.pop(context, true), child: const Text('Supprimer')),
        ],
      ),
    );
    return res == true;
  }
}
