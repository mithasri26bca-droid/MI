import 'package:cycle_track/data/ride_store.dart';
import 'package:cycle_track/models/ride.dart';
import 'package:cycle_track/screens/cycle_track_shell.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(sqfliteFfiInit);

  testWidgets('primary screens stay usable in a compact viewport',
      (tester) async {
    tester.view.physicalSize = const Size(320, 240);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);

    final database = await tester.runAsync(_createDatabase);
    if (database == null) fail('Could not create the test database.');
    addTearDown(() async {
      await tester.runAsync(database.close);
    });
    final store = RideStore(database: database);
    await tester.runAsync(
      () => store.addRide(
        Ride(
          distanceKm: 18.5,
          durationMinutes: 75,
          notes: 'Riverside route',
          date: DateTime(2026, 12, 1),
        ),
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: CycleTrackShell(
          store: store,
          onThemeModeChanged: (_) {},
        ),
      ),
    );
    await _pumpAsync(tester);
    expect(tester.takeException(), isNull);

    for (var index = 1; index < 5; index++) {
      final navigationBar = tester.widget<NavigationBar>(
        find.byType(NavigationBar),
      );
      navigationBar.onDestinationSelected!(index);
      await tester.pump(const Duration(milliseconds: 500));
      expect(tester.takeException(), isNull, reason: 'Tab $index');
    }
  });

  testWidgets('ride load errors scroll instead of overflowing', (tester) async {
    tester.view.physicalSize = const Size(320, 180);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);

    final database = await tester.runAsync(
      () => databaseFactoryFfi.openDatabase(inMemoryDatabasePath),
    );
    if (database == null) fail('Could not create the test database.');
    addTearDown(() async {
      await tester.runAsync(database.close);
    });

    await tester.pumpWidget(
      MaterialApp(
        home: CycleTrackShell(
          store: RideStore(database: database),
          onThemeModeChanged: (_) {},
        ),
      ),
    );
    await _pumpAsync(tester);

    expect(find.text('Your rides could not be loaded.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

Future<void> _pumpAsync(WidgetTester tester) async {
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 100)),
  );
  await tester.pump();
}

Future<Database> _createDatabase() => databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: RideStore.createSchema,
      ),
    );
