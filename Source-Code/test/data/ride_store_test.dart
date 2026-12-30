import 'package:cycle_track/data/ride_store.dart';
import 'package:cycle_track/models/ride.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late Database database;
  late RideStore store;

  setUpAll(() {
    sqfliteFfiInit();
  });

  setUp(() async {
    database = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: RideStore.createSchema,
      ),
    );
    store = RideStore(database: database);
  });

  tearDown(() => database.close());

  test('adds and reads a ride with its calculated average speed', () async {
    final added = await store.addRide(_ride(distance: 24, minutes: 80));

    expect(added.id, isNotNull);
    final rides = await store.getRides();
    expect(rides, hasLength(1));
    expect(rides.single.averageSpeedKmh, 18);
    final storedRide = (await database.query('rides')).single;
    expect(storedRide['average_speed_kmh'], 18);
  });

  test('updates an existing ride', () async {
    final added = await store.addRide(_ride(distance: 24, minutes: 80));
    final updated = Ride(
      id: added.id,
      distanceKm: 32,
      durationMinutes: 100,
      notes: 'Riverside loop',
      date: added.date,
    );

    await store.updateRide(updated);

    final saved = (await store.getRides()).single;
    expect(saved.distanceKm, 32);
    expect(saved.notes, 'Riverside loop');
    expect(saved.averageSpeedKmh, 19.2);
  });

  test('deletes an existing ride', () async {
    final added = await store.addRide(_ride(distance: 24, minutes: 80));

    await store.deleteRide(added.id!);

    expect(await store.getRides(), isEmpty);
  });

  test('persists application settings', () async {
    await store.saveSettings({
      'daily_goal_km': '25',
      'theme_mode': 'dark',
    });

    expect(await store.getSettings(), {
      'daily_goal_km': '25',
      'theme_mode': 'dark',
    });
  });
}

Ride _ride({required double distance, required int minutes}) => Ride(
      distanceKm: distance,
      durationMinutes: minutes,
      notes: 'Park loop',
      date: DateTime.utc(2026, 12, 1),
    );
