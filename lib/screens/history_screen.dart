import 'package:flutter/material.dart';

import '../database/db_helper.dart';
import '../database/session_manager.dart';
import '../models/pickup_model.dart';
import 'detail_screen.dart';

const Color _hijau = Color(0xFF16834A);
const Color _hijauMuda = Color(0xFFDDF3E3);
const Color _teks = Color(0xFF252525);

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  late Future<List<PickupModel>> _riwayatFuture;

  @override
  void initState() {
    super.initState();
    _riwayatFuture = _ambilRiwayat();
  }

  Future<List<PickupModel>> _ambilRiwayat() async {
    final userId = await SessionManager.getUserId();

    if (userId == null) {
      return [];
    }

    return DBHelper.instance.getPickupsByUser(userId);
  }

  IconData _ikon(String jenis) {
    switch (jenis) {
      case 'Kertas':
        return Icons.newspaper;
      case 'Kardus':
        return Icons.inventory_2_outlined;
      case 'Minyak Jelantah':
        return Icons.oil_barrel_outlined;
      default:
        return Icons.recycling;
    }
  }

  Color _warna(String status) {
    switch (status) {
      case 'Diproses':
        return const Color(0xFF1E88E5);
      case 'Selesai':
        return _hijau;
      default:
        return const Color(0xFFF59E0B);
    }
  }

  Color _latar(String status) {
    switch (status) {
      case 'Diproses':
        return const Color(0xFFE3F2FD);
      case 'Selesai':
        return _hijauMuda;
      default:
        return const Color(0xFFFFF1D6);
    }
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
          'Riwayat Penjemputan',
          style: TextStyle(
            color: _teks,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),

      body: FutureBuilder<List<PickupModel>>(
        future: _riwayatFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(
                color: _hijau,
              ),
            );
          }

          if (snapshot.hasError) {
            return const Center(
              child: Text(
                'Gagal memuat riwayat penjemputan.',
                style: TextStyle(color: Colors.red),
              ),
            );
          }

          final data = snapshot.data ?? [];

          if (data.isEmpty) {
            return const Center(
              child: Text(
                'Belum ada pengajuan penjemputan.',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey,
                ),
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: data.length,
            separatorBuilder: (_, _) =>
                const SizedBox(height: 12),

            itemBuilder: (context, i) {
              final pickup = data[i];

              final nomor = '#${pickup.id}';
              final berat = '${pickup.estimasiBerat} kg';

              return InkWell(
                borderRadius: BorderRadius.circular(12),

                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => DetailScreen(
                        nomor: nomor,
                        jenisSampah: pickup.jenisSampah,
                        estimasiBerat: berat,
                        alamat: pickup.alamat,
                        tanggal: pickup.tanggal,
                        status: pickup.status,
                        fotoPath: pickup.fotoSampah,
                      ),
                    ),
                  );
                },

                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: const Color(0xFFE0E5E0),
                    ),
                  ),

                  child: Row(
                    children: [
                      Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          color: _hijauMuda,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          _ikon(pickup.jenisSampah),
                          color: _hijau,
                        ),
                      ),

                      const SizedBox(width: 12),

                      Expanded(
                        child: Column(
                          crossAxisAlignment:
                              CrossAxisAlignment.start,
                          children: [
                            Text(
                              nomor,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: _teks,
                              ),
                            ),

                            const SizedBox(height: 2),

                            Text(
                              '${pickup.jenisSampah} • $berat',
                              style: const TextStyle(
                                fontSize: 14,
                                color: _teks,
                              ),
                            ),

                            Text(
                              pickup.tanggal,
                              style: const TextStyle(
                                fontSize: 12,
                                color: Colors.grey,
                              ),
                            ),
                          ],
                        ),
                      ),

                      Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.end,
                        children: [
                          Container(
                            padding:
                                const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: _latar(pickup.status),
                              borderRadius:
                                  BorderRadius.circular(20),
                            ),
                            child: Text(
                              pickup.status,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: _warna(pickup.status),
                              ),
                            ),
                          ),

                          const SizedBox(height: 8),

                          const Icon(
                            Icons.chevron_right,
                            color: Colors.grey,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),

      bottomNavigationBar: BottomNavigationBar(
        currentIndex: 1,
        selectedItemColor: _hijau,
        unselectedItemColor: Colors.grey,

        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home),
            label: 'Beranda',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.history),
            label: 'Riwayat',
          ),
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
          } else if (index == 2) {
            Navigator.pushReplacementNamed(
              context,
              '/profile',
            );
          }
        },
      ),
    );
  }
}