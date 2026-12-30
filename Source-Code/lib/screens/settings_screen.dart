import 'dart:async';

import 'package:flutter/material.dart';

import '../data/ride_store.dart';
import '../services/ride_reminder_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    required this.store,
    required this.onThemeModeChanged,
  });

  final RideStore store;
  final ValueChanged<ThemeMode> onThemeModeChanged;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _dailyGoalController;
  late final TextEditingController _weeklyGoalController;
  ThemeMode _themeMode = ThemeMode.light;
  bool _reminderEnabled = false;
  bool _loading = true;
  bool _savingGoals = false;
  bool _updatingReminder = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _dailyGoalController = TextEditingController(text: '20');
    _weeklyGoalController = TextEditingController(text: '100');
    unawaited(_loadSettings());
  }

  @override
  void dispose() {
    _dailyGoalController.dispose();
    _weeklyGoalController.dispose();
    super.dispose();
  }

  Future<void> _loadSettings() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final settings = await widget.store.getSettings();
      if (!mounted) return;
      setState(() {
        _dailyGoalController.text = settings['daily_goal_km'] ?? '20';
        _weeklyGoalController.text = settings['weekly_goal_km'] ?? '100';
        _themeMode = switch (settings['theme_mode']) {
          'dark' => ThemeMode.dark,
          'system' => ThemeMode.system,
          _ => ThemeMode.light,
        };
        _reminderEnabled = settings['reminder_enabled'] == 'true';
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not load settings: $error';
        _loading = false;
      });
    }
  }

  Future<void> _saveGoals() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _savingGoals = true;
      _error = null;
    });
    try {
      await widget.store.saveSettings({
        'daily_goal_km': _dailyGoalController.text.trim(),
        'weekly_goal_km': _weeklyGoalController.text.trim(),
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Cycling goals saved.')),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = 'Could not save cycling goals: $error');
    } finally {
      if (mounted) setState(() => _savingGoals = false);
    }
  }

  Future<void> _changeTheme(ThemeMode? mode) async {
    if (mode == null) return;
    final key = switch (mode) {
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
      ThemeMode.light => 'light',
    };
    try {
      await widget.store.saveSettings({'theme_mode': key});
      if (!mounted) return;
      setState(() {
        _themeMode = mode;
        _error = null;
      });
      widget.onThemeModeChanged(mode);
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = 'Could not save the theme preference: $error');
    }
  }

  Future<void> _changeReminder(bool enabled) async {
    setState(() {
      _updatingReminder = true;
      _error = null;
    });
    try {
      await RideReminderService.setDailyReminder(enabled);
      await widget.store.saveSettings({
        'reminder_enabled': enabled.toString(),
      });
      if (mounted) setState(() => _reminderEnabled = enabled);
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = 'Could not update the reminder: $error');
    } finally {
      if (mounted) setState(() => _updatingReminder = false);
    }
  }

  String? _validateGoal(String? value) {
    final goal = double.tryParse(value?.trim() ?? '');
    if (goal == null || !goal.isFinite || goal <= 0) {
      return 'Enter a distance greater than zero.';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Settings')),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                children: [
                  if (_error != null) ...[
                    Card(
                      color: Theme.of(context).colorScheme.errorContainer,
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Text(
                          _error!,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.onErrorContainer,
                          ),
                        ),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: _loadSettings,
                      icon: const Icon(Icons.refresh_rounded),
                      label: const Text('Reload settings'),
                    ),
                  ],
                  Text(
                    'Cycling goals',
                    style: Theme.of(context)
                        .textTheme
                        .titleLarge
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 10),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          children: [
                            TextFormField(
                              controller: _dailyGoalController,
                              keyboardType: const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              decoration: const InputDecoration(
                                labelText: 'Daily distance goal',
                                suffixText: 'km',
                              ),
                              validator: _validateGoal,
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _weeklyGoalController,
                              keyboardType: const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              decoration: const InputDecoration(
                                labelText: 'Weekly distance goal',
                                suffixText: 'km',
                              ),
                              validator: _validateGoal,
                            ),
                            const SizedBox(height: 14),
                            FilledButton(
                              onPressed: _savingGoals ? null : _saveGoals,
                              child: Text(
                                _savingGoals ? 'Saving...' : 'Save goals',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  Text(
                    'Preferences',
                    style: Theme.of(context)
                        .textTheme
                        .titleLarge
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 10),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: DropdownButtonFormField<ThemeMode>(
                        initialValue: _themeMode,
                        decoration: const InputDecoration(
                          labelText: 'App theme',
                          border: InputBorder.none,
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: ThemeMode.light,
                            child: Text('Light'),
                          ),
                          DropdownMenuItem(
                            value: ThemeMode.dark,
                            child: Text('Dark'),
                          ),
                          DropdownMenuItem(
                            value: ThemeMode.system,
                            child: Text('Use device setting'),
                          ),
                        ],
                        onChanged: _changeTheme,
                      ),
                    ),
                  ),
                  Card(
                    child: SwitchListTile(
                      secondary: const Icon(Icons.notifications_active_outlined),
                      title: const Text('Daily ride reminder'),
                      subtitle: const Text(
                        'Get a reminder to keep moving toward your goals.',
                      ),
                      value: _reminderEnabled,
                      onChanged: _updatingReminder ? null : _changeReminder,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Card(
                    child: ListTile(
                      leading: Icon(
                        Icons.storage_rounded,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      title: const Text('On-device storage'),
                      subtitle: const Text(
                        'Your rides and preferences stay on this device.',
                      ),
                    ),
                  ),
                  Card(
                    child: ListTile(
                      leading: Icon(
                        Icons.info_outline_rounded,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      title: const Text('Cycling Log'),
                      subtitle: const Text('Simple Ride Log · Version 1.0.0'),
                    ),
                  ),
                ],
              ),
      );
}
