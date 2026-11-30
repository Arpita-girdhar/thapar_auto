import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'firebase_options.dart';
import 'state/app_state.dart';
import 'screens/role_select_screen.dart';
import 'screens/student/student_home_screen.dart';
import 'screens/driver/driver_dashboard_screen.dart';
 
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
 
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
 
  runApp(const ThaparAutoApp());
}
 
class ThaparAutoApp extends StatelessWidget {
  const ThaparAutoApp({super.key});
 
  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => AppState(),
      child: MaterialApp(
        title: 'Thapar Auto',
        debugShowCheckedModeBanner: false,
        theme: _buildTheme(),
        home: const _Root(),
      ),
    );
  }
}
 
ThemeData _buildTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: Colors.deepPurple);
  return ThemeData(
    colorScheme: scheme,
    useMaterial3: true,
    scaffoldBackgroundColor: const Color(0xFFF7F6FB),
    appBarTheme: const AppBarTheme(
      centerTitle: false,
      backgroundColor: Color(0xFFF7F6FB),
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      titleTextStyle: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Colors.black87),
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: Colors.grey.shade200),
      ),
    ),
    chipTheme: ChipThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    ),
  );
}

/// Restores a saved session (student or driver) on launch, otherwise shows
/// the role picker.
class _Root extends StatelessWidget {
  const _Root();
 
  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    if (appState.restoring) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    switch (appState.role) {
      case UserRole.student:
        return const StudentHomeScreen();
      case UserRole.driver:
        return const DriverDashboardScreen();
      case UserRole.none:
        return const RoleSelectScreen();
    }
  }
}
 