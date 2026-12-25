import 'package:flutter/material.dart';

import '../database/db_helper.dart';
import '../database/session_manager.dart';
import '../models/user_model.dart';
import 'samgo_page.dart';

class ChangePhoneScreen extends StatefulWidget {
  const ChangePhoneScreen({super.key});

  @override
  State<ChangePhoneScreen> createState() => _ChangePhoneScreenState();
}

class _ChangePhoneScreenState extends State<ChangePhoneScreen> {
  final _formKey = GlobalKey<FormState>();
  final _noBaru = TextEditingController();
  final _password = TextEditingController();

  UserModel? _user;
  bool _isLoading = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _muatAkun();
  }

  @override
  void dispose() {
    _noBaru.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _muatAkun() async {
    try {
      final userId = await SessionManager.getUserId();

      if (userId == null) {
        throw Exception('Sesi pengguna tidak ditemukan.');
      }

      final user = await DBHelper.instance.getUserById(userId);

      if (user == null) {
        throw Exception('Data pengguna tidak ditemukan.');
      }

      if (!mounted) return;

      setState(() {
        _user = user;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Gagal memuat akun: $e')));
    }
  }

  Future<void> _simpan() async {
    if (!_formKey.currentState!.validate()) return;

    if (_user == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Data akun belum tersedia')));
      return;
    }

    final nomorBaru = _noBaru.text.trim();
    final password = _password.text;

    if (nomorBaru == (_user!.noHp ?? '')) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Nomor HP baru sama dengan nomor saat ini'),
        ),
      );
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      // Verifikasi password menggunakan akun yang sedang login.
      final hasilLogin = await DBHelper.instance.loginUser(
        email: _user!.email,
        password: password,
      );

      if (hasilLogin == null) {
        throw Exception('Password yang kamu masukkan salah.');
      }

      // Pertahankan seluruh data pengguna lainnya.
      final userUpdated = UserModel(
        id: _user!.id,
        nama: _user!.nama,
        email: _user!.email,
        noHp: nomorBaru,
        passwordHash: _user!.passwordHash,
        passwordSalt: _user!.passwordSalt,
        fotoProfil: _user!.fotoProfil,
      );

      await DBHelper.instance.updateUser(userUpdated);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nomor HP berhasil diperbarui')),
      );

      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return SamgoPage(
      title: 'Ubah Nomor HP',
      child: _isLoading
          ? const Center(child: CircularProgressIndicator())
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
                        'Nomor HP saat ini',
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 12,
                          color: SamgoColors.textGrey,
                        ),
                      ),
                      Text(
                        (_user?.noHp == null || _user!.noHp!.trim().isEmpty)
                            ? 'Belum ada nomor HP'
                            : _user!.noHp!,
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: SamgoColors.textDark,
                        ),
                      ),
                      const SizedBox(height: 20),
                      SamgoTextField(
                        label: 'Nomor HP Baru',
                        hint: 'Contoh: 081234567890',
                        icon: Icons.call,
                        controller: _noBaru,
                        keyboardType: TextInputType.phone,
                        validator: (v) {
                          final value = v?.trim() ?? '';

                          if (value.isEmpty) {
                            return 'Nomor HP tidak boleh kosong';
                          }

                          if (!RegExp(r'^[0-9]+$').hasMatch(value)) {
                            return 'Hanya boleh angka';
                          }

                          if (value.length < 10 || value.length > 14) {
                            return 'Nomor HP harus 10–14 digit';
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
