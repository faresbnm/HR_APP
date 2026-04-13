import 'package:flutter/material.dart';

import '../../../core/api_client.dart';
import '../../../models/entretien.dart';
import 'admin_interview_booking_screen.dart';
import 'admin_interview_logistics_screen.dart';

class AdminInterviewManageScreen extends StatefulWidget {
  final String interviewId;

  const AdminInterviewManageScreen({super.key, required this.interviewId});

  @override
  State<AdminInterviewManageScreen> createState() => _AdminInterviewManageScreenState();
}

class _AdminInterviewManageScreenState extends State<AdminInterviewManageScreen> {
  static const _bg = Color(0xFF0B141B);
  static const _card = Color(0xFF0E1B24);

  final _motifCtrl = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _motifCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final api = ApiClient.instance;

    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        title: const Text('Gestion Entretien', style: TextStyle(fontWeight: FontWeight.w900)),
        actions: [
          IconButton(
            tooltip: 'Logistique',
            onPressed: _saving
                ? null
                : () async {
                    final changed = await Navigator.push<bool>(
                      context,
                      MaterialPageRoute(
                        builder: (_) => AdminInterviewLogisticsScreen(interviewId: widget.interviewId),
                      ),
                    );
                    if (changed == true && mounted) setState(() {});
                  },
            icon: const Icon(Icons.build_circle_outlined),
          ),
        ],
      ),
      body: FutureBuilder<Entretien?>(
        future: api.getInterviewById(widget.interviewId),
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return Padding(
              padding: const EdgeInsets.all(16),
              child: Text('Erreur: ${snap.error}', style: const TextStyle(color: Colors.white)),
            );
          }

          final e = snap.data;
          if (e == null) {
            return const Center(child: Text('Entretien introuvable', style: TextStyle(color: Colors.white)));
          }

          return ListView(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 18),
            children: [
              _headerCard(e),
              const SizedBox(height: 12),

              SizedBox(
                width: double.infinity,
                height: 48,
                child: FilledButton.icon(
                  onPressed: _saving
                      ? null
                      : () async {
                          final changed = await Navigator.push<bool>(
                            context,
                            MaterialPageRoute(
                              builder: (_) => AdminInterviewBookingScreen(
                                interviewId: e.id,
                                isReschedule: true, // <-- important
                              ),
                            ),
                          );
                          if (changed == true && mounted) Navigator.pop(context, true);
                        },
                  icon: const Icon(Icons.update),
                  label: const Text('Replanifier l’entretien', style: TextStyle(fontWeight: FontWeight.w900)),
                ),
              ),

              const SizedBox(height: 10),

              SizedBox(
                width: double.infinity,
                height: 48,
                child: OutlinedButton.icon(
                  onPressed: _saving ? null : () => _scrollToCancel(context),
                  icon: const Icon(Icons.close, color: Colors.redAccent),
                  label: const Text('Annuler l’entretien', style: TextStyle(fontWeight: FontWeight.w900)),
                ),
              ),

              const SizedBox(height: 14),
              const Text('Motif de l’annulation', style: TextStyle(color: Colors.white70, fontWeight: FontWeight.w900)),
              const SizedBox(height: 8),

              Container(
                decoration: BoxDecoration(
                  color: _card,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: Colors.white12),
                ),
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    TextField(
                      controller: _motifCtrl,
                      enabled: !_saving,
                      minLines: 4,
                      maxLines: 6,
                      decoration: InputDecoration(
                        hintText: 'Ex: Le candidat ne correspond plus aux besoins...',
                        hintStyle: const TextStyle(color: Colors.white54, fontWeight: FontWeight.w700),
                        filled: true,
                        fillColor: Colors.white10,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(color: Colors.white12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: FilledButton(
                        onPressed: _saving
                            ? null
                            : () async {
                                final motif = _motifCtrl.text.trim();
                                if (motif.isEmpty) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(content: Text('Motif obligatoire.')),
                                  );
                                  return;
                                }
                                setState(() => _saving = true);
                                try {
                                  await api.cancel(e.id, motif: motif);
                                  if (!mounted) return;
                                  Navigator.pop(context, true);
                                } finally {
                                  if (mounted) setState(() => _saving = false);
                                }
                              },
                        child: const Text('Confirmer l’annulation', style: TextStyle(fontWeight: FontWeight.w900)),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  void _scrollToCancel(BuildContext context) {
    FocusScope.of(context).requestFocus(FocusNode());
  }

  Widget _headerCard(Entretien e) {
    final mode = e.mode.toString().split('.').last;
    final st = e.statut.toString().split('.').last;

    return Container(
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white12),
      ),
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          const CircleAvatar(radius: 20, backgroundColor: Colors.white12, child: Icon(Icons.person)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Entretien', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900)),
                const SizedBox(height: 4),
                Text(
                  'Statut: $st • Mode: $mode',
                  style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                Text(
                  '${e.debut}  →  ${e.fin}',
                  style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
          const Icon(Icons.event, color: Colors.white70),
        ],
      ),
    );
  }
}
