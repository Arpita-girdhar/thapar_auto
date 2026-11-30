import 'package:shared_preferences/shared_preferences.dart';

/// Persists just enough to restore a logged-in session on next app launch.
/// No passwords/tokens are stored here — auth itself is handled by
/// Firebase/Google Sign-In, which keep their own secure session.
class SessionService {
  static const _kRole = 'role'; // 'student' | 'driver'
  static const _kStudentId = 'student_id';
  static const _kStudentName = 'student_name';
  static const _kStudentEmail = 'student_email';
  static const _kDriverId = 'driver_id';
  static const _kDriverName = 'driver_name';
  static const _kDriverPhone = 'driver_phone';
  static const _kAutoId = 'auto_id';

  Future<void> saveStudent({required String id, required String name, required String email}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kRole, 'student');
    await prefs.setString(_kStudentId, id);
    await prefs.setString(_kStudentName, name);
    await prefs.setString(_kStudentEmail, email);
  }

  Future<void> saveDriver({
    required String driverId,
    required String name,
    required String phone,
    required String autoId,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kRole, 'driver');
    await prefs.setString(_kDriverId, driverId);
    await prefs.setString(_kDriverName, name);
    await prefs.setString(_kDriverPhone, phone);
    await prefs.setString(_kAutoId, autoId);
  }

  Future<Map<String, String>?> loadSession() async {
    final prefs = await SharedPreferences.getInstance();
    final role = prefs.getString(_kRole);
    if (role == 'student') {
      final id = prefs.getString(_kStudentId);
      final name = prefs.getString(_kStudentName);
      final email = prefs.getString(_kStudentEmail);
      if (id == null || name == null || email == null) return null;
      return {'role': 'student', 'id': id, 'name': name, 'email': email};
    }
    if (role == 'driver') {
      final id = prefs.getString(_kDriverId);
      final name = prefs.getString(_kDriverName);
      final phone = prefs.getString(_kDriverPhone);
      final autoId = prefs.getString(_kAutoId);
      if (id == null || name == null || phone == null || autoId == null) return null;
      return {'role': 'driver', 'id': id, 'name': name, 'phone': phone, 'autoId': autoId};
    }
    return null;
  }

  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  }
}
