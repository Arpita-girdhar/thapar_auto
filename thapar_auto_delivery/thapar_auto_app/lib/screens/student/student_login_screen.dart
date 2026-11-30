import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/api_config.dart';
import '../../services/api_service.dart';
import '../../services/google_auth_service.dart';
import '../../state/app_state.dart';
import '../../widgets/primary_button.dart';
import 'student_home_screen.dart';
 
class StudentLoginScreen extends StatefulWidget {
  const StudentLoginScreen({super.key});
 
  @override
  State<StudentLoginScreen> createState() => _StudentLoginScreenState();
}
 
class _StudentLoginScreenState extends State<StudentLoginScreen> {
  final _api = ApiService();
  bool _loading = false;
  String? _error;
 
  // NOTE ON SECURITY: google_sign_in gets us the signed-in user's email on the
  // device. It does NOT, by itself, prove that email to the backend — a
  // production build must send the Google ID token to the server and verify
  // it there (e.g. with the googleapis / google-auth-library package) before
  // trusting the email. The current prototype backend just trusts whatever
  // email the client sends. Treat this domain check as a UX convenience, not
  // a security boundary, until server-side verification is added.
  Future<void> _signIn() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final googleSignIn = GoogleAuthService.instance.googleSignIn;
      final account = await googleSignIn.signIn();
      if (account == null) {
        setState(() => _loading = false);
        return; // user cancelled
      }
 
      final email = account.email;
      if (!email.endsWith(ApiConfig.thaparEmailDomain)) {
        await googleSignIn.signOut();
        setState(() {
          _error = 'Please sign in with your @thapar.edu account.';
          _loading = false;
        });
        return;
      }
 
      final result = await _api.registerStudent(name: account.displayName ?? 'Student', email: email);
 
      if (!mounted) return;
      await context.read<AppState>().loginStudent(
            id: result['id'] as String,
            name: result['name'] as String,
            email: result['email'] as String,
          );
 
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const StudentHomeScreen()),
      );
    } catch (e) {
      setState(() => _error = 'Sign-in failed: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }
 
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Student Login')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primaryContainer,
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.school, size: 56, color: Theme.of(context).colorScheme.primary),
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'Welcome back',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            const Text(
              'Sign in with your @thapar.edu account to book a seat.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 15, color: Colors.grey),
            ),
            const SizedBox(height: 32),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Text(_error!, style: const TextStyle(color: Colors.red), textAlign: TextAlign.center),
              ),
            PrimaryButton(
              label: 'Sign in with Google',
              icon: Icons.login,
              loading: _loading,
              onPressed: _signIn,
            ),
          ],
        ),
      ),
    );
  }
}
