import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:local_auth/local_auth.dart';
import 'package:my_first_app/main_navigation_screen.dart';

class LockScreen extends StatefulWidget {
  const LockScreen({super.key});

  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> {
  final LocalAuthentication auth = LocalAuthentication();
  bool _isAuthenticated = false;
  bool _isBiometricEnabled = false;

  @override
  void initState() {
    super.initState();
    _isBiometricEnabled = Hive.box(
      'settings_box',
    ).get('isBiometricEnabled', defaultValue: false);
    if (_isBiometricEnabled) {
      _authenticate();
    } else {
      _isAuthenticated = true; // Bỏ qua khóa nếu chưa bật
    }
  }

  Future<void> _authenticate() async {
    try {
      final bool didAuthenticate = await auth.authenticate(
        localizedReason: 'Vui lòng xác thực để mở Sổ thu chi',
        options: const AuthenticationOptions(
          stickyAuth: true,
          biometricOnly: false,
        ),
      );
      if (mounted) {
        setState(() => _isAuthenticated = didAuthenticate);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isAuthenticated = true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isAuthenticated) {
      return const MainNavigationScreen();
    }

    return Scaffold(
      backgroundColor: Colors.teal.shade700,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.lock_outline, size: 100, color: Colors.white),
            const SizedBox(height: 20),
            const Text(
              'Ứng dụng đã bị khóa',
              style: TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 30),
            ElevatedButton.icon(
              onPressed: _authenticate,
              icon: const Icon(Icons.fingerprint, color: Colors.teal),
              label: const Text(
                'Mở khóa ngay',
                style: TextStyle(color: Colors.teal, fontSize: 16),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
