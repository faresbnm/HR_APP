import 'package:flutter/material.dart';
import '../../../core/api_client.dart';
import '../../../models/offre.dart';
import '../../common/widgets/offer_card.dart';
import 'candidate_favorites_screen.dart';
import 'candidate_alerts_screen.dart';

class CandidateOffersScreen extends StatefulWidget {
  const CandidateOffersScreen({super.key});

  @override
  State<CandidateOffersScreen> createState() => _CandidateOffersScreenState();
}

class _CandidateOffersScreenState extends State<CandidateOffersScreen> {
  final TextEditingController _search = TextEditingController();

  // Quick chips (comme l’image)
  int _chipIndex = 0; // 0 tout, 1 CDI, 2 Télétravail, 3 Marketing

  // Advanced filters
  String? _lieu;
  ModeTravail? _mode;
  TypeContrat? _contrat;
  String? _categorie;
  int? _minSalaireK;

  // Sort
  OfferSort _sort = OfferSort.recent;

  static const _bg = Color(0xFF0B141B);
  static const _muted = Color(0xFF7D8A97);
  static const _accent = Color(0xFF1FB6FF);

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<Offre> _computeOffers() {
    // Apply quick chips first
    ModeTravail? chipMode = _mode;
    TypeContrat? chipContrat = _contrat;
    String? chipCategorie = _categorie;

    if (_chipIndex == 0) {
      // Tout: rien
    } else if (_chipIndex == 1) {
      chipContrat = TypeContrat.CDI;
    } else if (_chipIndex == 2) {
      chipMode = ModeTravail.REMOTE;
    } else if (_chipIndex == 3) {
      chipCategorie = 'Marketing';
    }

    return ApiClient.searchPublishedOffers(
      query: _search.text,
      lieu: _lieu,
      modeTravail: chipMode,
      typeContrat: chipContrat,
      categorie: chipCategorie,
      minSalaireK: _minSalaireK,
      sort: _sort,
    );
  }

  @override
  Widget build(BuildContext context) {
    final offers = _computeOffers();

    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(child: _header(context)),
            SliverToBoxAdapter(child: _searchBar()),
            SliverToBoxAdapter(child: _chipsRow()),
            SliverToBoxAdapter(child: _metaRow(context, offers.length)),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, i) {
                    final o = offers[i];
                    final fav = ApiClient.isFavorite(o.id);

                    return OfferCard(
                      offer: o,
                      isFavorite: fav,
                      onToggleFavorite: () {
                        setState(() => ApiClient.toggleFavorite(o.id));
                      },
                      onTap: () {
                        Navigator.of(context).pushNamed(
                          '/offer-detail',
                          arguments: o,
                        );
                      },
                    );
                  },
                  childCount: offers.length,
                ),
              ),
            ),

            if (offers.isEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 24, 16, 24),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white10,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: const Text(
                      'Aucune offre publiée ne correspond à votre recherche / filtres.',
                      style: TextStyle(color: Colors.white70),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _header(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Offres d'emploi",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Trouvez votre opportunité',
                  style: TextStyle(color: _muted, fontSize: 13),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          _roundIconButton(
            icon: Icons.notifications_none,
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const CandidateAlertsScreen()),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _searchBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
      child: Container(
        height: 48,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: Colors.white10,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            const Icon(Icons.search, color: Colors.white54, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                controller: _search,
                onChanged: (_) => setState(() {}),
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  border: InputBorder.none,
                  hintText: 'Poste, entreprise, mots-clés...',
                  hintStyle: TextStyle(color: Colors.white38, fontSize: 13),
                ),
              ),
            ),
            const SizedBox(width: 8),
            InkWell(
              onTap: _openFilters,
              borderRadius: BorderRadius.circular(14),
              child: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: _accent,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(Icons.tune, color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _chipsRow() {
    final labels = ['Tout', 'CDI', 'Télétravail', 'Marketing'];

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: List.generate(labels.length, (i) {
            final selected = _chipIndex == i;
            return Padding(
              padding: const EdgeInsets.only(right: 10),
              child: InkWell(
                onTap: () => setState(() => _chipIndex = i),
                borderRadius: BorderRadius.circular(999),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: selected ? _accent : Colors.white10,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    labels[i],
                    style: TextStyle(
                      color: selected ? Colors.white : Colors.white70,
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }

  Widget _metaRow(BuildContext context, int count) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 4),
      child: Row(
        children: [
          Text(
            '$count offres',
            style: const TextStyle(color: Colors.white60, fontSize: 12.5),
          ),
          const Spacer(),
          TextButton(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const CandidateFavoritesScreen()),
              );
            },
            child: const Text(
              'Favoris',
              style: TextStyle(color: Colors.white70, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  Widget _roundIconButton({required IconData icon, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: Colors.white10,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: Colors.white12),
        ),
        child: Icon(icon, color: Colors.white70),
      ),
    );
  }

  void _openFilters() {
    String localLieu = _lieu ?? '';
    ModeTravail? localMode = _mode;
    TypeContrat? localContrat = _contrat;
    String? localCategorie = _categorie;
    int? localMinSalaire = _minSalaireK;
    OfferSort localSort = _sort;

    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF0F1B24),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      isScrollControlled: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModal) {
            return Padding(
              padding: EdgeInsets.fromLTRB(16, 14, 16, MediaQuery.of(ctx).viewInsets.bottom + 16),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Filtres avancés',
                      style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 12),

                    _label('Tri'),
                    _dropdown<OfferSort>(
                      value: localSort,
                      items: const {
                        OfferSort.recent: 'Plus récentes',
                        OfferSort.salaryDesc: 'Salaire décroissant',
                        OfferSort.salaryAsc: 'Salaire croissant',
                        OfferSort.titleAZ: 'Titre A-Z',
                      },
                      onChanged: (v) => setModal(() => localSort = v ?? OfferSort.recent),
                    ),

                    const SizedBox(height: 10),

                    _label('Lieu'),
                    _input(
                      initialValue: localLieu,
                      hint: 'Ex: Alger, Oran, Remote...',
                      onChanged: (v) => setModal(() => localLieu = v),
                    ),

                    const SizedBox(height: 10),

                    _label('Mode de travail'),
                    _dropdown<ModeTravail?>(
                      value: localMode,
                      items: const {
                        null: 'Tous',
                        ModeTravail.REMOTE: 'Remote',
                        ModeTravail.HYBRIDE: 'Hybride',
                        ModeTravail.PRESENTIEL: 'Présentiel',
                      },
                      onChanged: (v) => setModal(() => localMode = v),
                    ),

                    const SizedBox(height: 10),

                    _label('Contrat'),
                    _dropdown<TypeContrat?>(
                      value: localContrat,
                      items: const {
                        null: 'Tous',
                        TypeContrat.CDI: 'CDI',
                        TypeContrat.CDD: 'CDD',
                        TypeContrat.STAGE: 'Stage',
                        TypeContrat.FREELANCE: 'Freelance',
                      },
                      onChanged: (v) => setModal(() => localContrat = v),
                    ),

                    const SizedBox(height: 10),

                    _label('Catégorie'),
                    _dropdown<String?>(
                      value: localCategorie,
                      items: const {
                        null: 'Toutes',
                        'Tech': 'Tech',
                        'Design': 'Design',
                        'Marketing': 'Marketing',
                      },
                      onChanged: (v) => setModal(() => localCategorie = v),
                    ),

                    const SizedBox(height: 10),

                    _label('Salaire minimum (k€)'),
                    _dropdown<int?>(
                      value: localMinSalaire,
                      items: const {
                        null: 'Peu importe',
                        30: '30k€',
                        40: '40k€',
                        50: '50k€',
                        60: '60k€',
                        70: '70k€',
                      },
                      onChanged: (v) => setModal(() => localMinSalaire = v),
                    ),

                    const SizedBox(height: 16),

                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () {
                              setModal(() {
                                localLieu = '';
                                localMode = null;
                                localContrat = null;
                                localCategorie = null;
                                localMinSalaire = null;
                                localSort = OfferSort.recent;
                              });
                            },
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.white70,
                              side: const BorderSide(color: Colors.white24),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                              minimumSize: const Size.fromHeight(48),
                            ),
                            child: const Text('Réinitialiser'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () {
                              setState(() {
                                _lieu = localLieu.trim().isEmpty ? null : localLieu.trim();
                                _mode = localMode;
                                _contrat = localContrat;
                                _categorie = localCategorie;
                                _minSalaireK = localMinSalaire;
                                _sort = localSort;
                              });
                              Navigator.pop(ctx);
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _accent,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                              minimumSize: const Size.fromHeight(48),
                            ),
                            child: const Text('Appliquer'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _label(String t) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(t, style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.w700)),
      );

  Widget _input({
    required String initialValue,
    required String hint,
    required ValueChanged<String> onChanged,
  }) {
    final controller = TextEditingController(text: initialValue);
    return Container(
      decoration: BoxDecoration(
        color: Colors.white10,
        borderRadius: BorderRadius.circular(14),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(
          border: InputBorder.none,
          hintText: hint,
          hintStyle: const TextStyle(color: Colors.white38, fontSize: 13),
        ),
      ),
    );
  }

  Widget _dropdown<T>({
    required T value,
    required Map<T, String> items,
    required ValueChanged<T?> onChanged,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white10,
        borderRadius: BorderRadius.circular(14),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: DropdownButton<T>(
        value: value,
        isExpanded: true,
        dropdownColor: const Color(0xFF0F1B24),
        iconEnabledColor: Colors.white70,
        underline: const SizedBox.shrink(),
        items: items.entries
            .map((e) => DropdownMenuItem<T>(
                  value: e.key,
                  child: Text(e.value, style: const TextStyle(color: Colors.white)),
                ))
            .toList(),
        onChanged: onChanged,
      ),
    );
  }
}
