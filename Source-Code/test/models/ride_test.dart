import 'package:cycle_track/models/ride.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Ride average speed', () {
    test('calculates distance divided by elapsed hours', () {
      final ride = Ride(
        distanceKm: 30,
        durationMinutes: 90,
        notes: '',
        date: DateTime.utc(2026, 12, 1),
      );

      expect(ride.averageSpeedKmh, 20);
    });
  });

  group('Ride validation', () {
    test('accepts a positive decimal distance', () {
      expect(RideValidation.distance('12.5'), isNull);
    });

    test('rejects empty, non-finite, zero, and negative distances', () {
      expect(RideValidation.distance(''), isNotNull);
      expect(RideValidation.distance('NaN'), isNotNull);
      expect(RideValidation.distance('0'), isNotNull);
      expect(RideValidation.distance('-2'), isNotNull);
    });

    test('requires a positive duration and minute values from 0 to 59', () {
      expect(RideValidation.duration('0', '0'), isNotNull);
      expect(RideValidation.duration('1', '0'), isNull);
      expect(RideValidation.minutes('60'), isNotNull);
      expect(RideValidation.minutes('-1'), isNotNull);
      expect(RideValidation.hours('-1'), isNotNull);
    });

    test('requires a non-empty route note', () {
      expect(RideValidation.notes('  '), isNotNull);
      expect(RideValidation.notes('Lakeside loop'), isNull);
    });
  });
}
