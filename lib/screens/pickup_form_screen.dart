import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';
import 'package:path_provider/path_provider.dart';

import '../database/db_helper.dart';
import '../database/session_manager.dart';
import '../models/pickup_model.dart';
import 'map_picker_screen.dart';

class PickupFormScreen extends StatefulWidget {
  const PickupFormScreen({super.key});

  @override
  State<PickupFormScreen> createState() => _PickupFormScreenState();
}

class _PickupFormScreenState extends State<PickupFormScreen> {
  static const Color _hijau = Color(0xFF16834A);
  static const Color _teks = Color(0xFF252525);

  String selectedJenisSampah = 'Plastik';

  final List<String> jenisSampahList = [
    'Plastik',
    'Kertas',
    'Kardus',
    'Minyak Jelantah',
  ];

  final TextEditingController _beratController =
      TextEditingController();

  final TextEditingController _alamatController =
      TextEditingController();

  final ImagePicker _picker = ImagePicker();

  static const LatLng _pusatPontianak =
      LatLng(-0.0263, 109.3425);

  Timer? _debounce;

  LatLng? _lokasi;
  String? _namaLokasi;

  Uint8List? _fotoBytes;
  String? _namaFileTerpilih;


  bool _mencari = false;
  bool _menyimpan = false;

  @override
  void dispose() {
    _debounce?.cancel();
    _beratController.dispose();
    _alamatController.dispose();
    super.dispose();
  }

  void _snack(String pesan) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(pesan)),
    );
  }

  // =====================================================
  // ALAMAT DAN PETA
  // =====================================================

  void _onAlamatChanged(String value) {
    setState(() {});

    _debounce?.cancel();

    _debounce = Timer(
      const Duration(milliseconds: 900),
      () {
        if (_alamatController.text.trim().length >= 4) {
          _cariAlamat(tampilPesan: false);
        }
      },
    );
  }

  Future<void> _cariAlamat({
    bool tampilPesan = true,
  }) async {
    String q = _alamatController.text.trim();

    if (q.isEmpty) {
      if (tampilPesan) {
        _snack('Masukkan alamat terlebih dahulu.');
      }
      return;
    }

    if (!q.toLowerCase().contains('pontianak')) {
      q = '$q, Pontianak';
    }

    setState(() => _mencari = true);

    try {
      final uri = Uri.https(
        'nominatim.openstreetmap.org',
        '/search',
        {
          'q': q,
          'format': 'jsonv2',
          'limit': '1',
          'countrycodes': 'id',
        },
      );

      final response = await http.get(
        uri,
        headers: {
          'User-Agent': 'SAMGO-Mobile-App',
        },
      );

      if (!mounted) return;

      if (response.statusCode != 200) {
        if (tampilPesan) {
          _snack('Gagal menghubungi layanan peta.');
        }
        return;
      }

      final List data = jsonDecode(response.body);

      if (data.isEmpty) {
        if (tampilPesan) {
          _snack('Alamat tidak ditemukan.');
        }
        return;
      }

      final double lat =
          double.parse(data[0]['lat'].toString());

      final double lon =
          double.parse(data[0]['lon'].toString());

      setState(() {
        _lokasi = LatLng(lat, lon);
        _namaLokasi = data[0]['display_name'];
      });
    } catch (e) {
      debugPrint('Cari alamat gagal: $e');

      if (tampilPesan) {
        _snack('Gagal mencari alamat.');
      }
    } finally {
      if (mounted) {
        setState(() => _mencari = false);
      }
    }
  }

  Future<void> _bukaPeta() async {
    final hasil = await Navigator.push<LatLng>(
      context,
      MaterialPageRoute(
        builder: (_) => MapPickerScreen(
          initialPoint: _lokasi ?? _pusatPontianak,
        ),
      ),
    );

    if (!mounted) return;

    if (hasil != null) {
      setState(() {
        _lokasi = hasil;
        _namaLokasi = 'Titik dipilih di peta';
      });
    }
  }

  Widget _buildPeta() {
    final titik = _lokasi ?? _pusatPontianak;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 12),

        InkWell(
          onTap: _bukaPeta,
          borderRadius: BorderRadius.circular(12),

          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),

            child: SizedBox(
              height: 160,

              child: Stack(
                children: [
                  IgnorePointer(
                    child: FlutterMap(
                      key: ValueKey(titik),

                      options: MapOptions(
                        initialCenter: titik,
                        initialZoom: 15,
                      ),

                      children: [
                        TileLayer(
                          urlTemplate:
                              'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                          userAgentPackageName:
                              'com.example.uts_samgo',
                        ),

                        if (_lokasi != null)
                          MarkerLayer(
                            markers: [
                              Marker(
                                point: _lokasi!,
                                width: 44,
                                height: 44,
                                child: const Icon(
                                  Icons.location_pin,
                                  color: Colors.red,
                                  size: 44,
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),

                  Positioned(
                    right: 8,
                    bottom: 8,

                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),

                      decoration: BoxDecoration(
                        color: _hijau,
                        borderRadius: BorderRadius.circular(20),
                      ),

                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.touch_app,
                            color: Colors.white,
                            size: 14,
                          ),

                          SizedBox(width: 4),

                          Text(
                            'Tekan untuk pilih titik',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),

        const SizedBox(height: 6),

        Text(
          _lokasi == null
              ? 'Tekan peta untuk memilih titik penjemputan'
              : '${_namaLokasi ?? ''}\n'
                  'Lat ${_lokasi!.latitude.toStringAsFixed(6)}, '
                  'Lng ${_lokasi!.longitude.toStringAsFixed(6)}',

          style: const TextStyle(
            fontSize: 12,
            color: Colors.black54,
          ),
        ),
      ],
    );
  }

  // =====================================================
  // FOTO KAMERA DAN GALERI
  // =====================================================

  Future<void> _ambilFoto(ImageSource sumber) async {
    try {
      final XFile? image = await _picker.pickImage(
        source: sumber,
        imageQuality: 60,
        maxWidth: 1280,
        maxHeight: 1280,
      );

      if (!mounted) return;

      if (image == null) return;

      final bytes = await image.readAsBytes();

      if (!mounted) return;

      setState(() {
        _fotoBytes = bytes;
        _namaFileTerpilih = image.name;
      });

      _snack('Foto berhasil dipilih.');
    } catch (e) {
      debugPrint('Gagal mengambil foto: $e');

      _snack(
        'Gagal membuka kamera atau galeri. Silakan coba lagi.',
      );
    }
  }

  void _pilihSumberFoto() {
    showModalBottomSheet(
      context: context,

      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(20),
        ),
      ),

      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(20),

          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,

            children: [
              const Text(
                'Pilih Sumber Foto Sampah',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: _teks,
                ),
              ),

              const SizedBox(height: 16),

              ListTile(
                leading: const Icon(
                  Icons.camera_alt,
                  color: _hijau,
                ),

                title: const Text('Ambil dari Kamera'),

                onTap: () {
                  Navigator.pop(context);
                  _ambilFoto(ImageSource.camera);
                },
              ),

              ListTile(
                leading: const Icon(
                  Icons.photo_library,
                  color: _hijau,
                ),

                title: const Text('Pilih dari Galeri'),

                onTap: () {
                  Navigator.pop(context);
                  _ambilFoto(ImageSource.gallery);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Future<String?> _simpanFoto() async {
    if (_fotoBytes == null) return null;

    final directory =
        await getApplicationDocumentsDirectory();

    final folder = Directory(
      '${directory.path}/foto_sampah',
    );

    if (!await folder.exists()) {
      await folder.create(recursive: true);
    }

    final namaFile =
        'sampah_${DateTime.now().millisecondsSinceEpoch}.jpg';

    final file = File(
      '${folder.path}/$namaFile',
    );

    await file.writeAsBytes(
      _fotoBytes!,
      flush: true,
    );

    return file.path;
  }

  // =====================================================
  // SIMPAN DATA PENJEMPUTAN
  // =====================================================

  String _tanggalSekarang() {
    final now = DateTime.now();

    final hari = now.day.toString().padLeft(2, '0');
    final bulan = now.month.toString().padLeft(2, '0');
    final tahun = now.year;

    final jam = now.hour.toString().padLeft(2, '0');
    final menit = now.minute.toString().padLeft(2, '0');

    return '$hari-$bulan-$tahun $jam:$menit';
  }

  Future<void> _simpanPenjemputan() async {
    if (_menyimpan) return;

    final alamat = _alamatController.text.trim();

    final berat = double.tryParse(
      _beratController.text.trim().replaceAll(',', '.'),
    );

    if (berat == null || berat <= 0) {
      _snack('Masukkan estimasi berat yang valid.');
      return;
    }

    if (alamat.isEmpty) {
      _snack('Masukkan alamat penjemputan.');
      return;
    }

    setState(() => _menyimpan = true);

    try {
      final userId = await SessionManager.getUserId();

      if (userId == null) {
        _snack('Sesi login tidak ditemukan. Silakan login kembali.');
        return;
      }

      final pathFoto = await _simpanFoto();

      final pickup = PickupModel(
        userId: userId,
        jenisSampah: selectedJenisSampah,
        estimasiBerat: berat,
        alamat: alamat,
        latitude: _lokasi?.latitude,
        longitude: _lokasi?.longitude,
        fotoSampah: pathFoto,
        tanggal: _tanggalSekarang(),
        status: 'Menunggu',
      );

      await DBHelper.instance.insertPickup(pickup);

      if (!mounted) return;

      _snack('Permintaan penjemputan berhasil disimpan.');

      Navigator.pushReplacementNamed(
        context,
        '/confirmation',
      );
    } catch (e) {
      debugPrint('Simpan penjemputan gagal: $e');

      _snack('Gagal menyimpan permintaan penjemputan.');
    } finally {
      if (mounted) {
        setState(() => _menyimpan = false);
      }
    }
  }

  // =====================================================
  // KOMPONEN TAMPILAN
  // =====================================================

  InputDecoration _dekorasi(String hint) {
    return InputDecoration(
      hintText: hint,

      hintStyle: const TextStyle(
        color: Colors.grey,
        fontSize: 14,
      ),

      filled: true,
      fillColor: const Color(0xFFF3F5F3),

      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),

      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(
          color: _hijau,
          width: 1.5,
        ),
      ),
    );
  }

  Widget _label(String teks) {
    return Text(
      teks,
      style: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: _teks,
      ),
    );
  }

  // =====================================================
  // TAMPILAN UTAMA
  // =====================================================

  @override
  Widget build(BuildContext context) {
    final adaFoto = _fotoBytes != null;

    return Scaffold(
      backgroundColor: Colors.white,

      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,

        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios,
            color: _teks,
            size: 20,
          ),

          onPressed: _menyimpan ? null : _simpanPenjemputan,        ),

        title: const Text(
          'Form Penjemputan',
          style: TextStyle(
            color: _teks,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(
          horizontal: 24,
          vertical: 10,
        ),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,

          children: [
            // JENIS SAMPAH

            _label('Jenis Sampah'),

            const SizedBox(height: 8),

            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 16,
              ),

              decoration: BoxDecoration(
                color: const Color(0xFFF3F5F3),
                borderRadius: BorderRadius.circular(12),
              ),

              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: selectedJenisSampah,

                  isExpanded: true,

                  items: jenisSampahList.map((category) {
                    return DropdownMenuItem(
                      value: category,

                      child: Row(
                        children: [
                          const Icon(
                            Icons.recycling,
                            color: _hijau,
                            size: 20,
                          ),

                          const SizedBox(width: 12),

                          Text(
                            category,
                            style: const TextStyle(
                              fontSize: 14,
                              color: _teks,
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),

                  onChanged: (value) {
                    if (value == null) return;

                    setState(() {
                      selectedJenisSampah = value;
                    });
                  },
                ),
              ),
            ),

            const SizedBox(height: 16),

            // BERAT SAMPAH

            _label('Estimasi Berat (kg)'),

            const SizedBox(height: 8),

            TextField(
              controller: _beratController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),

              decoration: _dekorasi('Contoh: 3'),
            ),

            const SizedBox(height: 16),

            // ALAMAT

            _label('Alamat Penjemputan'),

            const SizedBox(height: 8),

            TextField(
              controller: _alamatController,

              textInputAction: TextInputAction.search,

              onChanged: _onAlamatChanged,

              onSubmitted: (_) => _cariAlamat(),

              decoration: _dekorasi(
                'Ketik alamat, mis. Jl. Merdeka',
              ).copyWith(
                prefixIcon: const Icon(
                  Icons.location_on_outlined,
                  color: _hijau,
                ),

                suffixIcon: _mencari
                    ? const Padding(
                        padding: EdgeInsets.all(12),

                        child: SizedBox(
                          width: 20,
                          height: 20,

                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                          ),
                        ),
                      )
                    : IconButton(
                        icon: const Icon(
                          Icons.search,
                          color: _hijau,
                        ),

                        onPressed: _cariAlamat,
                      ),
              ),
            ),

            if (_alamatController.text.trim().isNotEmpty)
              _buildPeta(),

            const SizedBox(height: 16),

            // FOTO SAMPAH

            _label('Foto Sampah (Opsional)'),

            const SizedBox(height: 8),

            InkWell(
              onTap: _pilihSumberFoto,

              borderRadius: BorderRadius.circular(12),

              child: Container(
                padding: const EdgeInsets.all(16),

                decoration: BoxDecoration(
                  color: const Color(0xFFF3F5F3),
                  borderRadius: BorderRadius.circular(12),

                  border: Border.all(
                    color: Colors.grey.shade400,
                  ),
                ),

                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,

                      children: [
                        Icon(
                          adaFoto
                              ? Icons.check_circle
                              : Icons.camera_alt_outlined,

                          color: adaFoto ? _hijau : Colors.grey,
                          size: 28,
                        ),

                        const SizedBox(width: 8),

                        Flexible(
                          child: Text(
                            adaFoto
                                ? _namaFileTerpilih!
                                : 'Ambil Foto atau Pilih dari Galeri',

                            overflow: TextOverflow.ellipsis,

                            style: TextStyle(
                              fontSize: 12,
                              color: adaFoto ? _hijau : Colors.grey,
                              fontWeight: adaFoto
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                            ),
                          ),
                        ),
                      ],
                    ),

                    if (adaFoto) ...[
                      const SizedBox(height: 12),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.memory(
                          _fotoBytes!,
                          height: 150,
                          width: double.infinity,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),

            const SizedBox(height: 24),

            // TOMBOL KIRIM PERMINTAAN

            ElevatedButton(
              onPressed: _menyimpan ? null : _simpanPenjemputan,
              style: ElevatedButton.styleFrom(
                backgroundColor: _hijau,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: _menyimpan
                  ? const CircularProgressIndicator(
                      color: Colors.white,
                    )
                  : const Text(
                      'Kirim Permintaan',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
            ),

            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}