import 'package:flutter/material.dart';

import '../database/db_helper.dart';
import '../database/session_manager.dart';
import '../models/user_model.dart';
import 'samgo_page.dart';

/// Halaman Ubah Email.
class ChangeEmailScreen extends StatefulWidget {
  const ChangeEmailScreen({super.key});

  @override
  State<ChangeEmailScreen> createState() => _ChangeEmailScreenState();
}

class _ChangeEmailScreenState extends State<ChangeEmailScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailBaru = TextEditingController();
  final _password = TextEditingController();

  UserModel? _user;
  bool _isLoading = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _muatAkun();
  }

  /// Mengambil data pengguna dari database.
  Future<void> _muatAkun() async {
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
        setState(() => _isLoading = false);
        return;
      }

      setState(() {
        _user = user;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() => _isLoading = false);

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Gagal memuat akun: $e')));
    }
  }

  /// Menyimpan perubahan email.
  Future<void> _simpan() async {
    if (!_formKey.currentState!.validate()) return;
    if (_user == null || _isSaving) return;

    final emailBaru = _emailBaru.text.trim().toLowerCase();
    final password = _password.text;

    if (emailBaru == _user!.email.toLowerCase()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Email baru sama dengan email saat ini.')),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      // Verifikasi password menggunakan database Anggota 1.
      final hasilLogin = await DBHelper.instance.loginUser(
        email: _user!.email,
        password: password,
      );

      if (!mounted) return;

      if (hasilLogin == null) {
        setState(() => _isSaving = false);

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Password yang kamu masukkan salah.')),
        );
        return;
      }

      // Mempertahankan seluruh data pengguna.
      final userBaru = UserModel(
        id: _user!.id,
        nama: _user!.nama,
        email: emailBaru,
        noHp: _user!.noHp,
        passwordHash: _user!.passwordHash,
        passwordSalt: _user!.passwordSalt,
        fotoProfil: _user!.fotoProfil,
      );

      // Memperbarui email di SQLite.
      await DBHelper.instance.updateUser(userBaru);

      if (!mounted) return;

      setState(() {
        _user = userBaru;
        _isSaving = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Email berhasil diperbarui!')),
      );

      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;

      setState(() => _isSaving = false);

      final pesan =
          e.toString().toLowerCase().contains('unique') ||
              e.toString().toLowerCase().contains('constraint')
          ? 'Email tersebut sudah digunakan akun lain.'
          : 'Gagal mengubah email. Silakan coba kembali.';

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(pesan)));
    }
  }

  @override
  void dispose() {
    _emailBaru.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SamgoPage(
      title: 'Ubah Email',
      child: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: SamgoColors.green),
            )
          : _user == null
          ? const Center(child: Text('Data akun tidak ditemukan.'))
          : SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: samgoCardDecoration(radius: 24),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Email saat ini',
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 12,
                          color: SamgoColors.textGrey,
                        ),
                      ),
                      Text(
                        _user!.email,
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: SamgoColors.textDark,
                        ),
                      ),
                      const SizedBox(height: 20),
                      SamgoTextField(
                        label: 'Email Baru',
                        hint: 'Masukkan email baru',
                        icon: Icons.email,
                        controller: _emailBaru,
                        keyboardType: TextInputType.emailAddress,
                        validator: (v) {
                          final value = v?.trim() ?? '';

                          if (value.isEmpty) {
                            return 'Email tidak boleh kosong';
                          }

                          final valid = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                              .hasMatch(value);

                          if (!valid) {
                            return 'Format email tidak valid';
                          }

                          return null;
                        },
                      ),
                      SamgoTextField(
                        label: 'Password',
                        hint: 'Masukkan password untuk konfirmasi',
                        icon: Icons.lock,
                        controller: _password,
                        isPassword: true,
                        validator: (v) {
                          if (v == null || v.isEmpty) {
                            return 'Password tidak boleh kosong';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 8),
                      SamgoButton(
                        text: _isSaving ? 'Menyimpan...' : 'Simpan',
                        onPressed: () {
                          if (!_isSaving) {
                            _simpan();
                          }
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}
