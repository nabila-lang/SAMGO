
import 'package:flutter/material.dart';

import '../database/db_helper.dart';
import '../database/session_manager.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _cekSesiLogin();
  }

  Future<void> _cekSesiLogin() async {
    // Menampilkan Splash Screen selama 3 detik
    await Future.delayed(const Duration(seconds: 3));

    if (!mounted) return;

    final userId = await SessionManager.getUserId();

    if (!mounted) return;

    if (userId != null) {
      final user = await DBHelper.instance.getUserById(userId);

      if (!mounted) return;

      if (user != null) {
        Navigator.pushReplacementNamed(context, '/home');
        return;
      }

      // Jika ID session tidak ditemukan di database
      await SessionManager.clearSession();
    }

    if (!mounted) return;

    Navigator.pushReplacementNamed(context, '/login');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFFFFF),
      body: Stack(
        children: [
          // Konten tengah: Logo dan slogan
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Image.asset(
                  'images/Logo Samgo.jpg',
                  width: 165,
                  height: 165,
                  fit: BoxFit.contain,
                ),
                const SizedBox(height: 16),

                const Text(
                  'SAMGO',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: Color.fromARGB(255, 85, 89, 87),
                    letterSpacing: 1.5,
                  ),
                ),
                const SizedBox(height: 8),

                const Text(
                  'Sampah dikelola, lingkungan terjaga.',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.normal,
                    color: Color(0xFF252525),
                  ),
                ),
              ],
            ),
          ),

          // Ilustrasi bagian bawah
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: SizedBox(
              height: 200,
              child: Image.asset(
                'images/Splashscreen.jpg',
                fit: BoxFit.fitWidth,
                alignment: Alignment.topCenter,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
