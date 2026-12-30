import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

import 'data/ride_store.dart';
import 'screens/cycle_track_shell.dart';
import 'screens/splash_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  if (kIsWeb) {
    databaseFactory = databaseFactoryFfiWeb;
  }
  runApp(const CycleTrackApp());
}

class CycleTrackApp extends StatefulWidget {
  const CycleTrackApp({super.key});

  @override
  State<CycleTrackApp> createState() => _CycleTrackAppState();
}

class _CycleTrackAppState extends State<CycleTrackApp> {
  final _store = RideStore();
  ThemeMode _themeMode = ThemeMode.light;

  @override
  void initState() {
    super.initState();
    unawaited(_loadThemeMode());
  }

  Future<void> _loadThemeMode() async {
    try {
      final settings = await _store.getSettings();
      final savedMode = settings['theme_mode'];
      if (!mounted || savedMode == null) return;
      setState(() {
        _themeMode = switch (savedMode) {
          'dark' => ThemeMode.dark,
          'system' => ThemeMode.system,
          _ => ThemeMode.light,
        };
      });
    } catch (error) {
      debugPrint('Could not load saved theme: $error');
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Cycling Log',
      debugShowCheckedModeBanner: false,
      theme: _buildTheme(Brightness.light),
      darkTheme: _buildTheme(Brightness.dark),
      themeMode: _themeMode,
      home: _AppStartup(
        store: _store,
        onThemeModeChanged: (mode) => setState(() => _themeMode = mode),
      ),
    );
  }

  ThemeData _buildTheme(Brightness brightness) {
    const green = Color(0xFF16845B);
    final dark = brightness == Brightness.dark;
    final surface = dark ? const Color(0xFF111A16) : const Color(0xFFF7F9F7);
    final colorScheme = ColorScheme.fromSeed(
      seedColor: green,
      brightness: brightness,
      surface: surface,
    );
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: colorScheme.outlineVariant),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: surface,
      appBarTheme: AppBarTheme(
        backgroundColor: surface,
        foregroundColor: colorScheme.onSurface,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: colorScheme.surfaceContainerLow,
        elevation: 1,
        shadowColor: colorScheme.onSurface.withValues(alpha: 0.08),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colorScheme.surfaceContainerLow,
        border: border,
        enabledBorder: border,
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: green, width: 1.6),
        ),
      ),
    );
  }
}

class _AppStartup extends StatefulWidget {
  const _AppStartup({
    required this.store,
    required this.onThemeModeChanged,
  });

  final RideStore store;
  final ValueChanged<ThemeMode> onThemeModeChanged;

  @override
  State<_AppStartup> createState() => _AppStartupState();
}

class _AppStartupState extends State<_AppStartup> {
  bool _showSplash = true;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 350),
      child: _showSplash
          ? SplashScreen(
              key: const ValueKey('splash'),
              onFinished: () => setState(() => _showSplash = false),
            )
          : CycleTrackShell(
              key: const ValueKey('app'),
              store: widget.store,
              onThemeModeChanged: widget.onThemeModeChanged,
            ),
    );
  }
}
