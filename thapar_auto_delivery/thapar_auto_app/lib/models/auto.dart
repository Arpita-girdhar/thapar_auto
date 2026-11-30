class AutoInfo {
  final String id;
  final String driverId;
  final int capacity;
  final String status; // idle | enroute | completed
  final int seatsBooked;
  final String? direction;

  AutoInfo({
    required this.id,
    required this.driverId,
    required this.capacity,
    required this.status,
    required this.seatsBooked,
    this.direction,
  });

  int get seatsAvailable => capacity - seatsBooked;

  factory AutoInfo.fromJson(Map<String, dynamic> json) => AutoInfo(
        id: json['id'] as String,
        driverId: json['driver_id'] as String,
        capacity: json['capacity'] as int,
        status: json['status'] as String,
        seatsBooked: json['seats_booked'] as int,
        direction: json['direction'] as String?,
      );
}

/// A single row returned by GET /availability -> poolable_autos
class PoolableAuto {
  final String autoId;
  final int capacity;
  final int seatsAvailable;

  PoolableAuto({required this.autoId, required this.capacity, required this.seatsAvailable});

  factory PoolableAuto.fromJson(Map<String, dynamic> json) => PoolableAuto(
        autoId: json['auto_id'] as String,
        capacity: json['capacity'] as int,
        seatsAvailable: json['seats_available'] as int,
      );
}

class AvailabilityResult {
  final String direction;
  final List<PoolableAuto> poolableAutos;
  final int idleAutosAvailable;

  AvailabilityResult({
    required this.direction,
    required this.poolableAutos,
    required this.idleAutosAvailable,
  });

  bool get hasAnyAuto => poolableAutos.isNotEmpty || idleAutosAvailable > 0;

  factory AvailabilityResult.fromJson(Map<String, dynamic> json) => AvailabilityResult(
        direction: json['direction'] as String,
        poolableAutos: (json['poolable_autos'] as List)
            .map((e) => PoolableAuto.fromJson(e as Map<String, dynamic>))
            .toList(),
        idleAutosAvailable: json['idle_autos_available'] as int,
      );
}
