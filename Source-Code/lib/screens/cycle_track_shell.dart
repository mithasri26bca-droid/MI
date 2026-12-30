import 'dart:async';

import 'package:flutter/material.dart';

import '../data/ride_store.dart';
import '../models/ride.dart';
import 'history_screen.dart';
import 'home_screen.dart';
import 'profile_screen.dart';
import 'ride_details_screen.dart';
import 'ride_form_screen.dart';
import 'settings_screen.dart';
import 'statistics_screen.dart';

class CycleTrackShell extends StatefulWidget {
  const CycleTrackShell({
    super.key,
    required this.store,
    required this.onThemeModeChanged,
  });

  final RideStore store;
  final ValueChanged<ThemeMode> onThemeModeChanged;

  @override
  State<CycleTrackShell> createState() => _CycleTrackShellState();
}

class _CycleTrackShellState extends State<CycleTrackShell> {
  int _selectedIndex = 0;
  List<Ride> _rides = const [];
  String _profileName = 'Cyclist';
  int _settingsRevision = 0;
  bool _loading = true;
  Object? _loadError;

  @override
  void initState() {
    super.initState();
    unawaited(_loadRides());
    unawaited(_loadProfileName());
  }

  Future<void> _loadProfileName() async {
    try {
      final settings = await widget.store.getSettings();
      if (!mounted) return;
      final name = settings['profile_name']?.trim();
      if (name != null && name.isNotEmpty) {
        setState(() => _profileName = name);
      }
    } catch (error) {
      debugPrint('Could not load profile name: $error');
    }
  }

  Future<void> _loadRides() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final rides = await widget.store.getRides();
      if (!mounted) return;
      setState(() {
        _rides = rides;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loadError = error;
        _loading = false;
      });
    }
  }

  Future<void> _saveRide(Ride ride) async {
    if (ride.id == null) {
      await widget.store.addRide(ride);
    } else {
      await widget.store.updateRide(ride);
    }
    await _loadRides();
    if (ride.id == null && mounted) setState(() => _selectedIndex = 0);
  }

  Future<void> _deleteRide(int id) async {
    await widget.store.deleteRide(id);
    await _loadRides();
  }

  Future<void> _openRide(Ride ride) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => RideDetailsScreen(
          ride: ride,
          onEdit: (updatedRide) async {
            return Navigator.of(context).push<Ride>(
              MaterialPageRoute(
                builder: (_) => RideFormScreen(
                  ride: updatedRide,
                  onSave: _saveRide,
                ),
              ),
            );
          },
          onDelete: _deleteRide,
        ),
      ),
    );
    await _loadRides();
  }

  Future<void> _openSettings() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => SettingsScreen(
          store: widget.store,
          onThemeModeChanged: widget.onThemeModeChanged,
        ),
      ),
    );
    if (mounted) setState(() => _settingsRevision++);
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomeScreen(
        rides: _rides,
        welcomeName: _profileName,
        loading: _loading,
        onAddRide: () => setState(() => _selectedIndex = 1),
        onRetry: _loadRides,
      ),
      RideFormScreen(
        embedded: true,
        onSave: _saveRide,
      ),
      HistoryScreen(
        rides: _rides,
        loading: _loading,
        onOpenRide: _openRide,
        onAddRide: () => setState(() => _selectedIndex = 1),
      ),
      StatisticsScreen(
        rides: _rides,
        store: widget.store,
        settingsRevision: _settingsRevision,
      ),
      ProfileScreen(
        store: widget.store,
        onOpenSettings: _openSettings,
        onProfileNameChanged: (name) => setState(() => _profileName = name),
      ),
    ];

    return Scaffold(
      body: _loadError != null
          ? _LoadErrorView(error: _loadError!, onRetry: _loadRides)
          : IndexedStack(index: _selectedIndex, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) =>
            setState(() => _selectedIndex = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.add_circle_outline_rounded),
            selectedIcon: Icon(Icons.add_circle_rounded),
            label: 'Add Ride',
          ),
          NavigationDestination(
            icon: Icon(Icons.history_rounded),
            label: 'History',
          ),
          NavigationDestination(
            icon: Icon(Icons.insights_outlined),
            selectedIcon: Icon(Icons.insights_rounded),
            label: 'Statistics',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}

class _LoadErrorView extends StatelessWidget {
  const _LoadErrorView({required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.cloud_off_rounded,
                      size: 48,
                      color: Theme.of(context).colorScheme.error,
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Your rides could not be loaded.',
                      style: Theme.of(context).textTheme.titleLarge,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '$error',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: onRetry,
                      icon: const Icon(Icons.refresh_rounded),
                      label: const Text('Try again'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
}
