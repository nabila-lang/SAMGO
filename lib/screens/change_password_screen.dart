import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';

import '../database/db_helper.dart';
import '../database/session_manager.dart';
import '../models/user_model.dart';
import 'samgo_page.dart';

class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _formKey = GlobalKey<FormState>();

  final _lama = TextEditingController();
  final _baru = TextEditingController();
  final _konfirmasi = TextEditingController();

  bool _isSaving = false;

  @override
  void dispose() {
    _lama.dispose();
    _baru.dispose();
    _konfirmasi.dispose();
    super.dispose();
  }

  // Membuat salt acak 16 byte, sama seperti DBHelper Anggota 1.
  String _buatSalt() {
    final random = Random.secure();

    final bytes = List<int>.generate(16, (_) => random.nextInt(256));

    return base64UrlEncode(bytes);
  }

  // SHA-256 dengan format yang sama seperti DBHelper Anggota 1.
  String _hashPassword(String password, String salt) {
    final bytes = utf8.encode('$salt:$password');

    return sha256.convert(bytes).toString();
  }

  Future<void> _simpan() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSaving = true;
    });

    try {
      // Ambil ID pengguna yang sedang login.
      final userId = await SessionManager.getUserId();

      if (userId == null) {
        throw Exception('Sesi pengguna tidak ditemukan.');
      }

      // Ambil data pengguna dari database.
      final user = await DBHelper.instance.getUserById(userId);

      if (user == null) {
        throw Exception('Data pengguna tidak ditemukan.');
      }

      // Verifikasi password lama.
      final hasilLogin = await DBHelper.instance.loginUser(
        email: user.email,
        password: _lama.text,
      );

      if (hasilLogin == null) {
        throw Exception('Password lama yang kamu masukkan salah.');
      }

      // Pastikan password baru berbeda dari password lama.
      if (_lama.text == _baru.text) {
        throw Exception('Password baru harus berbeda dari password lama.');
      }

      // Buat salt baru dan hash password baru.
      final saltBaru = _buatSalt();
      final hashBaru = _hashPassword(_baru.text, saltBaru);

      // Pertahankan seluruh data pengguna lainnya.
      final userUpdated = UserModel(
        id: user.id,
        nama: user.nama,
        email: user.email,
        noHp: user.noHp,
        passwordHash: hashBaru,
        passwordSalt: saltBaru,
        fotoProfil: user.fotoProfil,
      );

      // Simpan perubahan ke SQLite.
      await DBHelper.instance.updateUser(userUpdated);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Password berhasil diperbarui')),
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
      title: 'Ubah Password',
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: samgoCardDecoration(radius: 24),
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                SamgoTextField(
                  label: 'Password Lama',
                  hint: 'Masukkan password lama',
                  icon: Icons.lock_outline,
                  controller: _lama,
                  isPassword: true,
                  validator: (v) {
                    if (v == null || v.isEmpty) {
                      return 'Password lama tidak boleh kosong';
                    }
                    return null;
                  },
                ),
                SamgoTextField(
                  label: 'Password Baru',
                  hint: 'Minimal 8 karakter',
                  icon: Icons.lock,
                  controller: _baru,
                  isPassword: true,
                  validator: (v) {
                    if (v == null || v.isEmpty) {
                      return 'Password baru tidak boleh kosong';
                    }

                    if (v.length < 8) {
                      return 'Minimal 8 karakter';
                    }

                    if (v == _lama.text) {
                      return 'Password baru harus berbeda';
                    }

                    return null;
                  },
                ),
                SamgoTextField(
                  label: 'Konfirmasi Password Baru',
                  hint: 'Ulangi password baru',
                  icon: Icons.lock,
                  controller: _konfirmasi,
                  isPassword: true,
                  validator: (v) {
                    if (v == null || v.isEmpty) {
                      return 'Konfirmasi password tidak boleh kosong';
                    }

                    if (v != _baru.text) {
                      return 'Konfirmasi password tidak sama';
                    }

                    return null;
                  },
                ),
                const SizedBox(height: 8),
                SamgoButton(
                  text: _isSaving ? 'Menyimpan...' : 'Simpan Password',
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
