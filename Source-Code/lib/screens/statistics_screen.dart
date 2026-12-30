import 'dart:async';

import 'package:flutter/material.dart';

import '../data/ride_store.dart';
import '../models/ride.dart';

class StatisticsScreen extends StatefulWidget {
  const StatisticsScreen({
    super.key,
    required this.rides,
    required this.store,
    required this.settingsRevision,
  });

  final List<Ride> rides;
  final RideStore store;
  final int settingsRevision;

  @override
  State<StatisticsScreen> createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends State<StatisticsScreen> {
  DateTime _selectedDay = _dateOnly(DateTime.now());
  DateTime _selectedWeek = _dateOnly(DateTime.now());
  DateTime _selectedMonth = DateTime(DateTime.now().year, DateTime.now().month);
  double _dailyGoalKm = 20;
  double _weeklyGoalKm = 100;

  @override
  void initState() {
    super.initState();
    unawaited(_loadGoals());
  }

  @override
  void didUpdateWidget(covariant StatisticsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.store != widget.store ||
        oldWidget.settingsRevision != widget.settingsRevision) {
      unawaited(_loadGoals());
    }
  }

  Future<void> _loadGoals() async {
    try {
      final settings = await widget.store.getSettings();
      if (!mounted) return;
      setState(() {
        _dailyGoalKm = double.tryParse(settings['daily_goal_km'] ?? '') ?? 20;
        _weeklyGoalKm =
            double.tryParse(settings['weekly_goal_km'] ?? '') ?? 100;
      });
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not load cycling goals: $error')),
      );
    }
  }

  Future<void> _pickDay() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _selectedDay,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );
    if (selected != null && mounted) {
      setState(() => _selectedDay = _dateOnly(selected));
    }
  }

  Future<void> _pickWeek() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _selectedWeek,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );
    if (selected != null && mounted) {
      setState(() => _selectedWeek = _dateOnly(selected));
    }
  }

  Future<void> _pickMonth() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: DateTime(
        _selectedMonth.year,
        _selectedMonth.month,
        1,
      ),
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
      initialDatePickerMode: DatePickerMode.year,
    );
    if (selected != null && mounted) {
      setState(
        () => _selectedMonth = DateTime(selected.year, selected.month),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final dayRides = widget.rides
        .where((ride) => _sameDay(ride.date, _selectedDay))
        .toList();
    final weekStart = _weekStart(_selectedWeek);
    final weekRides = widget.rides
        .where((ride) =>
            !ride.date.isBefore(weekStart) &&
            ride.date.isBefore(weekStart.add(const Duration(days: 7))))
        .toList();
    final previousWeekRides = widget.rides.where((ride) {
      final date = _dateOnly(ride.date);
      return !date.isBefore(weekStart.subtract(const Duration(days: 7))) &&
          date.isBefore(weekStart);
    }).toList();
    final monthRides = widget.rides.where((ride) =>
        ride.date.year == _selectedMonth.year &&
        ride.date.month == _selectedMonth.month);
    final dailyDistance = _totalDistance(dayRides);
    final weeklyDistance = _totalDistance(weekRides);
    final weeklyChange = weeklyDistance - _totalDistance(previousWeekRides);
    final dayDistances = List<double>.generate(
      7,
      (index) => _totalDistance(
        weekRides
            .where(
              (ride) => _sameDay(
                ride.date,
                weekStart.add(Duration(days: index)),
              ),
            )
            .toList(),
      ),
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Statistics')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          _SectionTitle(
            title: 'Daily report',
            trailing: TextButton.icon(
              onPressed: _pickDay,
              icon: const Icon(Icons.calendar_month_outlined),
              label: Text(_formatDate(_selectedDay)),
            ),
          ),
          _SummaryGrid(
            values: [
              _SummaryValue(
                  'Distance', '${dailyDistance.toStringAsFixed(1)} km'),
              _SummaryValue('Ride time', _formatDuration(dayRides)),
              _SummaryValue('Rides', '${dayRides.length}'),
              _SummaryValue(
                'Avg. speed',
                '${_averageSpeed(dayRides).toStringAsFixed(1)} km/h',
              ),
            ],
          ),
          const SizedBox(height: 10),
          _GoalProgress(
            label: 'Daily distance goal',
            distance: dailyDistance,
            goal: _dailyGoalKm,
          ),
          const SizedBox(height: 24),
          _SectionTitle(
            title: 'Weekly report',
            trailing: TextButton.icon(
              onPressed: _pickWeek,
              icon: const Icon(Icons.calendar_view_week_outlined),
              label: Text('Week of ${_formatDate(weekStart)}'),
            ),
          ),
          Card(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${weeklyDistance.toStringAsFixed(1)} km',
                    style: Theme.of(context)
                        .textTheme
                        .headlineSmall
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  Text(
                    '${_formatDuration(weekRides)} · ${weekRides.length} rides',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    height: 148,
                    width: double.infinity,
                    child: CustomPaint(
                      painter: _WeeklyChartPainter(
                        values: dayDistances,
                        color: Theme.of(context).colorScheme.primary,
                        gridColor: Theme.of(context).colorScheme.outlineVariant,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: const [
                      'Mon',
                      'Tue',
                      'Wed',
                      'Thu',
                      'Fri',
                      'Sat',
                      'Sun',
                    ].map((day) => Text(day)).toList(),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          _GoalProgress(
            label: 'Weekly distance goal',
            distance: weeklyDistance,
            goal: _weeklyGoalKm,
          ),
          Card(
            child: ListTile(
              leading: Icon(
                weeklyChange >= 0 ? Icons.trending_up : Icons.trending_down,
                color: weeklyChange >= 0
                    ? Theme.of(context).colorScheme.primary
                    : Theme.of(context).colorScheme.error,
              ),
              title: const Text('Compared with last week'),
              subtitle: Text(
                '${weeklyChange >= 0 ? '+' : ''}${weeklyChange.toStringAsFixed(1)} km',
              ),
            ),
          ),
          const SizedBox(height: 24),
          _SectionTitle(
            title: 'Monthly report',
            trailing: TextButton.icon(
              onPressed: _pickMonth,
              icon: const Icon(Icons.calendar_month_outlined),
              label: Text(_monthLabel(_selectedMonth)),
            ),
          ),
          _SummaryGrid(
            values: [
              _SummaryValue(
                'Distance',
                '${_totalDistance(monthRides).toStringAsFixed(1)} km',
              ),
              _SummaryValue('Rides', '${monthRides.length}'),
              _SummaryValue('Ride time', _formatDuration(monthRides)),
              _SummaryValue(
                'Avg. speed',
                '${_averageSpeed(monthRides).toStringAsFixed(1)} km/h',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, required this.trailing});

  final String title;
  final Widget trailing;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) {
          final heading = Text(
            title,
            style: Theme.of(context)
                .textTheme
                .titleLarge
                ?.copyWith(fontWeight: FontWeight.w700),
          );
          if (constraints.maxWidth < 420) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                heading,
                Align(alignment: Alignment.centerRight, child: trailing),
              ],
            );
          }
          return Row(
            children: [
              Expanded(child: heading),
              trailing,
            ],
          );
        },
      );
}

class _SummaryValue {
  const _SummaryValue(this.label, this.value);

  final String label;
  final String value;
}

class _SummaryGrid extends StatelessWidget {
  const _SummaryGrid({required this.values});

  final List<_SummaryValue> values;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) {
          const spacing = 10.0;
          final width = (constraints.maxWidth - spacing) / 2;
          return Wrap(
            spacing: spacing,
            runSpacing: spacing,
            children: values
                .map(
                  (item) => SizedBox(
                    width: width,
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(15),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.label,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            const SizedBox(height: 7),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                item.value,
                                style: Theme.of(context)
                                    .textTheme
                                    .titleLarge
                                    ?.copyWith(fontWeight: FontWeight.w800),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                )
                .toList(),
          );
        },
      );
}

class _GoalProgress extends StatelessWidget {
  const _GoalProgress({
    required this.label,
    required this.distance,
    required this.goal,
  });

  final String label;
  final double distance;
  final double goal;

  @override
  Widget build(BuildContext context) {
    final progress =
        goal <= 0 ? 0.0 : (distance / goal).clamp(0.0, 1.0).toDouble();
    final remaining = (goal - distance).clamp(0.0, double.infinity);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 10),
            LinearProgressIndicator(value: progress),
            const SizedBox(height: 8),
            Text(
              distance >= goal
                  ? 'Goal completed · ${distance.toStringAsFixed(1)} / ${goal.toStringAsFixed(1)} km'
                  : '${remaining.toStringAsFixed(1)} km to go · '
                      '${distance.toStringAsFixed(1)} / ${goal.toStringAsFixed(1)} km',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _WeeklyChartPainter extends CustomPainter {
  const _WeeklyChartPainter({
    required this.values,
    required this.color,
    required this.gridColor,
  });

  final List<double> values;
  final Color color;
  final Color gridColor;

  @override
  void paint(Canvas canvas, Size size) {
    const chartTop = 8.0;
    const chartBottom = 12.0;
    final chartHeight = size.height - chartTop - chartBottom;
    final maximum =
        values.fold<double>(1, (max, value) => value > max ? value : max);
    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    final barPaint = Paint()
      ..color = color.withValues(alpha: 0.28)
      ..style = PaintingStyle.fill;
    final linePaint = Paint()
      ..color = color
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final points = <Offset>[];
    final cellWidth = size.width / values.length;

    for (var row = 0; row < 4; row++) {
      final y = chartTop + chartHeight * row / 3;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }
    for (var index = 0; index < values.length; index++) {
      final x = cellWidth * (index + 0.5);
      final barHeight = chartHeight * values[index] / maximum;
      final top = chartTop + chartHeight - barHeight;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x - cellWidth * 0.18, top, cellWidth * 0.36, barHeight),
          const Radius.circular(5),
        ),
        barPaint,
      );
      points.add(Offset(x, top));
    }
    if (points.length > 1) {
      final line = Path()..moveTo(points.first.dx, points.first.dy);
      for (final point in points.skip(1)) {
        line.lineTo(point.dx, point.dy);
      }
      canvas.drawPath(line, linePaint);
    }
    for (final point in points) {
      canvas.drawCircle(point, 3.5, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(covariant _WeeklyChartPainter oldDelegate) =>
      oldDelegate.values != values ||
      oldDelegate.color != color ||
      oldDelegate.gridColor != gridColor;
}

double _totalDistance(Iterable<Ride> rides) =>
    rides.fold<double>(0, (total, ride) => total + ride.distanceKm);

int _totalMinutes(Iterable<Ride> rides) =>
    rides.fold(0, (total, ride) => total + ride.durationMinutes);

double _averageSpeed(Iterable<Ride> rides) {
  final minutes = _totalMinutes(rides);
  return minutes == 0 ? 0 : _totalDistance(rides) / (minutes / 60);
}

String _formatDuration(Iterable<Ride> rides) {
  final minutes = _totalMinutes(rides);
  final hours = minutes ~/ 60;
  final remainingMinutes = minutes % 60;
  if (hours == 0) return '$remainingMinutes min';
  if (remainingMinutes == 0) return '${hours}h';
  return '${hours}h ${remainingMinutes}m';
}

DateTime _dateOnly(DateTime date) => DateTime(date.year, date.month, date.day);

DateTime _weekStart(DateTime date) =>
    _dateOnly(date).subtract(Duration(days: date.weekday - 1));

bool _sameDay(DateTime first, DateTime second) =>
    first.year == second.year &&
    first.month == second.month &&
    first.day == second.day;

String _formatDate(DateTime date) =>
    '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';

String _monthLabel(DateTime date) {
  const months = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];
  return '${months[date.month - 1]} ${date.year}';
}
