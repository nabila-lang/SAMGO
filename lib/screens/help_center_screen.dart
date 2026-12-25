import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

/// Halaman Pusat Bantuan SAMGO.
/// Taruh di: lib/screens/help_center_screen.dart
///
/// Fitur:
/// - Tombol "Hubungi via Telepon" -> konfirmasi -> membuka dialer (tel:)
/// - Tombol "Kirim SMS"           -> konfirmasi -> membuka SMS composer (sms:)
/// Aplikasi TIDAK menelepon / mengirim SMS otomatis, jadi tidak butuh izin
/// CALL_PHONE, SEND_SMS, maupun READ_CONTACTS.
class HelpCenterScreen extends StatelessWidget {
  const HelpCenterScreen({super.key});

  // ====== GANTI DI SINI SAAT NOMOR ASLI SUDAH ADA ======
  // Contoh format: '081234567890' atau '+6281234567890'
  static const String nomorPengelola = '081234567890';
  static const String namaPengelola = 'Pengelola SAMGO';
  static const String pesanAwalSms =
      'Halo pengelola SAMGO, saya ingin bertanya mengenai layanan penjemputan sampah.';
  // =====================================================

  // (Opsional) Kalau kamu punya gambar ilustrasi utuh dari desain, simpan di
  // images/ilustrasi_bantuan.png dan daftarkan di pubspec.yaml. Kalau file ini
  // tidak ada, halaman otomatis memakai ilustrasi susunan sendiri (aman, tidak error).
  static const String _asetIlustrasi = 'images/ilustrasi_bantuan.png';

  // Warna sesuai Design System SAMGO
  static const Color _hijau = Color(0xFF16834A);
  static const Color _hijauMuda = Color(0xFFDDF3E3);
  static const Color _abuMuda = Color(0xFFF3F5F3);
  static const Color _teks = Color(0xFF252525);
  static const Color _teksAbu = Color(0xFF4A524C);

  /// Membersihkan nomor (hapus spasi, strip, kurung) lalu cek valid atau tidak.
  /// Mengembalikan null kalau nomor belum diisi / bukan nomor yang valid.
  static String? _nomorBersih() {
    final bersih = nomorPengelola.replaceAll(RegExp(r'[\s\-\(\)]'), '');
    final valid = RegExp(r'^\+?[0-9]{8,15}$').hasMatch(bersih);
    return valid ? bersih : null;
  }

  // ---------------------------------------------------------------
  // Dialog konfirmasi (dipakai oleh telepon dan SMS)
  // ---------------------------------------------------------------
  Future<bool> _tanyaKonfirmasi(
    BuildContext context, {
    required String judul,
    required String pesan,
  }) async {
    final hasil = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          judul,
          style: const TextStyle(
            fontFamily: 'Poppins',
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: _teks,
          ),
        ),
        content: Text(
          pesan,
          style: const TextStyle(
            fontFamily: 'Poppins',
            fontSize: 14,
            height: 1.5,
            color: _teks,
          ),
        ),
        actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text(
              'Batal',
              style: TextStyle(fontFamily: 'Poppins', color: Colors.grey),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: _hijau,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text(
              'Ya, Lanjutkan',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
    return hasil ?? false; // ditutup tanpa memilih -> dianggap Batal
  }

  void _tampilkanPesan(BuildContext context, String pesan) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(pesan, style: const TextStyle(fontFamily: 'Poppins')),
          behavior: SnackBarBehavior.floating,
          backgroundColor: _teks,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
  }

  /// Membuka aplikasi eksternal dengan aman. Tidak akan membuat aplikasi crash.
  Future<void> _bukaAplikasi(
    BuildContext context,
    Uri uri,
    String namaAplikasi,
  ) async {
    try {
      final bisaDibuka = await canLaunchUrl(uri);
      if (!bisaDibuka) {
        if (!context.mounted) return;
        _tampilkanPesan(context,
            'Aplikasi $namaAplikasi tidak tersedia di perangkat ini.');
        return;
      }
      final berhasil =
          await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!berhasil && context.mounted) {
        _tampilkanPesan(
            context, 'Gagal membuka aplikasi $namaAplikasi. Coba lagi nanti.');
      }
    } catch (_) {
      if (!context.mounted) return;
      _tampilkanPesan(
          context, 'Terjadi kesalahan saat membuka aplikasi $namaAplikasi.');
    }
  }

  // ---------------------------------------------------------------
  // Aksi tombol
  // ---------------------------------------------------------------
  Future<void> _onTelepon(BuildContext context) async {
    final nomor = _nomorBersih();
    if (nomor == null) {
      _tampilkanPesan(context, 'Nomor pengelola belum tersedia.');
      return;
    }

    final lanjut = await _tanyaKonfirmasi(
      context,
      judul: 'Konfirmasi Panggilan',
      pesan: 'Apakah kamu yakin ingin menghubungi pengelola SAMGO?',
    );
    if (!lanjut || !context.mounted) return;

    // Hanya membuka dialer; pengguna menekan tombol panggil sendiri.
    final uri = Uri(scheme: 'tel', path: nomor);
    await _bukaAplikasi(context, uri, 'Telepon');
  }

  Future<void> _onSms(BuildContext context) async {
    final nomor = _nomorBersih();
    if (nomor == null) {
      _tampilkanPesan(context, 'Nomor pengelola belum tersedia.');
      return;
    }

    final lanjut = await _tanyaKonfirmasi(
      context,
      judul: 'Konfirmasi Pengiriman SMS',
      pesan: 'Apakah kamu ingin mengirim pesan kepada pengelola SAMGO?',
    );
    if (!lanjut || !context.mounted) return;

    // Hanya membuka SMS composer; pengguna menekan Kirim sendiri.
    // Isi pesan di-encode manual supaya spasi menjadi %20 (bukan "+").
    final uri =
        Uri.parse('sms:$nomor?body=${Uri.encodeComponent(pesanAwalSms)}');
    await _bukaAplikasi(context, uri, 'Pesan (SMS)');
  }

  // ---------------------------------------------------------------
  // Tampilan
  // ---------------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          // Dekorasi gelombang hijau + daun di bagian bawah
          const Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: _DekorasiBawah(),
          ),
          SafeArea(
            child: Column(
              children: [
                _buildHeader(context),
                Expanded(
                  child: SingleChildScrollView(
                    // padding bawah besar supaya konten tidak tertutup gelombang
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 130),
                    child: Column(
                      children: [
                        _buildIlustrasi(),
                        const SizedBox(height: 16),
                        const Text(
                          'Ada yang bisa kami bantu?',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 24,
                            fontWeight: FontWeight.w700,
                            color: _teks,
                          ),
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          'Hubungi pengelola SAMGO jika kamu memiliki pertanyaan atau membutuhkan bantuan.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 15,
                            height: 1.5,
                            color: _teksAbu,
                          ),
                        ),
                        const SizedBox(height: 20),
                        _buildKartuKontak(),
                        const SizedBox(height: 20),
                        _buildTombolTelepon(context),
                        const SizedBox(height: 12),
                        _buildTombolSms(context),
                        const SizedBox(height: 18),
                        const Text(
                          'Kamu akan diarahkan ke aplikasi Telepon atau Pesan di perangkatmu.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 14,
                            height: 1.5,
                            color: _teksAbu,
                          ),
                        ),
                        const SizedBox(height: 16),
                        _buildKotakInfo(),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 12, 16, 8),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.arrow_back, color: _hijau, size: 28),
          ),
          const SizedBox(width: 8),
          const Text(
            'Pusat Bantuan',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: _teks,
            ),
          ),
        ],
      ),
    );
  }

  /// Ilustrasi: pakai gambar utuh kalau ada, kalau tidak pakai susunan sendiri.
  Widget _buildIlustrasi() {
    return SizedBox(
      height: 190,
      child: Image.asset(
        _asetIlustrasi,
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) => const _IlustrasiBantuan(),
      ),
    );
  }

  Widget _buildKartuKontak() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        color: _abuMuda,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          const Icon(Icons.support_agent, color: _hijau, size: 64),
          const SizedBox(width: 16),
          Container(width: 2, height: 52, color: _hijau),
          const SizedBox(width: 16),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  namaPengelola,
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: _teks,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  nomorPengelola,
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 15,
                    color: _teksAbu,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTombolTelepon(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton.icon(
        onPressed: () => _onTelepon(context),
        icon: const Icon(Icons.call, size: 26),
        label: const Text(
          'Hubungi via Telepon',
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 17,
            fontWeight: FontWeight.w700,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: _hijau,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
    );
  }

  Widget _buildTombolSms(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton.icon(
        onPressed: () => _onSms(context),
        icon: const Icon(Icons.chat_bubble, size: 24),
        label: const Text(
          'Kirim SMS',
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 17,
            fontWeight: FontWeight.w700,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: _hijauMuda,
          foregroundColor: _hijau,
          elevation: 0,
          side: const BorderSide(color: _hijau, width: 1.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
    );
  }

  Widget _buildKotakInfo() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: _hijauMuda,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          const Icon(Icons.info, color: _hijau, size: 38),
          const SizedBox(width: 12),
          Container(width: 1.5, height: 40, color: _teksAbu),
          const SizedBox(width: 12),
          const Expanded(
            child: Text(
              'Pesan dan panggilan dilakukan setelah kamu mengonfirmasi.',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 14,
                height: 1.4,
                color: _teks,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Ilustrasi pengganti: bumi (images/Bumi.png) + daun + balon percakapan headset.
class _IlustrasiBantuan extends StatelessWidget {
  const _IlustrasiBantuan();

  static const Color _hijau = Color(0xFF16834A);
  static const Color _hijauMuda = Color(0xFFDDF3E3);
  static const Color _daun = Color(0xFF3DA35D);

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 300,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Latar hijau muda membulat
          Positioned(
            bottom: 0,
            child: Container(
              width: 270,
              height: 150,
              decoration: const BoxDecoration(
                color: _hijauMuda,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(135),
                  topRight: Radius.circular(135),
                  bottomLeft: Radius.circular(20),
                  bottomRight: Radius.circular(20),
                ),
              ),
            ),
          ),
          // Daun kiri
          Positioned(
            left: 18,
            bottom: 8,
            child: Transform.rotate(
              angle: -math.pi / 6,
              child: const Icon(Icons.eco, size: 84, color: _daun),
            ),
          ),
          // Bumi
          Positioned(
            bottom: 14,
            child: Image.asset(
              'images/Bumi.png',
              width: 130,
              height: 130,
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) =>
                  const Icon(Icons.public, size: 120, color: _hijau),
            ),
          ),
          // Daun kanan
          Positioned(
            right: 22,
            bottom: 8,
            child: Transform.rotate(
              angle: math.pi / 8,
              child: const Icon(Icons.eco, size: 60, color: _daun),
            ),
          ),
          // Balon percakapan dengan headset
          Positioned(
            right: 28,
            top: 4,
            child: Container(
              width: 76,
              height: 66,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: _hijau, width: 2.5),
              ),
              child: const Icon(Icons.headset_mic, size: 40, color: _hijau),
            ),
          ),
        ],
      ),
    );
  }
}

/// Dekorasi gelombang hijau dan daun di bagian bawah halaman.
class _DekorasiBawah extends StatelessWidget {
  const _DekorasiBawah();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 120,
      width: double.infinity,
      child: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(painter: _GelombangPainter()),
          ),
          Positioned(
            right: 12,
            bottom: 14,
            child: Transform.rotate(
              angle: math.pi / 10,
              child: const Icon(Icons.eco, size: 78, color: Color(0xFF2E9E57)),
            ),
          ),
          Positioned(
            left: 8,
            bottom: 6,
            child: Transform.rotate(
              angle: -math.pi / 5,
              child: const Icon(Icons.eco, size: 46, color: Color(0xFF4DB36F)),
            ),
          ),
        ],
      ),
    );
  }
}

class _GelombangPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Gelombang belakang (hijau sangat muda)
    final belakang = Path()
      ..moveTo(0, h * 0.35)
      ..quadraticBezierTo(w * 0.25, h * 0.0, w * 0.55, h * 0.30)
      ..quadraticBezierTo(w * 0.80, h * 0.50, w, h * 0.15)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(belakang, Paint()..color = const Color(0xFFCDEFD8));

    // Gelombang depan (hijau sedang)
    final depan = Path()
      ..moveTo(0, h * 0.62)
      ..quadraticBezierTo(w * 0.30, h * 0.30, w * 0.60, h * 0.60)
      ..quadraticBezierTo(w * 0.85, h * 0.80, w, h * 0.50)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(depan, Paint()..color = const Color(0xFF86CF9F));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
