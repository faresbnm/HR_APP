import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../core/api_client.dart';
import '../../../models/entretien.dart';

class AdminInterviewBookingScreen extends StatefulWidget {
  final String interviewId;
  final bool isReschedule;

  const AdminInterviewBookingScreen({
    super.key,
    required this.interviewId,
    this.isReschedule = false,
  });

  @override
  State<AdminInterviewBookingScreen> createState() =>
      _AdminInterviewBookingScreenState();
}

class _AdminInterviewBookingScreenState
    extends State<AdminInterviewBookingScreen> {
  static const _bg = Color(0xFF0B141B);
  static const _card = Color(0xFF0E1B24);

  final List<EntretienCreneau> _slots = [];

  bool _initFromData = false;
  bool _saving = false;

  DateTime _monthCursor = DateTime(DateTime.now().year, DateTime.now().month);
  DateTime _selectedDate = DateTime(
    DateTime.now().year,
    DateTime.now().month,
    DateTime.now().day,
  );

  int _startHour = 9;
  int _startMinute = 0;
  int _endHour = 10;
  int _endMinute = 0;

  int? _selectedSlotIndex; // créneau final choisi
  List<Entretien> _knownInterviews = const [];
  late Future<Entretien?> _interviewFuture;

  @override
  void initState() {
    super.initState();
    _interviewFuture = ApiClient.instance.getInterviewById(widget.interviewId);
    _reloadKnownInterviews();
  }

  Future<void> _reloadKnownInterviews() async {
    try {
      final list = await ApiClient.instance.fetchAllInterviews();
      if (!mounted) return;
      setState(() => _knownInterviews = list);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final api = ApiClient.instance;

    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        title: Text(
          widget.isReschedule ? 'Replanification' : 'Planification',
          style: const TextStyle(fontWeight: FontWeight.w900),
        ),
      ),
      body: FutureBuilder<Entretien?>(
        future: _interviewFuture,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'Erreur: ${snap.error}',
                style: const TextStyle(color: Colors.white),
              ),
            );
          }

          final e = snap.data;
          if (e == null) {
            return const Center(
              child: Text(
                'Entretien introuvable',
                style: TextStyle(color: Colors.white),
              ),
            );
          }

          // ✅ canEdit: planification normale OU replanification sur un entretien planifié
          final canEdit =
              (e.statut == EntretienStatut.A_PLANIFIER) ||
              (widget.isReschedule && e.statut == EntretienStatut.PLANIFIE);

          // Init une seule fois
          if (!_initFromData) {
            _initFromData = true;

            _slots
              ..clear()
              ..addAll(e.creneauxProposes);

            // ✅ si replanification et aucun créneau proposé, on pré-remplit avec le créneau actuel
            if (widget.isReschedule && _slots.isEmpty) {
              _slots.add(EntretienCreneau(debut: e.debut, fin: e.fin));
            }

            if (_slots.isNotEmpty) {
              _selectedSlotIndex ??= 0;
              final d = _slots.first.debut;
              _selectedDate = DateTime(d.year, d.month, d.day);
              _monthCursor = DateTime(d.year, d.month);
              _startHour = d.hour;
              _startMinute = d.minute;

              final f = _slots.first.fin;
              _endHour = f.hour;
              _endMinute = f.minute;
            } else {
              // fallback
              final d = e.debut;
              _selectedDate = DateTime(d.year, d.month, d.day);
              _monthCursor = DateTime(d.year, d.month);
              _startHour = d.hour;
              _startMinute = d.minute;
              _endHour = e.fin.hour;
              _endMinute = e.fin.minute;
            }
          }

          return Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                  children: [
                    _topHeader(),
                    const SizedBox(height: 10),

                    _calendarCard(),
                    const SizedBox(height: 12),

                    _slotDetailsCard(canEdit: canEdit),
                    const SizedBox(height: 12),

                    _selectedSlotsHeader(),
                    const SizedBox(height: 8),

                    if (_slots.isEmpty)
                      const Padding(
                        padding: EdgeInsets.only(top: 10),
                        child: Text(
                          'Aucun créneau sélectionné.',
                          style: TextStyle(
                            color: Colors.white70,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),

                    ..._slots.asMap().entries.map((entry) {
                      final i = entry.key;
                      final s = entry.value;

                      final overlapSelected = _conflictWithinSelected(i);
                      final overlapExisting = _conflictWithExistingPlanned(
                        debut: s.debut,
                        fin: s.fin,
                        currentInterviewId: e.id,
                      );

                      final conflict = overlapSelected || overlapExisting;

                      String statusText;
                      if (overlapExisting) {
                        statusText = 'À risque conflit (planning)';
                      } else if (overlapSelected) {
                        statusText = 'Chevauchement (sélection)';
                      } else {
                        statusText = 'Libre';
                      }

                      return _slotRow(
                        index: i,
                        slot: s,
                        canEdit: canEdit,
                        selected: _selectedSlotIndex == i,
                        conflict: conflict,
                        statusText: statusText,
                        onSelect: (!canEdit || _saving)
                            ? null
                            : () => setState(() => _selectedSlotIndex = i),
                        onRemove: (!canEdit || _saving)
                            ? null
                            : () => setState(() {
                                final wasSelected = _selectedSlotIndex == i;
                                _slots.removeAt(i);

                                if (_slots.isEmpty) {
                                  _selectedSlotIndex = null;
                                } else if (wasSelected) {
                                  _selectedSlotIndex = 0;
                                } else if (_selectedSlotIndex != null &&
                                    _selectedSlotIndex! > i) {
                                  _selectedSlotIndex = _selectedSlotIndex! - 1;
                                }
                              }),
                      );
                    }),

                    const SizedBox(height: 10),
                  ],
                ),
              ),

              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                  child: SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: FilledButton(
                      onPressed: (!canEdit || _saving)
                          ? null
                          : () async {
                              if (!widget.isReschedule && _slots.isEmpty) {
                                _snack(context, 'Ajoute au moins un créneau.');
                                return;
                              }

                              EntretienCreneau chosen;
                              if (widget.isReschedule) {
                                final debut = DateTime(
                                  _selectedDate.year,
                                  _selectedDate.month,
                                  _selectedDate.day,
                                  _startHour,
                                  _startMinute,
                                );
                                final fin = DateTime(
                                  _selectedDate.year,
                                  _selectedDate.month,
                                  _selectedDate.day,
                                  _endHour,
                                  _endMinute,
                                );
                                if (!fin.isAfter(debut)) {
                                  _snack(
                                    context,
                                    'Créneau invalide (fin <= début).',
                                  );
                                  return;
                                }
                                chosen = EntretienCreneau(
                                  debut: debut,
                                  fin: fin,
                                );
                              } else {
                                final idx = _selectedSlotIndex ?? 0;
                                chosen = _slots[idx];
                              }

                              final conflict = _conflictWithExistingPlanned(
                                debut: chosen.debut,
                                fin: chosen.fin,
                                currentInterviewId: e.id,
                              );

                              if (conflict) {
                                final cont = await _confirmDialog(
                                  context,
                                  title: 'Conflit potentiel',
                                  message:
                                      'Le créneau choisi chevauche un autre entretien déjà planifié. Continuer quand même ?',
                                );
                                if (cont != true) return;
                              }

                              setState(() => _saving = true);
                              try {
                                await _reloadKnownInterviews();

                                if (widget.isReschedule) {
                                  // Replanification: on met directement a jour debut/fin.
                                  await api.reschedule(
                                    e.id,
                                    chosen.debut,
                                    chosen.fin,
                                  );
                                } else {
                                  // Planification initiale: on conserve les slots proposes.
                                  await api.proposeSlots(
                                    interviewId: e.id,
                                    slots: _slots,
                                  );
                                  await api.confirmSlot(
                                    interviewId: e.id,
                                    chosen: chosen,
                                  );
                                }

                                if (!mounted) return;
                                Navigator.of(context).pop(true);
                              } finally {
                                if (mounted) setState(() => _saving = false);
                              }
                            },
                      child: _saving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(
                              widget.isReschedule
                                  ? 'Confirmer la replanification  >'
                                  : 'Confirmer le planning  >',
                              style: const TextStyle(
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  // ---------------- UI ----------------

  Widget _topHeader() {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'DATE DE L\'ENTRETIEN',
                style: TextStyle(
                  color: Colors.white54,
                  fontWeight: FontWeight.w900,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                widget.isReschedule ? 'Replanification' : 'Planification',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 18,
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            color: Colors.white10,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: Colors.white12),
          ),
          child: Text(
            '${_slots.length} disponibilité${_slots.length > 1 ? 's' : ''}',
            style: const TextStyle(
              color: Colors.lightBlueAccent,
              fontWeight: FontWeight.w900,
              fontSize: 12,
            ),
          ),
        ),
      ],
    );
  }

  Widget _calendarCard() {
    return _cardBox(
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                onPressed: () => setState(
                  () => _monthCursor = DateTime(
                    _monthCursor.year,
                    _monthCursor.month - 1,
                  ),
                ),
                icon: const Icon(Icons.chevron_left, color: Colors.white70),
              ),
              Expanded(
                child: Center(
                  child: Text(
                    '${_monthNameFr(_monthCursor.month)} ${_monthCursor.year}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
              IconButton(
                onPressed: () => setState(
                  () => _monthCursor = DateTime(
                    _monthCursor.year,
                    _monthCursor.month + 1,
                  ),
                ),
                icon: const Icon(Icons.chevron_right, color: Colors.white70),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _calendarGrid(),
        ],
      ),
    );
  }

  Widget _calendarGrid() {
    const week = ['LUN', 'MAR', 'MER', 'JEU', 'VEN', 'SAM', 'DIM'];

    final first = DateTime(_monthCursor.year, _monthCursor.month, 1);
    final daysInMonth = DateTime(
      _monthCursor.year,
      _monthCursor.month + 1,
      0,
    ).day;
    final lead = first.weekday - 1;

    final cells = <Widget>[];

    for (final w in week) {
      cells.add(
        Center(
          child: Text(
            w,
            style: const TextStyle(
              color: Colors.white54,
              fontWeight: FontWeight.w900,
              fontSize: 11,
            ),
          ),
        ),
      );
    }

    for (int i = 0; i < lead; i++) {
      cells.add(const SizedBox.shrink());
    }

    for (int day = 1; day <= daysInMonth; day++) {
      final d = DateTime(_monthCursor.year, _monthCursor.month, day);
      final isSelected = _sameDay(d, _selectedDate);
      final isToday = _sameDay(d, DateTime.now());

      cells.add(
        GestureDetector(
          onTap: () => setState(() => _selectedDate = d),
          child: Container(
            margin: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: isSelected ? Colors.lightBlueAccent : Colors.transparent,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: isToday ? Colors.white24 : Colors.transparent,
              ),
            ),
            alignment: Alignment.center,
            height: 38,
            child: Text(
              '$day',
              style: TextStyle(
                color: isSelected ? Colors.black : Colors.white,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ),
      );
    }

    return GridView.count(
      crossAxisCount: 7,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      childAspectRatio: 1.15,
      children: cells,
    );
  }

  Widget _slotDetailsCard({required bool canEdit}) {
    return _cardBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'DÉTAILS DU CRÉNEAU',
            style: TextStyle(
              color: Colors.white54,
              fontWeight: FontWeight.w900,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _timeBox(
                  title: 'DÉBUT',
                  hour: _startHour,
                  minute: _startMinute,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _timeBox(
                  title: 'FIN',
                  hour: _endHour,
                  minute: _endMinute,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _TimeWheel(
                  enabled: canEdit && !_saving,
                  hour: _startHour,
                  minute: _startMinute,
                  onChanged: (h, m) => setState(() {
                    _startHour = h;
                    _startMinute = m;

                    final start = DateTime(
                      2000,
                      1,
                      1,
                      _startHour,
                      _startMinute,
                    );
                    final end = DateTime(2000, 1, 1, _endHour, _endMinute);
                    if (!end.isAfter(start)) {
                      final fixed = start.add(const Duration(hours: 1));
                      _endHour = fixed.hour;
                      _endMinute = fixed.minute;
                    }
                  }),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _TimeWheel(
                  enabled: canEdit && !_saving,
                  hour: _endHour,
                  minute: _endMinute,
                  onChanged: (h, m) => setState(() {
                    _endHour = h;
                    _endMinute = m;
                  }),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 44,
            child: OutlinedButton.icon(
              onPressed: (!canEdit || _saving) ? null : _addSlot,
              icon: const Icon(Icons.add_circle_outline),
              label: const Text(
                'Proposer un créneau',
                style: TextStyle(fontWeight: FontWeight.w900),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _selectedSlotsHeader() {
    return Row(
      children: [
        const Expanded(
          child: Text(
            'CRÉNEAUX SÉLECTIONNÉS',
            style: TextStyle(
              color: Colors.white54,
              fontWeight: FontWeight.w900,
              fontSize: 12,
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            color: Colors.white10,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: Colors.white12),
          ),
          child: Text(
            '${_slots.length} CRÉNEAU${_slots.length > 1 ? 'X' : ''}',
            style: const TextStyle(
              color: Colors.lightBlueAccent,
              fontWeight: FontWeight.w900,
              fontSize: 11,
            ),
          ),
        ),
      ],
    );
  }

  Widget _slotRow({
    required int index,
    required EntretienCreneau slot,
    required bool canEdit,
    required bool selected,
    required bool conflict,
    required String statusText,
    required VoidCallback? onSelect,
    required VoidCallback? onRemove,
  }) {
    final dayLabel = _dayLabelFr(slot.debut);
    final timeLabel =
        '${slot.debut.hour.toString().padLeft(2, '0')}:${slot.debut.minute.toString().padLeft(2, '0')} — '
        '${slot.fin.hour.toString().padLeft(2, '0')}:${slot.fin.minute.toString().padLeft(2, '0')}';

    final dotColor = conflict ? Colors.orangeAccent : Colors.lightGreenAccent;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: selected
              ? Colors.lightBlueAccent.withOpacity(0.6)
              : Colors.white12,
        ),
      ),
      child: Row(
        children: [
          InkWell(
            onTap: onSelect,
            borderRadius: BorderRadius.circular(999),
            child: Row(
              children: [
                Icon(
                  selected
                      ? Icons.radio_button_checked
                      : Icons.radio_button_off,
                  color: selected ? Colors.lightBlueAccent : Colors.white54,
                ),
                const SizedBox(width: 10),
              ],
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  dayLabel,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  timeLabel,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: dotColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      statusText,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontWeight: FontWeight.w900,
                        fontSize: 12,
                      ),
                    ),
                    if (selected) ...[
                      const SizedBox(width: 10),
                      const Text(
                        'Créneau final',
                        style: TextStyle(
                          color: Colors.lightBlueAccent,
                          fontWeight: FontWeight.w900,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onRemove,
            icon: const Icon(Icons.close, color: Colors.white70),
            tooltip: 'Supprimer',
          ),
        ],
      ),
    );
  }

  Widget _timeBox({
    required String title,
    required int hour,
    required int minute,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white10,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: Colors.white54,
              fontWeight: FontWeight.w900,
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
              fontSize: 22,
            ),
          ),
        ],
      ),
    );
  }

  Widget _cardBox({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white12),
      ),
      child: child,
    );
  }

  // ---------------- Logic ----------------

  void _addSlot() {
    final debut = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
      _startHour,
      _startMinute,
    );
    final fin = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
      _endHour,
      _endMinute,
    );

    if (!fin.isAfter(debut)) {
      _snack(context, 'Créneau invalide (fin <= début).');
      return;
    }

    setState(() {
      final added = EntretienCreneau(debut: debut, fin: fin);
      _slots.add(added);
      _slots.sort((a, b) => a.debut.compareTo(b.debut));
      final idx = _slots.indexWhere(
        (s) => s.debut == added.debut && s.fin == added.fin,
      );
      _selectedSlotIndex = (idx >= 0) ? idx : 0;
    });
  }

  bool _conflictWithinSelected(int index) {
    final a = _slots[index];
    for (int i = 0; i < _slots.length; i++) {
      if (i == index) continue;
      final b = _slots[i];
      if (a.debut.isBefore(b.fin) && b.debut.isBefore(a.fin)) return true;
    }
    return false;
  }

  bool _conflictWithExistingPlanned({
    required DateTime debut,
    required DateTime fin,
    required String currentInterviewId,
  }) {
    for (final other in _knownInterviews) {
      if (other.id == currentInterviewId) continue;
      if (other.statut != EntretienStatut.PLANIFIE) continue;
      if (debut.isBefore(other.fin) && other.debut.isBefore(fin)) return true;
    }
    return false;
  }

  Future<bool?> _confirmDialog(
    BuildContext context, {
    required String title,
    required String message,
  }) {
    return showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Continuer'),
          ),
        ],
      ),
    );
  }

  void _snack(BuildContext context, String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  String _monthNameFr(int month) {
    const m = [
      'Janvier',
      'Février',
      'Mars',
      'Avril',
      'Mai',
      'Juin',
      'Juillet',
      'Août',
      'Septembre',
      'Octobre',
      'Novembre',
      'Décembre',
    ];
    return m[month - 1];
  }

  String _dayLabelFr(DateTime d) {
    const wd = [
      'Lundi',
      'Mardi',
      'Mercredi',
      'Jeudi',
      'Vendredi',
      'Samedi',
      'Dimanche',
    ];
    const mo = [
      'Janv.',
      'Févr.',
      'Mars',
      'Avr.',
      'Mai',
      'Juin',
      'Juil.',
      'Août',
      'Sept.',
      'Oct.',
      'Nov.',
      'Déc.',
    ];
    return '${wd[d.weekday - 1]} ${d.day} ${mo[d.month - 1]}';
  }
}

class _TimeWheel extends StatelessWidget {
  final bool enabled;
  final int hour;
  final int minute;
  final void Function(int hour, int minute) onChanged;

  const _TimeWheel({
    required this.enabled,
    required this.hour,
    required this.minute,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final hours = List<int>.generate(24, (i) => i);
    final minutes = List<int>.generate(12, (i) => i * 5);

    final hIndex = hours.indexOf(hour.clamp(0, 23));
    final nearestMinute = (minute / 5).round() * 5;
    final mIndex = minutes.indexOf(nearestMinute.clamp(0, 55));

    return Container(
      height: 120,
      decoration: BoxDecoration(
        color: Colors.white10,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white12),
      ),
      child: AbsorbPointer(
        absorbing: !enabled,
        child: Row(
          children: [
            Expanded(
              child: CupertinoPicker(
                backgroundColor: Colors.transparent,
                scrollController: FixedExtentScrollController(
                  initialItem: hIndex < 0 ? 0 : hIndex,
                ),
                itemExtent: 34,
                onSelectedItemChanged: (i) => onChanged(hours[i], minute),
                children: hours
                    .map(
                      (h) => Center(
                        child: Text(
                          h.toString().padLeft(2, '0'),
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
            const Text(
              ':',
              style: TextStyle(
                color: Colors.white70,
                fontWeight: FontWeight.w900,
              ),
            ),
            Expanded(
              child: CupertinoPicker(
                backgroundColor: Colors.transparent,
                scrollController: FixedExtentScrollController(
                  initialItem: mIndex < 0 ? 0 : mIndex,
                ),
                itemExtent: 34,
                onSelectedItemChanged: (i) => onChanged(hour, minutes[i]),
                children: minutes
                    .map(
                      (m) => Center(
                        child: Text(
                          m.toString().padLeft(2, '0'),
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
