
class PickupModel {
  final int? id;
  final int userId;
  final String jenisSampah;
  final double estimasiBerat;
  final String alamat;
  final double? latitude;
  final double? longitude;
  final String? fotoSampah;
  final String tanggal;
  final String status;

  PickupModel({
    this.id,
    required this.userId,
    required this.jenisSampah,
    required this.estimasiBerat,
    required this.alamat,
    this.latitude,
    this.longitude,
    this.fotoSampah,
    required this.tanggal,
    this.status = 'Menunggu',
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'user_id': userId,
      'jenis_sampah': jenisSampah,
      'estimasi_berat': estimasiBerat,
      'alamat': alamat,
      'latitude': latitude,
      'longitude': longitude,
      'foto_sampah': fotoSampah,
      'tanggal': tanggal,
      'status': status,
    };
  }

  factory PickupModel.fromMap(Map<String, dynamic> map) {
    return PickupModel(
      id: map['id'] as int?,
      userId: map['user_id'] as int,
      jenisSampah: map['jenis_sampah'] as String,
      estimasiBerat:
          (map['estimasi_berat'] as num).toDouble(),
      alamat: map['alamat'] as String,
      latitude: (map['latitude'] as num?)?.toDouble(),
      longitude: (map['longitude'] as num?)?.toDouble(),
      fotoSampah: map['foto_sampah'] as String?,
      tanggal: map['tanggal'] as String,
      status: map['status'] as String,
    );
  }
}
