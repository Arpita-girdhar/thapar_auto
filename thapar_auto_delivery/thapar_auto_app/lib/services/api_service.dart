import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import '../config/api_config.dart';
import '../models/location.dart';
import '../models/auto.dart';
import '../models/booking.dart';
import '../models/history_booking.dart';
import '../models/driver.dart';

class ApiException implements Exception {
  final String message;
  ApiException(this.message);
  @override
  String toString() => message;
}

class ApiService {
  final String _base = ApiConfig.baseUrl;
  Map<String, String> get _headers => {'Content-Type': 'application/json'};

  Map<String, dynamic> _decode(http.Response res) {
    final body = res.body.isEmpty ? <String, dynamic>{} : jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode >= 400) {
      throw ApiException(body['error']?.toString() ?? 'Request failed (${res.statusCode})');
    }
    return body;
  }

  // --- Locations ---

  Future<List<CampusLocation>> getLocations() async {
    final res = await http.get(Uri.parse('$_base/locations'));
    if (res.statusCode >= 400) throw ApiException('Could not load campus stops');
    final list = jsonDecode(res.body) as List;
    return list.map((e) => CampusLocation.fromJson(e as Map<String, dynamic>)).toList();
  }

  // --- Students ---

  /// Registers a student the first time they sign in. If the backend later adds a
  /// "get or create" lookup by email this can be simplified; for now we just
  /// re-register on every login (fine for the prototype backend).
  Future<Map<String, dynamic>> registerStudent({required String name, required String email}) async {
    final res = await http.post(
      Uri.parse('$_base/students'),
      headers: _headers,
      body: jsonEncode({'name': name, 'email': email}),
    );
    return _decode(res);
  }

  Future<List<TripBooking>> getStudentBookings(String studentId) async {
    final res = await http.get(Uri.parse('$_base/students/$studentId/bookings'));
    if (res.statusCode >= 400) throw ApiException('Could not load your bookings');
    final list = jsonDecode(res.body) as List;
    return list.map((e) => TripBooking.fromJson(e as Map<String, dynamic>)).toList();
  }

  /// Full ride history for the History screen (newest first), including
  /// stop names and driver details.
  Future<List<HistoryBooking>> getStudentHistory(String studentId) async {
    final res = await http.get(Uri.parse('$_base/students/$studentId/bookings'));
    if (res.statusCode >= 400) throw ApiException('Could not load your ride history');
    final list = jsonDecode(res.body) as List;
    return list.map((e) => HistoryBooking.fromJson(e as Map<String, dynamic>)).toList();
  }

  // --- Drivers ---

  /// Registers a driver, uploading their UPI QR code image as multipart form data.
  /// Uses XFile (from image_picker) so this works on both web and mobile —
  /// web can't reliably use dart:io File, but XFile.readAsBytes() works everywhere.
  Future<Map<String, dynamic>> registerDriver({
    required String name,
    required String phone,
    required int capacity,
    required XFile qrCodeImage,
    String? vehicleNumber,
  }) async {
    final uri = Uri.parse('$_base/drivers');
    final request = http.MultipartRequest('POST', uri)
      ..fields['name'] = name
      ..fields['phone'] = phone
      ..fields['capacity'] = '$capacity';

    if (vehicleNumber != null) {
      request.fields['vehicle_number'] = vehicleNumber;
    }

    final bytes = await qrCodeImage.readAsBytes();
    request.files.add(
      http.MultipartFile.fromBytes('qr_code', bytes, filename: qrCodeImage.name),
    );

    final streamedResponse = await request.send();
    final res = await http.Response.fromStream(streamedResponse);
    return _decode(res);
  }

  Future<DriverInfo> getDriver(String driverId) async {
    final res = await http.get(Uri.parse('$_base/drivers/$driverId'));
    final body = _decode(res);
    return DriverInfo.fromJson(body);
  }

  // --- Availability / booking ---

  Future<AvailabilityResult> getAvailability({
    required String pickupId,
    required String dropId,
    required int seats,
  }) async {
    final uri = Uri.parse('$_base/availability').replace(queryParameters: {
      'pickup_id': pickupId,
      'drop_id': dropId,
      'seats': '$seats',
    });
    final res = await http.get(uri);
    final body = _decode(res);
    return AvailabilityResult.fromJson(body);
  }

  Future<BookingResult> requestBooking({
    required String studentId,
    required String pickupId,
    required String dropId,
    required int seats,
  }) async {
    final res = await http.post(
      Uri.parse('$_base/bookings'),
      headers: _headers,
      body: jsonEncode({
        'student_id': studentId,
        'pickup_id': pickupId,
        'drop_id': dropId,
        'seats': seats,
      }),
    );
    final body = _decode(res);
    return BookingResult.fromJson(body);
  }

  /// Confirms payment for a booking. In production this call is replaced by your
  /// payment gateway SDK (Razorpay/Cashfree) completing the transaction and the
  /// gateway's webhook hitting the backend — the app itself should not be the
  /// thing that marks a payment "PAID". See README "Payments" section.
  Future<void> confirmPayment(String bookingId) async {
    final res = await http.post(Uri.parse('$_base/bookings/$bookingId/pay'));
    _decode(res);
  }

  // --- Driver-side auto info ---

  Future<AutoInfo> getAuto(String autoId) async {
    final res = await http.get(Uri.parse('$_base/autos/$autoId'));
    final body = _decode(res);
    return AutoInfo.fromJson(body);
  }

  Future<List<TripBooking>> getAutoBookings(String autoId) async {
    final res = await http.get(Uri.parse('$_base/autos/$autoId/bookings'));
    if (res.statusCode >= 400) throw ApiException('Could not load trip manifest');
    final list = jsonDecode(res.body) as List;
    return list.map((e) => TripBooking.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<int?> getQueuePosition(String autoId) async {
    final res = await http.get(Uri.parse('$_base/autos/$autoId/queue-position'));
    final body = _decode(res);
    return body['position'] as int?;
  }

  Future<AutoInfo> completeTrip(String autoId) async {
    final res = await http.post(Uri.parse('$_base/autos/$autoId/complete-trip'));
    final body = _decode(res);
    return AutoInfo.fromJson(body);
  }
}
 
