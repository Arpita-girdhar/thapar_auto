class BookingResult {
  final String bookingId;
  final String autoId;
  final String pickupId;
  final String dropId;
  final int seats;
  final int fare;
  final String paymentStatus;
  final bool pooled;

  BookingResult({
    required this.bookingId,
    required this.autoId,
    required this.pickupId,
    required this.dropId,
    required this.seats,
    required this.fare,
    required this.paymentStatus,
    required this.pooled,
  });

  factory BookingResult.fromJson(Map<String, dynamic> json) {
    final booking = json['booking'] as Map<String, dynamic>;
    return BookingResult(
      bookingId: booking['id'] as String,
      autoId: booking['auto_id'] as String,
      pickupId: booking['pickup_id'] as String,
      dropId: booking['drop_id'] as String,
      seats: booking['seats'] as int,
      fare: booking['fare'] as int,
      paymentStatus: booking['payment_status'] as String,
      pooled: json['pooled'] as bool,
    );
  }
}

class TripBooking {
  final String id;
  final String studentName;
  final String pickupId;
  final String dropId;
  final String pickupName;
  final String dropName;
  final int seats;
  final int fare;
  final String paymentStatus;

  TripBooking({
    required this.id,
    required this.studentName,
    required this.pickupId,
    required this.dropId,
    required this.pickupName,
    required this.dropName,
    required this.seats,
    required this.fare,
    required this.paymentStatus,
  });

  factory TripBooking.fromJson(Map<String, dynamic> json) => TripBooking(
        id: json['id'] as String,
        studentName: json['student_name'] as String,
        pickupId: json['pickup_id'] as String,
        dropId: json['drop_id'] as String,
        pickupName: (json['pickup_name'] ?? json['pickup_id']) as String,
        dropName: (json['drop_name'] ?? json['drop_id']) as String,
        seats: json['seats'] as int,
        fare: json['fare'] as int,
        paymentStatus: json['payment_status'] as String,
      );
}
