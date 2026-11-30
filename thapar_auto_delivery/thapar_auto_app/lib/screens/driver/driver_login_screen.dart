import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../services/api_service.dart';
import '../../state/app_state.dart';
import '../../widgets/primary_button.dart';
import 'driver_dashboard_screen.dart';

enum _Step { phone, otp, details }

const int _otpValiditySeconds = 59;

class DriverLoginScreen extends StatefulWidget {
  const DriverLoginScreen({super.key});

  @override
  State<DriverLoginScreen> createState() => _DriverLoginScreenState();
}

class _DriverLoginScreenState extends State<DriverLoginScreen> {
  final _api = ApiService();
  final _phoneController = TextEditingController();
  final _otpController = TextEditingController();
  final _nameController = TextEditingController();
  final _vehicleController = TextEditingController();
  int _capacity = 4;

  _Step _step = _Step.phone;
  bool _loading = false;
  String? _error;
  String? _verificationId;
  int? _resendToken;

  Timer? _countdownTimer;
  int _secondsRemaining = 0;
  bool get _codeExpired => _secondsRemaining <= 0;

  XFile? _qrImage;
  Uint8List? _qrImageBytes; // for cross-platform preview (works on web too)

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _phoneController.dispose();
    _otpController.dispose();
    _nameController.dispose();
    _vehicleController.dispose();
    super.dispose();
  }

  void _startCountdown() {
    _countdownTimer?.cancel();
    setState(() => _secondsRemaining = _otpValiditySeconds);
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {
        if (_secondsRemaining > 0) {
          _secondsRemaining--;
        } else {
          timer.cancel();
        }
      });
    });
  }

  // NOTE: Firebase phone auth requires a configured Firebase project
  // (google-services.json / GoogleService-Info.plist) — see README.md.
  // Sending real SMS also requires the Firebase project to be on the Blaze
  // (pay-as-you-go) billing plan; test phone numbers configured in the
  // Firebase console bypass this and work on the free Spark plan.
  Future<void> _sendOtp({bool isResend = false}) async {
    final phone = _phoneController.text.trim();
    if (phone.length < 10) {
      setState(() => _error = 'Enter a valid 10-digit phone number.');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await FirebaseAuth.instance.verifyPhoneNumber(
        phoneNumber: '+91$phone',
        forceResendingToken: isResend ? _resendToken : null,
        timeout: const Duration(seconds: _otpValiditySeconds),
        verificationCompleted: (PhoneAuthCredential credential) async {
          await FirebaseAuth.instance.signInWithCredential(credential);
          if (mounted) setState(() => _step = _Step.details);
        },
        verificationFailed: (FirebaseAuthException e) {
          if (mounted) setState(() => _error = 'OTP send failed: ${e.message}');
        },
        codeSent: (String verificationId, int? resendToken) {
          if (mounted) {
            setState(() {
              _verificationId = verificationId;
              _resendToken = resendToken;
              _otpController.clear();
              _step = _Step.otp;
            });
            _startCountdown();
          }
        },
        codeAutoRetrievalTimeout: (String verificationId) {
          _verificationId = verificationId;
        },
      );
    } catch (e) {
      setState(() => _error = 'Could not send OTP: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _verifyOtp() async {
    if (_verificationId == null) return;
    if (_codeExpired) {
      setState(() => _error = 'This code has expired. Tap "Resend OTP" to get a new one.');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final credential = PhoneAuthProvider.credential(
        verificationId: _verificationId!,
        smsCode: _otpController.text.trim(),
      );
      await FirebaseAuth.instance.signInWithCredential(credential);
      _countdownTimer?.cancel();
      if (mounted) setState(() => _step = _Step.details);
    } catch (e) {
      setState(() => _error = 'Invalid OTP, try again.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _pickQrImage() async {
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 85);
    if (picked == null) return;
    final bytes = await picked.readAsBytes();
    setState(() {
      _qrImage = picked;
      _qrImageBytes = bytes;
    });
  }

  Future<void> _completeRegistration() async {
    if (_nameController.text.trim().isEmpty) {
      setState(() => _error = 'Please enter your name.');
      return;
    }
    if (_qrImage == null) {
      setState(() => _error = 'Please upload your UPI QR code so students can pay you.');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await _api.registerDriver(
        name: _nameController.text.trim(),
        phone: _phoneController.text.trim(),
        capacity: _capacity,
        qrCodeImage: _qrImage!,
        vehicleNumber: _vehicleController.text.trim().isEmpty ? null : _vehicleController.text.trim(),
      );
      final driver = result['driver'] as Map<String, dynamic>;
      final autoId = result['auto_id'] as String;

      if (!mounted) return;
      await context.read<AppState>().loginDriver(
            driverId: driver['id'] as String,
            name: driver['name'] as String,
            phone: driver['phone'] as String,
            autoId: autoId,
          );

      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const DriverDashboardScreen()),
      );
    } catch (e) {
      setState(() => _error = 'Registration failed: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Driver Login')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Text(_error!, style: const TextStyle(color: Colors.red)),
                ),
              if (_step == _Step.phone) ..._phoneStep(),
              if (_step == _Step.otp) ..._otpStep(),
              if (_step == _Step.details) ..._detailsStep(),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _phoneStep() => [
        const Text('Enter your phone number', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500)),
        const SizedBox(height: 12),
        TextField(
          controller: _phoneController,
          keyboardType: TextInputType.phone,
          maxLength: 10,
          decoration: InputDecoration(
            prefixText: '+91 ',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
        const SizedBox(height: 12),
        PrimaryButton(label: 'Send OTP', loading: _loading, onPressed: () => _sendOtp()),
      ];

  List<Widget> _otpStep() => [
        Text('Enter the OTP sent to +91${_phoneController.text.trim()}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500)),
        const SizedBox(height: 12),
        TextField(
          controller: _otpController,
          keyboardType: TextInputType.number,
          maxLength: 6,
          decoration: InputDecoration(
            hintText: '6-digit code',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          _codeExpired ? 'Code expired.' : 'Code expires in ${_secondsRemaining}s',
          style: TextStyle(
            fontSize: 13,
            color: _codeExpired ? Colors.red : Colors.grey.shade600,
            fontWeight: _codeExpired ? FontWeight.w600 : FontWeight.normal,
          ),
        ),
        const SizedBox(height: 12),
        PrimaryButton(
          label: 'Verify OTP',
          loading: _loading,
          onPressed: _codeExpired ? null : _verifyOtp,
        ),
        const SizedBox(height: 8),
        if (_codeExpired)
          TextButton(
            onPressed: _loading ? null : () => _sendOtp(isResend: true),
            child: const Text('Resend OTP'),
          )
        else
          TextButton(
            onPressed: null,
            child: Text('Resend available in ${_secondsRemaining}s'),
          ),
      ];

  List<Widget> _detailsStep() => [
        const Text('A few details to finish setting up', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500)),
        const SizedBox(height: 12),
        TextField(
          controller: _nameController,
          decoration: InputDecoration(
            labelText: 'Full name',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _vehicleController,
          decoration: InputDecoration(
            labelText: 'Vehicle number (optional)',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
        const SizedBox(height: 12),
        const Text('Auto capacity', style: TextStyle(fontWeight: FontWeight.w500)),
        const SizedBox(height: 4),
        SegmentedButton<int>(
          segments: const [
            ButtonSegment(value: 4, label: Text('4-seater')),
            ButtonSegment(value: 5, label: Text('5-seater')),
            ButtonSegment(value: 7, label: Text('7-seater')),
          ],
          selected: {_capacity},
          onSelectionChanged: (s) => setState(() => _capacity = s.first),
        ),
        const SizedBox(height: 20),
        const Text('UPI QR code (required)', style: TextStyle(fontWeight: FontWeight.w500)),
        const Text(
          'Upload a screenshot of your existing PhonePe/GPay/Paytm QR code. Students will scan this to pay you.',
          style: TextStyle(fontSize: 12, color: Colors.grey),
        ),
        const SizedBox(height: 8),
        if (_qrImageBytes != null)
          Column(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.memory(_qrImageBytes!, height: 180, fit: BoxFit.contain),
              ),
              const SizedBox(height: 8),
              TextButton.icon(
                onPressed: _pickQrImage,
                icon: const Icon(Icons.refresh, size: 18),
                label: const Text('Choose a different image'),
              ),
            ],
          )
        else
          OutlinedButton.icon(
            onPressed: _pickQrImage,
            icon: const Icon(Icons.qr_code),
            label: const Text('Upload QR code image'),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
        const SizedBox(height: 20),
        PrimaryButton(label: 'Join Queue', icon: Icons.local_taxi, loading: _loading, onPressed: _completeRegistration),
      ];
}
