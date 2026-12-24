
class UserModel {
  final int? id;
  final String nama;
  final String email;
  final String? noHp;
  final String passwordHash;
  final String passwordSalt;
  final String? fotoProfil;

  UserModel({
    this.id,
    required this.nama,
    required this.email,
    required this.noHp,
    required this.passwordHash,
    required this.passwordSalt,
    this.fotoProfil,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'nama': nama,
      'email': email,
      'no_hp': noHp,
      'password_hash': passwordHash,
      'password_salt': passwordSalt,
      'foto_profil': fotoProfil,
    };
  }

  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      id: map['id'] as int?,
      nama: map['nama'] as String,
      email: map['email'] as String,
      noHp: map['no_hp'] as String?,
      passwordHash: map['password_hash'] as String,
      passwordSalt: map['password_salt'] as String,
      fotoProfil: map['foto_profil'] as String?,
    );
  }
}
