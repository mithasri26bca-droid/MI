import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../models/ride.dart';

enum _HistoryPeriod { all, day, week, month }

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({
    super.key,
    required this.rides,
    required this.loading,
    required this.onOpenRide,
    required this.onAddRide,
  });

  final List<Ride> rides;
  final bool loading;
  final ValueChanged<Ride> onOpenRide;
  final VoidCallback onAddRide;

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final _searchController = TextEditingController();
  _HistoryPeriod _period = _HistoryPeriod.all;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<Ride> _filteredRides() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final weekStart = today.subtract(Duration(days: today.weekday - 1));
    final query = _searchController.text.trim().toLowerCase();
    return widget.rides.where((ride) {
      final rideDay = DateTime(ride.date.year, ride.date.month, ride.date.day);
      final matchesPeriod = switch (_period) {
        _HistoryPeriod.all => true,
        _HistoryPeriod.day => rideDay == today,
        _HistoryPeriod.week => !rideDay.isBefore(weekStart) &&
            rideDay.isBefore(weekStart.add(const Duration(days: 7))),
        _HistoryPeriod.month =>
          ride.date.year == now.year && ride.date.month == now.month,
      };
      if (!matchesPeriod || query.isEmpty) return matchesPeriod;
      final searchable = [
        _dateLabel(ride.date),
        ride.date.toIso8601String(),
        ride.distanceKm.toStringAsFixed(1),
        ride.notes,
      ].join(' ').toLowerCase();
      return searchable.contains(query);
    }).toList();
  }

  Future<void> _exportCsv() async {
    final csv = StringBuffer(
      'date,distance_km,duration_minutes,average_speed_kmh,route_notes\r\n',
    );
    for (final ride in widget.rides) {
      csv.write([
        _csvCell(ride.date.toIso8601String()),
        _csvCell(ride.distanceKm.toStringAsFixed(2)),
        _csvCell('${ride.durationMinutes}'),
        _csvCell(ride.averageSpeedKmh.toStringAsFixed(2)),
        _csvCell(ride.notes),
      ].join(','));
      csv.write('\r\n');
    }

    try {
      await Share.shareXFiles(
        [
          XFile.fromData(
            Uint8List.fromList(utf8.encode(csv.toString())),
            mimeType: 'text/csv',
            name: 'cycling-rides.csv',
          ),
        ],
        subject: 'Cycling ride history',
        fileNameOverrides: const ['cycling-rides.csv'],
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not export your rides: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final rides = _filteredRides();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Ride history'),
        actions: [
          IconButton(
            onPressed: widget.rides.isEmpty ? null : _exportCsv,
            tooltip: 'Export CSV',
            icon: const Icon(Icons.ios_share_rounded),
          ),
        ],
      ),
      body: widget.loading && widget.rides.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                  sliver: SliverToBoxAdapter(
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final search = TextField(
                          controller: _searchController,
                          onChanged: (_) => setState(() {}),
                          decoration: const InputDecoration(
                            hintText: 'Search by date or route note',
                            prefixIcon: Icon(Icons.search_rounded),
                            isDense: true,
                          ),
                        );
                        final filter = DropdownButton<_HistoryPeriod>(
                          value: _period,
                          onChanged: (value) {
                            if (value != null) setState(() => _period = value);
                          },
                          items: const [
                            DropdownMenuItem(
                              value: _HistoryPeriod.all,
                              child: Text('All'),
                            ),
                            DropdownMenuItem(
                              value: _HistoryPeriod.day,
                              child: Text('Today'),
                            ),
                            DropdownMenuItem(
                              value: _HistoryPeriod.week,
                              child: Text('Week'),
                            ),
                            DropdownMenuItem(
                              value: _HistoryPeriod.month,
                              child: Text('Month'),
                            ),
                          ],
                        );

                        if (constraints.maxWidth < 420) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              search,
                              Align(
                                alignment: Alignment.centerRight,
                                child: filter,
                              ),
                            ],
                          );
                        }
                        return Row(
                          children: [
                            Expanded(child: search),
                            const SizedBox(width: 10),
                            filter,
                          ],
                        );
                      },
                    ),
                  ),
                ),
                if (rides.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: _HistoryEmpty(
                      hasAnyRides: widget.rides.isNotEmpty,
                      onAddRide: widget.onAddRide,
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          final ride = rides[index];
                          return Card(
                            child: ListTile(
                              onTap: () => widget.onOpenRide(ride),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 10,
                              ),
                              leading: CircleAvatar(
                                backgroundColor: Theme.of(context)
                                    .colorScheme
                                    .primaryContainer,
                                child: Icon(
                                  Icons.directions_bike_rounded,
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                              ),
                              title: Text(
                                '${ride.distanceKm.toStringAsFixed(1)} km ride',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              subtitle: Padding(
                                padding: const EdgeInsets.only(top: 5),
                                child: Text(
                                  '${ride.formattedDuration} · ${_dateLabel(ride.date)}'
                                  '${ride.notes.isEmpty ? '' : '\n${ride.notes}'}',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              trailing: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    ride.averageSpeedKmh.toStringAsFixed(1),
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium
                                        ?.copyWith(
                                          fontWeight: FontWeight.w800,
                                        ),
                                  ),
                                  Text(
                                    'km/h',
                                    style:
                                        Theme.of(context).textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                        childCount: rides.length,
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}

class _HistoryEmpty extends StatelessWidget {
  const _HistoryEmpty({
    required this.hasAnyRides,
    required this.onAddRide,
  });

  final bool hasAnyRides;
  final VoidCallback onAddRide;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                hasAnyRides
                    ? Icons.search_off_rounded
                    : Icons.directions_bike_rounded,
                size: 60,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(height: 14),
              Text(
                hasAnyRides ? 'No matching rides' : 'No rides yet',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              Text(
                hasAnyRides
                    ? 'Try another search or choose a different period.'
                    : 'Your saved rides will appear here.',
                textAlign: TextAlign.center,
              ),
              if (!hasAnyRides) ...[
                const SizedBox(height: 18),
                FilledButton.icon(
                  onPressed: onAddRide,
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Add your first ride'),
                ),
              ],
            ],
          ),
        ),
      );
}

String _csvCell(String value) => '"${value.replaceAll('"', '""')}"';

String _dateLabel(DateTime date) =>
    '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
