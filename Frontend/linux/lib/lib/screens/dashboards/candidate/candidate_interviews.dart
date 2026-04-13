import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/api_client.dart';
import '../../../models/entretien.dart';
import '../../common/widgets/mini_month_calendar.dart';
import '../../common/widgets/interview_card.dart';

enum _Scope { upcoming, past }

class CandidateInterviews extends StatefulWidget {
  const CandidateInterviews({super.key});

  @override
  State<CandidateInterviews> createState() => _CandidateInterviewsState();
}

class _CandidateInterviewsState extends State<CandidateInterviews> {
  static const _bg = Color(0xFF0B141B);
  static const _accent = Color(0xFF1FB6FF);
  static const _muted = Color(0xFF7D8A97);

  DateTime _focusedMonth = DateTime(DateTime.now().year, DateTime.now().month, 1);
  DateTime _selectedDate = DateTime.now();

  _Scope _scope = _Scope.upcoming;

  bool _onlyVisio = false;
  bool _onlyPresentiel = false;

  @override
  Widget build(BuildContext context) {
    final all = ApiClient.getMyInterviews()
        .where((e) => e.statut != EntretienStatut.ANNULE)
        .toList();

    final filtered = _applyFilters(all);

    final grouped = _groupByDay(filtered);

    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 18),
          onPressed: () => Navigator.maybePop(context),
        ),
        title: const Text('Entretiens'),
        actions: [
          IconButton(
            onPressed: () => _openMenu(context),
            icon: const Icon(Icons.more_horiz, color: Colors.white70),
          ),
        ],
      ),
      body: Column(
        children: [
          MiniMonthCalendar(
            focusedMonth: _focusedMonth,
            selectedDate: _selectedDate,
            onMonthChanged: (m) => setState(() => _focusedMonth = m),
            onDateSelected: (d) => setState(() => _selectedDate = d),
          ),

          const SizedBox(height: 10),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: _filtersRow(),
          ),

          const SizedBox(height: 10),

          Expanded(
            child: grouped.isEmpty
                ? const Center(
                    child: Text('Aucun entretien pour ce filtre.', style: TextStyle(color: _muted)),
                  )
                : ListView(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 18),
                    children: _buildSections(grouped),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _filtersRow() {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        _chipChoice(
          label: 'À venir',
          selected: _scope == _Scope.upcoming,
          onTap: () => setState(() => _scope = _Scope.upcoming),
        ),
        _chipChoice(
          label: 'Passés',
          selected: _scope == _Scope.past,
          onTap: () => setState(() => _scope = _Scope.past),
        ),
        _chipFilter(
          label: 'Visio',
          selected: _onlyVisio,
          onTap: () => setState(() {
            _onlyVisio = !_onlyVisio;
            if (_onlyVisio) _onlyPresentiel = false;
          }),
        ),
        _chipFilter(
          label: 'Présentiel',
          selected: _onlyPresentiel,
          onTap: () => setState(() {
            _onlyPresentiel = !_onlyPresentiel;
            if (_onlyPresentiel) _onlyVisio = false;
          }),
        ),
      ],
    );
  }

  Widget _chipChoice({required String label, required bool selected, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: selected ? _accent : Colors.white10,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: Colors.white12),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : Colors.white70,
            fontWeight: FontWeight.w900,
            fontSize: 12,
          ),
        ),
      ),
    );
  }

  Widget _chipFilter({required String label, required bool selected, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: selected ? Colors.white12 : Colors.white10,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: selected ? _accent : Colors.white12),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(selected ? Icons.check : Icons.tune, size: 16, color: selected ? _accent : Colors.white70),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: Colors.white70,
                fontWeight: FontWeight.w900,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Entretien> _applyFilters(List<Entretien> all) {
    final now = DateTime.now();
    final startSelected = DateTime(_selectedDate.year, _selectedDate.month, _selectedDate.day);
    final endSelected = startSelected.add(const Duration(days: 1));

    Iterable<Entretien> items = all;

    // scope
    if (_scope == _Scope.upcoming) {
      items = items.where((e) => e.fin.isAfter(now) && e.statut == EntretienStatut.PLANIFIE);
      // à partir du jour sélectionné (comme "AUJOURD'HUI" dans ton screenshot)
      items = items.where((e) => e.debut.isAfter(startSelected) || _isSameDay(e.debut, startSelected));
    } else {
      items = items.where((e) => e.fin.isBefore(now) || e.statut == EntretienStatut.TERMINE);
      // jusqu’au jour sélectionné inclus
      items = items.where((e) => e.debut.isBefore(endSelected));
    }

    // mode filters
    if (_onlyVisio) {
      items = items.where((e) => e.mode == EntretienMode.VISIO);
    }
    if (_onlyPresentiel) {
      items = items.where((e) => e.mode == EntretienMode.PRESENTIEL);
    }

    final list = items.toList();
    list.sort((a, b) => a.debut.compareTo(b.debut));
    if (_scope == _Scope.past) {
      list.sort((a, b) => b.debut.compareTo(a.debut));
    }
    return list;
  }

  Map<DateTime, List<Entretien>> _groupByDay(List<Entretien> items) {
    final map = <DateTime, List<Entretien>>{};
    for (final e in items) {
      final k = DateTime(e.debut.year, e.debut.month, e.debut.day);
      map.putIfAbsent(k, () => []);
      map[k]!.add(e);
    }

    for (final entry in map.entries) {
      entry.value.sort((a, b) => a.debut.compareTo(b.debut));
    }
    return map;
  }

  List<Widget> _buildSections(Map<DateTime, List<Entretien>> grouped) {
    final keys = grouped.keys.toList()
      ..sort((a, b) => a.compareTo(b));
    if (_scope == _Scope.past) {
      keys.sort((a, b) => b.compareTo(a));
    }

    final widgets = <Widget>[];
    for (final day in keys) {
      widgets.add(_sectionHeader(day));
      widgets.add(const SizedBox(height: 10));

      for (final it in grouped[day]!) {
        final offer = ApiClient.getOfferByCandidatureId(it.candidatureId);
        final title = offer?.titre ?? 'Entretien';
        const subtitle = 'HR Team & Tech Lead';

        final primaryLabel = (it.mode == EntretienMode.VISIO && it.statut == EntretienStatut.PLANIFIE)
            ? 'Rejoindre'
            : 'Replanifier';

        widgets.add(
          InterviewCard(
            title: title,
            subtitle: subtitle,
            interview: it,
            primaryLabel: primaryLabel,
            onPrimary: () {
              if (primaryLabel == 'Rejoindre') {
                _joinInterview(it);
              } else {
                _rescheduleInterview(it);
              }
            },
            onMore: () => _openInterviewMenu(it),
          ),
        );
      }
      widgets.add(const SizedBox(height: 8));
    }
    return widgets;
  }

  Widget _sectionHeader(DateTime day) {
    final today = DateTime.now();
    final dToday = DateTime(today.year, today.month, today.day);
    final dTomorrow = dToday.add(const Duration(days: 1));

    String label;
    if (_isSameDay(day, dToday)) {
      label = "AUJOURD'HUI";
    } else if (_isSameDay(day, dTomorrow)) {
      label = 'DEMAIN';
    } else {
      label = _formatDayLabel(day);
    }

    return Text(
      label,
      style: const TextStyle(
        color: Colors.white70,
        fontWeight: FontWeight.w900,
        letterSpacing: 0.5,
        fontSize: 12,
      ),
    );
  }

  String _formatDayLabel(DateTime d) {
    const w = ['DIM.', 'LUN.', 'MAR.', 'MER.', 'JEU.', 'VEN.', 'SAM.'];
    const m = ['JAN.', 'FÉV.', 'MAR.', 'AVR.', 'MAI', 'JUIN', 'JUIL.', 'AOÛT', 'SEP.', 'OCT.', 'NOV.', 'DÉC.'];
    final wd = w[d.weekday % 7];
    final mm = m[d.month - 1];
    final dd = d.day.toString().padLeft(2, '0');
    return '$wd $dd $mm ${d.year}';
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  void _joinInterview(Entretien it) async {
    // Sans packages: on copie le lien/lieu et on affiche un message
    await Clipboard.setData(ClipboardData(text: it.lienOuLieu));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Lien copié dans le presse-papiers.')),
    );
  }

  Future<void> _rescheduleInterview(Entretien it) async {
    final newDate = await showDatePicker(
      context: context,
      initialDate: it.debut,
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (newDate == null) return;

    final start = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: it.debut.hour, minute: it.debut.minute),
    );
    if (start == null) return;

    final end = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: it.fin.hour, minute: it.fin.minute),
    );
    if (end == null) return;

    final newDebut = DateTime(newDate.year, newDate.month, newDate.day, start.hour, start.minute);
    final newFin = DateTime(newDate.year, newDate.month, newDate.day, end.hour, end.minute);

    setState(() {
      ApiClient.rescheduleInterview(it.id, newDebut, newFin);
    });

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Entretien replanifié (MOCK).')),
    );
  }

  void _openInterviewMenu(Entretien it) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF0F1B24),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  leading: const Icon(Icons.content_copy, color: Colors.white70),
                  title: const Text('Copier lien/lieu', style: TextStyle(color: Colors.white)),
                  onTap: () async {
                    Navigator.pop(ctx);
                    await Clipboard.setData(ClipboardData(text: it.lienOuLieu));
                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Copié.')),
                    );
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.edit_calendar, color: Colors.white70),
                  title: const Text('Replanifier', style: TextStyle(color: Colors.white)),
                  onTap: () {
                    Navigator.pop(ctx);
                    _rescheduleInterview(it);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.cancel_outlined, color: Colors.white70),
                  title: const Text('Annuler', style: TextStyle(color: Colors.white)),
                  onTap: () {
                    Navigator.pop(ctx);
                    setState(() => ApiClient.cancelInterview(it.id));
                  },
                ),
                const SizedBox(height: 4),
              ],
            ),
          ),
        );
      },
    );
  }

  void _openMenu(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF0F1B24),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: const [
                ListTile(
                  leading: Icon(Icons.info_outline, color: Colors.white70),
                  title: Text('Gestion des entretiens (MOCK)', style: TextStyle(color: Colors.white)),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
