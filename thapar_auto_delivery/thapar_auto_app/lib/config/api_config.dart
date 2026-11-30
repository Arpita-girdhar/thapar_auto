import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;

/// Base URL of the Node/Express backend (server.js).
///
/// - Android emulator -> host machine's localhost is 10.0.2.2
/// - iOS simulator     -> localhost works directly
/// - Physical phone     -> use your laptop's LAN IP, e.g. http://192.168.1.42:3000
///   (phone and laptop must be on the same Wi-Fi network)
/// - Deployed backend   -> replace with your real HTTPS URL, e.g. https://api.yourapp.com
class ApiConfig {
  static String get baseUrl {
    if (kIsWeb) return 'http://localhost:3000';
    if (Platform.isAndroid) return 'http://10.0.2.2:3000';
    return 'http://localhost:3000';
  }

  // TODO: once you deploy the backend, hardcode the production URL here and
  // remove the emulator-specific branches above.
  // static String get baseUrl => 'https://api.yourapp.com';

  static const String thaparEmailDomain = '@thapar.edu';
  static const int minAdvanceBookingMinutes = 10;
  static const int farePerSeat = 10; // ₹ — must match backend FARE_PER_SEAT
}
