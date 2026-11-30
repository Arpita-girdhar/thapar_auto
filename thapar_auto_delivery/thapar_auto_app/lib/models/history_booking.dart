/// One past (or in-progress) booking shown on the student's History screen.
/// Returned by GET /students/:id/bookings.
class HistoryBooking {
  final String id;
  final String pickupId;
  final String dropId;
  final String pickupName;
  final String dropName;
  final int seats;
  final int fare;
  final String paymentStatus; // PAID | PENDING
  final DateTime createdAt;
  final String? driverName;
  final String? vehicleNumber;

  HistoryBooking({
    required this.id,
    required this.pickupId,
    required this.dropId,
    required this.pickupName,
    required this.dropName,
    required this.seats,
    required this.fare,
    required this.paymentStatus,
    required this.createdAt,
    this.driverName,
    this.vehicleNumber,
  });

  bool get isPaid => paymentStatus == 'PAID';
  String get shortId => id.length >= 8 ? id.substring(0, 8).toUpperCase() : id;

  factory HistoryBooking.fromJson(Map<String, dynamic> json) => HistoryBooking(
        id: json['id'] as String,
        pickupId: json['pickup_id'] as String,
        dropId: json['drop_id'] as String,
        pickupName: (json['pickup_name'] ?? json['pickup_id']) as String,
        dropName: (json['drop_name'] ?? json['drop_id']) as String,
        seats: json['seats'] as int,
        fare: json['fare'] as int,
        paymentStatus: json['payment_status'] as String,
        createdAt: DateTime.fromMillisecondsSinceEpoch(json['created_at'] as int),
        driverName: json['driver_name'] as String?,
        vehicleNumber: json['vehicle_number'] as String?,
      );
}

/// Returned from the History screen when the student taps "Book again",
/// so the Home screen can pre-fill the same route.
class RebookRequest {
  final String pickupId;
  final String dropId;
  final int seats;
  const RebookRequest({required this.pickupId, required this.dropId, required this.seats});
}
