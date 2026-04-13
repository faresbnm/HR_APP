import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../../core/auth_storage.dart';
import '../../models/offre.dart';
import '../../models/utilisateur.dart';
import 'widgets/offer_card.dart';

class OfferListScreen extends StatefulWidget {
  final bool showCreateButton;
  const OfferListScreen({super.key, this.showCreateButton = false});

  @override
  State<OfferListScreen> createState() => _OfferListScreenState();
}

class _OfferListScreenState extends State<OfferListScreen> {
  late List<Offre> _offers;

  bool get _isAdminView {
    final r = AuthStorage.currentUser?.role;
    return r == UserRole.ADMIN || r == UserRole.MANAGER;
  }

  @override
  void initState() {
    super.initState();
    _offers = ApiClient.getOffers();
  }

  void _reload() => setState(() => _offers = ApiClient.getOffers());

  void _showCreateDialog() {
    final titleController = TextEditingController();
    final descController = TextEditingController();
    final locationController = TextEditingController();

    // internes
    final deptCtrl = TextEditingController();
    final recruiterCtrl = TextEditingController();
    final interviewersCtrl = TextEditingController(); // séparés par virgule
    final companySizeCtrl = TextEditingController();
    final openingsCtrl = TextEditingController();
    final notesCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Créer une offre'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: titleController, decoration: const InputDecoration(labelText: 'Titre')),
              TextField(controller: descController, decoration: const InputDecoration(labelText: 'Description')),
              TextField(controller: locationController, decoration: const InputDecoration(labelText: 'Lieu')),

              const SizedBox(height: 14),
              const Align(alignment: Alignment.centerLeft, child: Text('Champs internes (admin/manager)')),
              TextField(controller: deptCtrl, decoration: const InputDecoration(labelText: 'Department')),
              TextField(controller: recruiterCtrl, decoration: const InputDecoration(labelText: 'Recruteur')),
              TextField(controller: interviewersCtrl, decoration: const InputDecoration(labelText: 'Interviewers (a,b,c)')),
              TextField(controller: companySizeCtrl, decoration: const InputDecoration(labelText: 'Taille société (ex: 50-200)')),
              TextField(controller: openingsCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Nombre de postes')),
              TextField(controller: notesCtrl, decoration: const InputDecoration(labelText: 'Notes internes')),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annuler')),
          ElevatedButton(
            onPressed: () {
              final inter = interviewersCtrl.text
                  .split(',')
                  .map((e) => e.trim())
                  .where((e) => e.isNotEmpty)
                  .toList();

              final openings = int.tryParse(openingsCtrl.text.trim());

              final newOffer = Offre(
                id: 'o${DateTime.now().millisecondsSinceEpoch}',
                titre: titleController.text.trim(),
                description: descController.text.trim(),
                lieu: locationController.text.trim(),
                modeTravail: ModeTravail.HYBRIDE,
                competences: const ['Mock'],
                statut: OffreStatut.BROUILLON, // important: admin/manager publie après
                department: deptCtrl.text.trim().isEmpty ? null : deptCtrl.text.trim(),
                recruiter: recruiterCtrl.text.trim().isEmpty ? null : recruiterCtrl.text.trim(),
                interviewers: inter,
                companySize: companySizeCtrl.text.trim().isEmpty ? null : companySizeCtrl.text.trim(),
                openings: openings,
                internalNotes: notesCtrl.text.trim().isEmpty ? null : notesCtrl.text.trim(),
              );

              ApiClient.addOffer(newOffer);
              _reload();
              Navigator.pop(context);
            },
            child: const Text('Créer'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final canCreate = widget.showCreateButton && _isAdminView;

    return Scaffold(
      appBar: AppBar(
        title: Text(_isAdminView ? 'Offres (Admin/Manager)' : 'Offres d\'emploi'),
        actions: [
          if (canCreate) IconButton(onPressed: _showCreateDialog, icon: const Icon(Icons.add)),
        ],
      ),
      body: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
        itemCount: _offers.length,
        itemBuilder: (context, index) {
          final offer = _offers[index];

          return OfferCard(
            offer: offer,
            isFavorite: ApiClient.isFavorite(offer.id),
            onToggleFavorite: () {
              setState(() => ApiClient.toggleFavorite(offer.id));
            },
            isAdminView: _isAdminView,
            onTap: () {
              // Si tu as une route /offer-detail, tu peux la garder
              Navigator.pushNamed(context, '/offer-detail', arguments: offer);
            },
          );
        },
      ),
    );
  }
}
