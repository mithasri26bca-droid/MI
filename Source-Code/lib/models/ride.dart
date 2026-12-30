class Ride {
  const Ride({
    this.id,
    required this.distanceKm,
    required this.durationMinutes,
    required this.notes,
    required this.date,
  });

  final int? id;
  final double distanceKm;
  final int durationMinutes;
  final String notes;
  final DateTime date;

  double get averageSpeedKmh => distanceKm / (durationMinutes / 60);

  String get formattedDuration {
    final hours = durationMinutes ~/ 60;
    final minutes = durationMinutes % 60;
    if (hours == 0) return '$minutes min';
    if (minutes == 0) return '$hours hr';
    return '$hours hr $minutes min';
  }

  Map<String, Object?> toMap() => {
        'distance_km': distanceKm,
        'duration_minutes': durationMinutes,
        'notes': notes,
        'ride_date': date.toIso8601String(),
        'average_speed_kmh': averageSpeedKmh,
      };

  factory Ride.fromMap(Map<String, Object?> map) => Ride(
        id: map['id'] as int?,
        distanceKm: (map['distance_km'] as num).toDouble(),
        durationMinutes: map['duration_minutes'] as int,
        notes: map['notes'] as String,
        date: DateTime.parse(map['ride_date'] as String),
      );
}

class RideValidation {
  const RideValidation._();

  static String? distance(String? value) {
    final distance = double.tryParse(value?.trim() ?? '');
    if (distance == null || !distance.isFinite) {
      return 'Enter a valid distance.';
    }
    if (distance <= 0) return 'Distance must be greater than zero.';
    return null;
  }

  static String? hours(String? value) {
    final hours = int.tryParse(value?.trim() ?? '');
    if (hours == null) return 'Enter hours (use 0 if none).';
    if (hours < 0) return 'Hours cannot be negative.';
    return null;
  }

  static String? minutes(String? value) {
    final minutes = int.tryParse(value?.trim() ?? '');
    if (minutes == null) return 'Enter minutes (use 0 if none).';
    if (minutes < 0 || minutes > 59) {
      return 'Minutes must be between 0 and 59.';
    }
    return null;
  }

  static String? notes(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Add a short note about your route.';
    }
    return null;
  }

  static String? duration(String? hoursValue, String? minutesValue) {
    final hours = int.tryParse(hoursValue?.trim() ?? '');
    final minutes = int.tryParse(minutesValue?.trim() ?? '');
    if (hours == null || hours < 0 || minutes == null || minutes < 0 ||
        minutes > 59) {
      return 'Enter a valid duration.';
    }
    if (hours * 60 + minutes <= 0) {
      return 'Duration must be greater than zero.';
    }
    return null;
  }
}
