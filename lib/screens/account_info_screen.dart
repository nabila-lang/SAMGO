import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

import '../database/db_helper.dart';
import '../database/session_manager.dart';
import '../models/user_model.dart';

import 'change_email_screen.dart';
import 'change_password_screen.dart';
import 'change_phone_screen.dart';
import 'samgo_page.dart';
import 'webcam.dart';

/// Halaman Informasi Akun.
class AccountInfoScreen extends StatefulWidget {
  const AccountInfoScreen({super.key});

  @override
  State<AccountInfoScreen> createState() => _AccountInfoScreenState();
}

class _AccountInfoScreenState extends State<AccountInfoScreen> {
  UserModel? _user;
  bool _isLoading = true;
  bool _isSavingPhoto = false;

  @override
  void initState() {
    super.initState();
    _muatDataAkun();
  }

  /// Mengambil data pengguna dari database.
  Future<void> _muatDataAkun() async {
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
      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memuat informasi akun: $e')),
      );
    }
  }

  /// Memilih sumber foto profil.
  Future<void> _pilihSumberFoto() async {
    final pilihan = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Ubah Foto Profil',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: SamgoColors.darkGreen,
                ),
              ),
              const SizedBox(height: 12),
              _SumberTile(
                icon: Icons.camera_alt,
                title: 'Ambil dari Kamera',
                onTap: () => Navigator.pop(ctx, 'kamera'),
              ),
              _SumberTile(
                icon: Icons.photo_library,
                title: 'Pilih dari Galeri',
                onTap: () => Navigator.pop(ctx, 'galeri'),
              ),
            ],
          ),
        ),
      ),
    );

    if (!mounted || pilihan == null) return;

    XFile? hasil;

    if (pilihan == 'kamera') {
      hasil = await Navigator.push<XFile>(
        context,
        MaterialPageRoute(builder: (_) => const WebcamPage()),
      );

      if (!mounted) return;
    } else {
      hasil = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1024,
        imageQuality: 85,
      );

      if (!mounted) return;
    }

    if (hasil == null) return;

    await _simpanFoto(hasil);
  }

  /// Menyimpan foto ke penyimpanan internal dan path ke SQLite.
  Future<void> _simpanFoto(XFile foto) async {
    if (_user == null || _user!.id == null) return;

    setState(() {
      _isSavingPhoto = true;
    });

    try {
      final direktori = await getApplicationDocumentsDirectory();

      final ekstensi = foto.name.contains('.')
          ? foto.name.split('.').last
          : 'jpg';

      final namaFile =
          'profil_${_user!.id}_${DateTime.now().microsecondsSinceEpoch}.$ekstensi';

      final pathFoto = '${direktori.path}/$namaFile';

      await File(foto.path).copy(pathFoto);

      final userLama = _user!;

      final userBaru = UserModel(
        id: userLama.id,
        nama: userLama.nama,
        email: userLama.email,
        noHp: userLama.noHp,
        passwordHash: userLama.passwordHash,
        passwordSalt: userLama.passwordSalt,
        fotoProfil: pathFoto,
      );

      await DBHelper.instance.updateUser(userBaru);

      if (!mounted) return;

      setState(() {
        _user = userBaru;
        _isSavingPhoto = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Foto profil berhasil disimpan.')),
      );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isSavingPhoto = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menyimpan foto profil: $e')),
      );
    }
  }

  /// Membuka halaman perubahan akun lalu memuat ulang data.
  Future<void> _bukaHalaman(Widget halaman) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => halaman));

    if (!mounted) return;

    await _muatDataAkun();
  }

  @override
  Widget build(BuildContext context) {
    return SamgoPage(
      title: 'Informasi Akun',
      child: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: SamgoColors.green),
            )
          : _user == null
          ? const Center(child: Text('Data akun tidak ditemukan.'))
          : SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              child: Column(
                children: [
                  _buildProfileCard(),
                  const SizedBox(height: 16),
                  _MenuItem(
                    icon: Icons.email,
                    title: 'Ubah Email',
                    onTap: () => _bukaHalaman(const ChangeEmailScreen()),
                  ),
                  _MenuItem(
                    icon: Icons.call,
                    title: 'Ubah Nomor HP',
                    onTap: () => _bukaHalaman(const ChangePhoneScreen()),
                  ),
                  _MenuItem(
                    icon: Icons.lock,
                    title: 'Ubah Password',
                    onTap: () => _bukaHalaman(const ChangePasswordScreen()),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildProfileCard() {
    final user = _user!;
    final pathFoto = user.fotoProfil;

    final fotoTersedia =
        pathFoto != null && pathFoto.isNotEmpty && File(pathFoto).existsSync();

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: samgoCardDecoration(radius: 24),
      child: Row(
        children: [
          GestureDetector(
            onTap: _isSavingPhoto ? null : _pilihSumberFoto,
            child: Stack(
              children: [
                CircleAvatar(
                  radius: 44,
                  backgroundColor: SamgoColors.lightGreen,
                  backgroundImage: fotoTersedia
                      ? FileImage(File(pathFoto))
                      : null,
                  child: !fotoTersedia
                      ? const Icon(
                          Icons.person,
                          size: 52,
                          color: SamgoColors.green,
                        )
                      : null,
                ),
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: SamgoColors.green,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                    child: _isSavingPhoto
                        ? const Padding(
                            padding: EdgeInsets.all(7),
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(
                            Icons.camera_alt,
                            size: 15,
                            color: Colors.white,
                          ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user.nama,
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: SamgoColors.textDark,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  user.email,
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 14,
                    color: SamgoColors.textGrey,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(
                      Icons.call,
                      size: 15,
                      color: SamgoColors.textGrey,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        user.noHp?.isNotEmpty == true
                            ? user.noHp!
                            : 'Nomor HP belum diisi',
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 14,
                          color: SamgoColors.textGrey,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SumberTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;

  const _SumberTile({
    required this.icon,
    required this.title,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      leading: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: SamgoColors.lightGreen,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: SamgoColors.green),
      ),
      title: Text(
        title,
        style: const TextStyle(
          fontFamily: 'Poppins',
          fontSize: 15,
          color: SamgoColors.textDark,
        ),
      ),
    );
  }
}

class _MenuItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;

  const _MenuItem({
    required this.icon,
    required this.title,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        elevation: 1.5,
        shadowColor: const Color(0x2216834A),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Row(
              children: [
                Icon(icon, color: SamgoColors.green, size: 26),
                const SizedBox(width: 24),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 16,
                      color: SamgoColors.textDark,
                    ),
                  ),
                ),
                const Icon(
                  Icons.chevron_right,
                  color: SamgoColors.textDark,
                  size: 26,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
