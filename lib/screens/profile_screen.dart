import 'dart:io';

import 'package:flutter/material.dart';

import '../database/db_helper.dart';
import '../database/session_manager.dart';
import '../models/user_model.dart';

import 'account_info_screen.dart';
import 'about_samgo_screen.dart';

const Color _hijau = Color(0xFF16834A);
const Color _hijauMuda = Color(0xFFDDF3E3);
const Color _abuMuda = Color(0xFFF3F5F3);
const Color _teks = Color(0xFF252525);

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  UserModel? _user;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadUser();
  }

  Future<void> _loadUser() async {
    try {
      final userId = await SessionManager.getUserId();

      if (userId == null) {
        if (!mounted) return;

        Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
        return;
      }

      final user = await DBHelper.instance.getUserById(userId);

      if (!mounted) return;

      if (user == null) {
        await SessionManager.clearSession();

        if (!mounted) return;

        Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
        return;
      }

      setState(() {
        _user = user;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Gagal memuat profil: $e');

      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gagal mengambil data profil')),
      );
    }
  }

  Future<void> _konfirmasiLogout() async {
    final konfirmasi = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Keluar',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        content: const Text(
          'Yakin ingin keluar dari aplikasi?',
          style: TextStyle(fontSize: 14),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal', style: TextStyle(color: Colors.grey)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Keluar', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (konfirmasi != true || !mounted) return;

    await SessionManager.clearSession();

    if (!mounted) return;

    Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
  }

  Future<void> _bukaInformasiAkun() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const AccountInfoScreen()),
    );

    if (!mounted) return;

    await _loadUser();
  }

  Widget _menu(IconData ikon, String teks, VoidCallback onTap) {
    return ListTile(
      onTap: onTap,
      leading: Icon(ikon, color: _hijau),
      title: Text(teks, style: const TextStyle(fontSize: 14, color: _teks)),
      trailing: const Icon(Icons.chevron_right, color: Colors.grey),
    );
  }

  Widget _fotoProfil() {
    final path = _user?.fotoProfil;

    if (path != null && path.isNotEmpty && File(path).existsSync()) {
      return CircleAvatar(
        radius: 48,
        backgroundColor: _hijauMuda,
        backgroundImage: FileImage(File(path)),
      );
    }

    return const CircleAvatar(
      radius: 48,
      backgroundColor: _hijauMuda,
      child: Icon(Icons.person, size: 56, color: _hijau),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        automaticallyImplyLeading: false,
        title: const Text(
          'Profil',
          style: TextStyle(
            color: _teks,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: _hijau))
          : _user == null
          ? const Center(child: Text('Data pengguna tidak ditemukan'))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  const SizedBox(height: 8),

                  _fotoProfil(),

                  const SizedBox(height: 12),

                  Text(
                    _user!.nama,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: _teks,
                    ),
                  ),

                  Text(
                    _user!.email,
                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                  ),

                  const SizedBox(height: 24),

                  Container(
                    decoration: BoxDecoration(
                      color: _abuMuda,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      children: [
                        _menu(
                          Icons.person_outline,
                          'Informasi Akun',
                          _bukaInformasiAkun,
                        ),

                        const Divider(height: 1, indent: 16, endIndent: 16),

                        _menu(Icons.info_outline, 'Tentang SAMGO', () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const AboutSamgoScreen(),
                            ),
                          );
                        }),

                        const Divider(height: 1, indent: 16, endIndent: 16),

                        _menu(Icons.help_outline, 'Pusat Bantuan', () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Halaman Pusat Bantuan belum dihubungkan',
                              ),
                            ),
                          );
                        }),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: OutlinedButton(
                      onPressed: _konfirmasiLogout,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.red,
                        side: const BorderSide(color: Colors.red, width: 1.5),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        'Logout',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: 2,
        selectedItemColor: _hijau,
        unselectedItemColor: Colors.grey,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Beranda'),
          BottomNavigationBarItem(icon: Icon(Icons.history), label: 'Riwayat'),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            label: 'Profil',
          ),
        ],
        onTap: (index) {
          if (index == 0) {
            Navigator.pushNamedAndRemoveUntil(
              context,
              '/home',
              (route) => false,
            );
          } else if (index == 1) {
            Navigator.pushReplacementNamed(context, '/history');
          }
        },
      ),
    );
  }
}
