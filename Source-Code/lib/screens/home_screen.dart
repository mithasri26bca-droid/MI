import 'package:flutter/material.dart';

import '../models/ride.dart';
import '../widgets/metric_card.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.rides,
    required this.welcomeName,
    required this.loading,
    required this.onAddRide,
    required this.onRetry,
  });

  final List<Ride> rides;
  final String welcomeName;
  final bool loading;
  final VoidCallback onAddRide;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    final totalDistance = rides.fold<double>(
      0,
      (total, ride) => total + ride.distanceKm,
    );
    final totalMinutes = rides.fold<int>(
      0,
      (total, ride) => total + ride.durationMinutes,
    );
    final averageSpeed =
        totalMinutes == 0 ? 0.0 : totalDistance / (totalMinutes / 60);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Cycling Log', style: TextStyle(fontWeight: FontWeight.w800)),
            Text(
              'Your rides, at a glance',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.normal),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Icon(
              Icons.directions_bike_rounded,
              color: theme.colorScheme.primary,
              size: 30,
            ),
          ),
        ],
      ),
      body: loading && rides.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: onRetry,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 26),
                children: [
                  _WelcomeCard(
                    name: welcomeName,
                    onAddRide: onAddRide,
                  ),
                  const SizedBox(height: 22),
                  Text(
                    'Your progress',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 14),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final columns = constraints.maxWidth > 560 ? 4 : 2;
                      final cardWidth =
                          (constraints.maxWidth - 12 * (columns - 1)) /
                              columns;
                      return Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: [
                          MetricCard(
                            width: cardWidth,
                            icon: Icons.route_rounded,
                            label: 'Total rides',
                            value: '${rides.length}',
                            unit: rides.length == 1 ? 'ride' : 'rides',
                          ),
                          MetricCard(
                            width: cardWidth,
                            icon: Icons.map_outlined,
                            label: 'Distance',
                            value: totalDistance.toStringAsFixed(1),
                            unit: 'km',
                          ),
                          MetricCard(
                            width: cardWidth,
                            icon: Icons.timer_outlined,
                            label: 'Ride time',
                            value: _formatTotalDuration(totalMinutes),
                            unit: 'total',
                          ),
                          MetricCard(
                            width: cardWidth,
                            icon: Icons.speed_rounded,
                            label: 'Avg. speed',
                            value: averageSpeed.toStringAsFixed(1),
                            unit: 'km/h',
                          ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 24),
                  if (rides.isEmpty)
                    _EmptyRidePrompt(onAddRide: onAddRide)
                  else ...[
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Recent ride',
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Text(
                          'Newest first',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _RecentRideCard(ride: rides.first),
                  ],
                ],
              ),
            ),
    );
  }
}

String _formatTotalDuration(int totalMinutes) {
  final hours = totalMinutes ~/ 60;
  final minutes = totalMinutes % 60;
  if (hours == 0) return '$minutes min';
  return minutes == 0 ? '${hours}h' : '${hours}h ${minutes}m';
}

class _WelcomeCard extends StatelessWidget {
  const _WelcomeCard({
    required this.name,
    required this.onAddRide,
  });

  final String name;
  final VoidCallback onAddRide;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [colors.primary, const Color(0xFF0D6242)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _greeting(name),
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: Colors.white.withValues(alpha: 0.82),
                        fontWeight: FontWeight.w600,
                      ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Ready for your next ride?',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: 8),
                Text(
                  '${_todayLabel()} · Keep your cycling journey moving.',
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.86)),
                ),
                const SizedBox(height: 18),
                FilledButton.tonalIcon(
                  onPressed: onAddRide,
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Add a ride'),
                  style: FilledButton.styleFrom(
                    foregroundColor: colors.primary,
                    backgroundColor: Colors.white,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          const Icon(
            Icons.directions_bike_rounded,
            size: 64,
            color: Color(0x99FFFFFF),
          ),
        ],
      ),
    );
  }
}

class _EmptyRidePrompt extends StatelessWidget {
  const _EmptyRidePrompt({required this.onAddRide});

  final VoidCallback onAddRide;

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: Column(
            children: [
              Icon(
                Icons.pedal_bike_rounded,
                size: 54,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(height: 10),
              Text(
                'Your first ride starts here',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Add a ride to start building your personal cycling log.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 14),
              FilledButton.icon(
                onPressed: onAddRide,
                icon: const Icon(Icons.add_rounded),
                label: const Text('Add your first ride'),
              ),
            ],
          ),
        ),
      );
}

class _RecentRideCard extends StatelessWidget {
  const _RecentRideCard({required this.ride});

  final Ride ride;

  @override
  Widget build(BuildContext context) => Card(
        child: ListTile(
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
          leading: CircleAvatar(
            backgroundColor: Theme.of(context).colorScheme.primaryContainer,
            child: Icon(
              Icons.directions_bike_rounded,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
          title: Text('${ride.distanceKm.toStringAsFixed(1)} km ride'),
          subtitle: Text('${ride.formattedDuration} · ${_formatDate(ride.date)}'),
          trailing: Text(
            '${ride.averageSpeedKmh.toStringAsFixed(1)}\nkm/h',
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      );
}

String _formatDate(DateTime date) =>
    '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';

String _greeting(String name) {
  final hour = DateTime.now().hour;
  final timeOfDay = hour < 12
      ? 'Good morning'
      : hour < 17
          ? 'Good afternoon'
          : 'Good evening';
  return '$timeOfDay, $name';
}

String _todayLabel() {
  const weekdays = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];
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
  final today = DateTime.now();
  return '${weekdays[today.weekday - 1]}, ${months[today.month - 1]} ${today.day}';
}
