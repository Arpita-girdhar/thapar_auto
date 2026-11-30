import 'package:flutter/foundation.dart';
import '../services/session_service.dart';
import '../services/google_auth_service.dart';
 
enum UserRole { none, student, driver }
 
class AppState extends ChangeNotifier {
  final SessionService _session = SessionService();
 
  UserRole role = UserRole.none;
 
  // Student
  String? studentId;
  String? studentName;
  String? studentEmail;
 
  // Driver
  String? driverId;
  String? driverName;
  String? driverPhone;
  String? autoId;
 
  bool restoring = true;
 
  AppState() {
    _restore();
  }
 
  Future<void> _restore() async {
    final data = await _session.loadSession();
    if (data != null) {
      if (data['role'] == 'student') {
        role = UserRole.student;
        studentId = data['id'];
        studentName = data['name'];
        studentEmail = data['email'];
      } else if (data['role'] == 'driver') {
        role = UserRole.driver;
        driverId = data['id'];
        driverName = data['name'];
        driverPhone = data['phone'];
        autoId = data['autoId'];
      }
    }
    restoring = false;
    notifyListeners();
  }
 
  Future<void> loginStudent({required String id, required String name, required String email}) async {
    role = UserRole.student;
    studentId = id;
    studentName = name;
    studentEmail = email;
    await _session.saveStudent(id: id, name: name, email: email);
    notifyListeners();
  }
 
  Future<void> loginDriver({
    required String driverId,
    required String name,
    required String phone,
    required String autoId,
  }) async {
    role = UserRole.driver;
    this.driverId = driverId;
    driverName = name;
    driverPhone = phone;
    this.autoId = autoId;
    await _session.saveDriver(driverId: driverId, name: name, phone: phone, autoId: autoId);
    notifyListeners();
  }
 
  Future<void> logout() async {
    // Sign out of Google too (not just local session), so the next sign-in
    // shows the account picker instead of silently reusing this account.
    // Harmless no-op if the current session is a driver (phone auth), since
    // GoogleAuthService.signOut() just clears Google's cached account state.
    if (role == UserRole.student) {
      await GoogleAuthService.instance.signOut();
    }
 
    role = UserRole.none;
    studentId = null;
    studentName = null;
    studentEmail = null;
    driverId = null;
    driverName = null;
    driverPhone = null;
    autoId = null;
    await _session.clear();
    notifyListeners();
  }
}