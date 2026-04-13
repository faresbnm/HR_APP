import 'package:flutter/material.dart';

class MiniMonthCalendar extends StatelessWidget {
  final DateTime focusedMonth;
  final DateTime selectedDate;
  final ValueChanged<DateTime> onMonthChanged;
  final ValueChanged<DateTime> onDateSelected;

  const MiniMonthCalendar({
    super.key,
    required this.focusedMonth,
    required this.selectedDate,
    required this.onMonthChanged,
    required this.onDateSelected,
  });

  static const _bg = Color(0xFF0B141B);
  static const _muted = Color(0xFF7D8A97);
  static const _accent = Color(0xFF1FB6FF);

  static const _weekdays = ['DIM', 'LUN', 'MAR', 'MER', 'JEU', 'VEN', 'SAM'];
  static const _months = [
    'JANVIER',
    'FÉVRIER',
    'MARS',
    'AVRIL',
    'MAI',
    'JUIN',
    'JUILLET',
    'AOÛT',
    'SEPTEMBRE',
    'OCTOBRE',
    'NOVEMBRE',
    'DÉCEMBRE',
  ];

  @override
  Widget build(BuildContext context) {
    final firstDay = DateTime(focusedMonth.year, focusedMonth.month, 1);
    final daysInMonth = DateTime(focusedMonth.year, focusedMonth.month + 1, 0).day;

    // DIM en premier
    final leadingEmpty = firstDay.weekday % 7;
    const totalCells = 42;

    final monthLabel = '${_months[focusedMonth.month - 1]} ${focusedMonth.year}';

    return Container(
      color: _bg,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: LayoutBuilder(
        builder: (context, constraints) {
          // Ajuste la hauteur des cellules pour rester compact sur web/desktop
          const crossSpacing = 6.0;
          final cellW = (constraints.maxWidth - crossSpacing * 6) / 7;
          const desiredCellH = 34.0; // compact comme ton screenshot
          final ratio = cellW / desiredCellH;

          return Column(
            children: [
              Row(
                children: [
                  IconButton(
                    onPressed: () => onMonthChanged(DateTime(focusedMonth.year, focusedMonth.month - 1, 1)),
                    icon: const Icon(Icons.chevron_left, color: Colors.white70),
                  ),
                  Expanded(
                    child: Center(
                      child: Text(
                        monthLabel,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => onMonthChanged(DateTime(focusedMonth.year, focusedMonth.month + 1, 1)),
                    icon: const Icon(Icons.chevron_right, color: Colors.white70),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: _weekdays
                    .map(
                      (d) => Expanded(
                        child: Center(
                          child: Text(
                            d,
                            style: const TextStyle(
                              color: _muted,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 10),

              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: totalCells,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 7,
                  mainAxisSpacing: 6,
                  crossAxisSpacing: 6,
                  childAspectRatio: ratio,
                ),
                itemBuilder: (_, i) {
                  final dayNum = i - leadingEmpty + 1;
                  if (dayNum < 1 || dayNum > daysInMonth) {
                    return const SizedBox.shrink();
                  }

                  final d = DateTime(focusedMonth.year, focusedMonth.month, dayNum);
                  final isSelected = _isSameDay(d, selectedDate);

                  return InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => onDateSelected(d),
                    child: Container(
                      decoration: BoxDecoration(
                        color: isSelected ? _accent : Colors.transparent,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Center(
                        child: Text(
                          '$dayNum',
                          style: TextStyle(
                            color: isSelected ? Colors.white : Colors.white70,
                            fontWeight: FontWeight.w800,
                            fontSize: 12.5,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ],
          );
        },
      ),
    );
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }
}
