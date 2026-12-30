import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';

import '../models/ride.dart';

class RideStore {
  RideStore({Database? database}) : _providedDatabase = database;

  final Database? _providedDatabase;
  Future<Database>? _database;

  Future<Database> get _db async {
    final providedDatabase = _providedDatabase;
    if (providedDatabase != null) return providedDatabase;
    final pendingDatabase = _database ??= _openDatabase();
    try {
      return await pendingDatabase;
    } catch (_) {
      if (identical(_database, pendingDatabase)) _database = null;
      rethrow;
    }
  }

  Future<Database> _openDatabase() async {
    final databasesPath = await getDatabasesPath();
    return openDatabase(
      path.join(databasesPath, 'cycle_track.db'),
      version: 3,
      onCreate: createSchema,
      onUpgrade: (database, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await _createSettingsTable(database);
        }
        if (oldVersion < 3) {
          await database.execute(
            'ALTER TABLE rides ADD COLUMN average_speed_kmh '
            'REAL NOT NULL DEFAULT 0',
          );
          await database.execute(
            'UPDATE rides SET average_speed_kmh = CASE '
            'WHEN duration_minutes > 0 THEN distance_km * 60.0 / '
            'duration_minutes ELSE 0 END',
          );
        }
      },
    );
  }

  static Future<void> createSchema(Database database, int version) async {
    await database.execute('''
      CREATE TABLE rides (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        distance_km REAL NOT NULL,
        duration_minutes INTEGER NOT NULL,
        notes TEXT NOT NULL,
        ride_date TEXT NOT NULL,
        average_speed_kmh REAL NOT NULL
      )
    ''');
    await _createSettingsTable(database);
  }

  static Future<void> _createSettingsTable(Database database) async {
    await database.execute('''
      CREATE TABLE IF NOT EXISTS app_settings (
        setting_key TEXT PRIMARY KEY,
        setting_value TEXT NOT NULL
      )
    ''');
  }

  Future<List<Ride>> getRides() async {
    final rows = await (await _db).query(
      'rides',
      orderBy: 'ride_date DESC, id DESC',
    );
    return rows.map(Ride.fromMap).toList();
  }

  Future<Ride> addRide(Ride ride) async {
    final id = await (await _db).insert('rides', ride.toMap());
    return Ride(
      id: id,
      distanceKm: ride.distanceKm,
      durationMinutes: ride.durationMinutes,
      notes: ride.notes,
      date: ride.date,
    );
  }

  Future<void> updateRide(Ride ride) async {
    final id = ride.id;
    if (id == null) throw ArgumentError('Cannot update a ride without an ID.');
    final changed = await (await _db).update(
      'rides',
      ride.toMap(),
      where: 'id = ?',
      whereArgs: [id],
    );
    if (changed == 0) throw StateError('Ride $id was not found.');
  }

  Future<void> deleteRide(int id) async {
    final deleted = await (await _db).delete(
      'rides',
      where: 'id = ?',
      whereArgs: [id],
    );
    if (deleted == 0) throw StateError('Ride $id was not found.');
  }

  Future<Map<String, String>> getSettings() async {
    final rows = await (await _db).query('app_settings');
    return {
      for (final row in rows)
        row['setting_key'] as String: row['setting_value'] as String,
    };
  }

  Future<void> saveSettings(Map<String, String> settings) async {
    final batch = (await _db).batch();
    for (final entry in settings.entries) {
      batch.insert(
        'app_settings',
        {'setting_key': entry.key, 'setting_value': entry.value},
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

  Future<void> close() async {
    if (_providedDatabase == null) {
      final database = await _database;
      await database?.close();
      _database = null;
    }
  }
}
