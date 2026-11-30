class DriverInfo {
  final String id;
  final String name;
  final String phone;
  final int capacity;
  final String? vehicleNumber;
  final String? qrCodeUrl;

  DriverInfo({
    required this.id,
    required this.name,
    required this.phone,
    required this.capacity,
    this.vehicleNumber,
    this.qrCodeUrl,
  });

  factory DriverInfo.fromJson(Map<String, dynamic> json) => DriverInfo(
        id: json['id'] as String,
        name: json['name'] as String,
        phone: json['phone'] as String,
        capacity: json['capacity'] as int,
        vehicleNumber: json['vehicle_number'] as String?,
        qrCodeUrl: json['qr_code_url'] as String?,
      );
}
