import 'package:flutter/material.dart';

import '../../../core/candidatures_api.dart';
import '../../../core/documents_api.dart';
import '../../../core/file_actions.dart';
import '../../../core/auth_storage.dart';
import '../../../models/offre.dart';
import '../../../models/utilisateur.dart';
import '../../common/widgets/apply_cv_section.dart';
import '../../common/widgets/offer_logo.dart';

class OfferApplyScreen extends StatefulWidget {
  final Offre offer;

  const OfferApplyScreen({
    super.key,
    required this.offer,
  });

  @override
  State<OfferApplyScreen> createState() => _OfferApplyScreenState();
}

class _OfferApplyScreenState extends State<OfferApplyScreen> {
  static const _bg = Color(0xFF0B141B);
  static const _card = Color(0xFF101F2A);
  static const _muted = Color(0xFF7D8A97);
  static const _accent = Color(0xFF1FB6FF);

  bool _loadingInit = true;
  String? _initError;

  bool _alreadyApplied = false;

  // docs profil
  List<ProfileDocument> _profileDocs = const [];
  bool _useProfileDoc = true;
  ProfileDocument? _selectedProfileDoc;

  // upload
  ProfileDocument? _pickedUpload;
  bool _saveUploadedToProfile = false;

  bool _consent = false;
  bool _submitting = false;

  final _motivationCtrl = TextEditingController();

  ProfileDocument? get _chosenCv => _useProfileDoc ? _selectedProfileDoc : _pickedUpload;

  @override
  void initState() {
    super.initState();
    _init();
  }

  @override
  void dispose() {
    _motivationCtrl.dispose();
    super.dispose();
  }

  Future<void> _init() async {
    setState(() {
      _loadingInit = true;
      _initError = null;
    });

    try {
      // 1) déjà postulé ?
      final applied = await CandidaturesApi.instance.hasApplied(widget.offer.id);

      // 2) documents profil (cv/document, pas de différence)
      final docs = await DocumentsApi.instance.list();
      final selected = docs.isNotEmpty ? docs.first : null;

      // met à jour cache user pour l’affichage profil
      final u = AuthStorage.currentUser;
      if (u != null) {
        await AuthStorage.updateUser(u.copyWith(documents: docs));
      }

      if (!mounted) return;
      setState(() {
        _alreadyApplied = applied;

        _profileDocs = docs;
        _selectedProfileDoc = selected;
        _useProfileDoc = docs.isNotEmpty; // si aucun doc => upload obligatoire

        _loadingInit = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _initError = e.toString();
        _loadingInit = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final offer = widget.offer;

    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 18),
          onPressed: () => Navigator.maybePop(context),
        ),
        title: const Text("Postuler à l'offre"),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
        children: [
          _offerHeaderCard(offer),
          const SizedBox(height: 14),

          if (_loadingInit) ...[
            const Center(child: Padding(padding: EdgeInsets.only(top: 30), child: CircularProgressIndicator())),
          ] else if (_initError != null) ...[
            _infoCard(_initError!),
          ] else if (_alreadyApplied) ...[
            _infoCard("Vous avez déjà postulé à cette offre."),
          ] else ...[
            _sectionTitle('CURRICULUM VITAE'),
            const SizedBox(height: 10),

            ApplyCvSection(
              profileDocs: _profileDocs,
              selectedProfileDoc: _selectedProfileDoc,
              useProfileDoc: _useProfileDoc,
              pickedUpload: _pickedUpload,
              onSelectProfile: _profileDocs.isEmpty
                  ? null
                  : () => setState(() {
                        _useProfileDoc = true;
                      }),
              onSelectUpload: () => setState(() => _useProfileDoc = false),
              onChangeProfileDoc: (doc) => setState(() => _selectedProfileDoc = doc),
              onPickUpload: _pickCv,
              onOpenProfile: (_selectedProfileDoc == null) ? null : () => _openDoc(_selectedProfileDoc!),
              onOpenPicked: (_pickedUpload == null) ? null : () => FileActions.open(_pickedUpload!),
            ),

            if (!_useProfileDoc && _pickedUpload != null) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: _card,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: Colors.white12),
                ),
                child: CheckboxListTile(
                  value: _saveUploadedToProfile,
                  onChanged: _submitting ? null : (v) => setState(() => _saveUploadedToProfile = v ?? false),
                  dense: true,
                  controlAffinity: ListTileControlAffinity.leading,
                  title: const Text(
                    "Enregistrer ce CV dans mon profil",
                    style: TextStyle(
                      color: Colors.white70,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                  activeColor: _accent,
                  checkboxShape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                ),
              ),
            ],

            const SizedBox(height: 14),

            _sectionTitle('MESSAGE DE MOTIVATION (optionnel)'),
            const SizedBox(height: 10),
            _motivationCard(),

            const SizedBox(height: 14),

            _consentCard(),

            const SizedBox(height: 14),

            _submitButton(),
          ],
        ],
      ),
    );
  }

  Widget _offerHeaderCard(Offre offer) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white12),
      ),
      child: Row(
        children: [
          OfferLogo(offer: offer, size: 46, radius: 14),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  offer.titre,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${offer.entreprise} • ${offer.lieu}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white60,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _motivationCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white12),
      ),
      child: TextField(
        controller: _motivationCtrl,
        maxLines: 4,
        style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(
          hintText: "Parlez-nous de vos expériences et de votre motivation…",
          hintStyle: const TextStyle(
            color: Colors.white38,
            fontWeight: FontWeight.w700,
          ),
          filled: true,
          fillColor: Colors.white10,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Colors.white12),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: _accent),
          ),
        ),
      ),
    );
  }

  Widget _consentCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white12),
      ),
      child: CheckboxListTile(
        value: _consent,
        onChanged: _submitting ? null : (v) => setState(() => _consent = v ?? false),
        dense: true,
        controlAffinity: ListTileControlAffinity.leading,
        title: const Text(
          "J'accepte que mes données personnelles soient traitées dans le cadre du processus de recrutement.",
          style: TextStyle(
            color: Colors.white70,
            fontWeight: FontWeight.w700,
            fontSize: 12,
          ),
        ),
        activeColor: _accent,
        checkboxShape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
      ),
    );
  }

  Widget _submitButton() {
    final canSubmit = !_submitting && _consent && _chosenCv != null;

    return ElevatedButton(
      onPressed: canSubmit ? _submit : null,
      style: ElevatedButton.styleFrom(
        backgroundColor: _accent,
        foregroundColor: Colors.white,
        disabledBackgroundColor: Colors.white12,
        minimumSize: const Size.fromHeight(48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      child: _submitting
          ? const SizedBox(
              height: 18,
              width: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: const [
                Text('ENVOYER MA CANDIDATURE', style: TextStyle(fontWeight: FontWeight.w900)),
                SizedBox(width: 10),
                Icon(Icons.arrow_forward, size: 18),
              ],
            ),
    );
  }

  Widget _infoCard(String text) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white12),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: _muted,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _sectionTitle(String text) {
    return Text(
      text,
      style: const TextStyle(
        color: Colors.white,
        fontWeight: FontWeight.w900,
        fontSize: 13.5,
      ),
    );
  }

  Future<void> _pickCv() async {
    final doc = await FileActions.pickDocument();
    if (!mounted || doc == null) return;

    setState(() {
      _pickedUpload = doc;
      _useProfileDoc = false;
    });
  }

  Future<void> _openDoc(ProfileDocument d) async {
    if (d.bytes.isNotEmpty) {
      await FileActions.open(d);
      return;
    }
    try {
      final bytes = await DocumentsApi.instance.downloadBytes(d.id);
      await FileActions.open(d.copyWith(bytes: bytes));
    } catch (_) {}
  }

  Future<void> _submit() async {
    if (_alreadyApplied) return;

    final cv = _chosenCv;
    if (cv == null) return;

    setState(() => _submitting = true);

    try {
      final usingProfile = _useProfileDoc;

      await CandidaturesApi.instance.apply(
        offerId: widget.offer.id,
        motivationMessage: _motivationCtrl.text,
        cvDocumentId: usingProfile ? cv.id : null,
        cvBytes: usingProfile ? null : cv.bytes,
        cvFilename: usingProfile ? null : cv.name,
        saveToProfile: usingProfile ? false : _saveUploadedToProfile,
        quickApply: true,
      );

      if (!mounted) return;
      setState(() {
        _submitting = false;
        _alreadyApplied = true;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Candidature envoyée.')),
      );

      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }
  }
}