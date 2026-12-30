enum UserRole {
  user,
  admin,
  superAdmin;

  String get label => switch (this) {
        UserRole.user => 'Pengguna',
        UserRole.admin => 'Admin Kampus',
        UserRole.superAdmin => 'Super Admin',
      };

  static UserRole fromString(String? value) {
    return UserRole.values.firstWhere(
      (e) => e.name == value,
      orElse: () => UserRole.user,
    );
  }
}

enum UserType {
  mahasiswa,
  dosen,
  staf;

  String get label => switch (this) {
        UserType.mahasiswa => 'Mahasiswa',
        UserType.dosen => 'Dosen',
        UserType.staf => 'Staf Kampus',
      };

  String get idHint => switch (this) {
        UserType.mahasiswa => 'Contoh: 20220801234',
        UserType.dosen || UserType.staf => 'Contoh: 198504122010121001',
      };

  static UserType fromString(String? value) {
    return UserType.values.firstWhere(
      (e) => e.name == value,
      orElse: () => UserType.mahasiswa,
    );
  }
}

enum AccountStatus {
  active,
  expired,
  inactive;

  String get label => switch (this) {
        AccountStatus.active => 'Aktif',
        AccountStatus.expired => 'Kedaluwarsa',
        AccountStatus.inactive => 'Nonaktif',
      };

  static AccountStatus fromString(String? value) {
    return AccountStatus.values.firstWhere(
      (e) => e.name == value,
      orElse: () => AccountStatus.active,
    );
  }
}

enum ReportStatus {
  baru,
  diproses,
  selesai,
  ditolak;

  String get label => switch (this) {
        ReportStatus.baru => 'Menunggu',
        ReportStatus.diproses => 'Diproses',
        ReportStatus.selesai => 'Selesai',
        ReportStatus.ditolak => 'Ditolak',
      };

  static ReportStatus fromString(String? value) {
    return ReportStatus.values.firstWhere(
      (e) => e.name == value,
      orElse: () => ReportStatus.baru,
    );
  }
}

enum UrgencyLevel {
  rendah,
  sedang,
  tinggi,
  darurat,
  biasa,
  mendesak;

  String get label => switch (this) {
        UrgencyLevel.rendah => 'Rendah',
        UrgencyLevel.sedang => 'Sedang',
        UrgencyLevel.tinggi => 'Tinggi',
        UrgencyLevel.darurat => 'Darurat',
        UrgencyLevel.biasa => 'Biasa',
        UrgencyLevel.mendesak => 'Mendesak',
      };

  bool get isHigh =>
      this == UrgencyLevel.tinggi ||
      this == UrgencyLevel.darurat ||
      this == UrgencyLevel.mendesak;

  static UrgencyLevel fromString(String? value) {
    return UrgencyLevel.values.firstWhere(
      (e) => e.name == value,
      orElse: () => UrgencyLevel.sedang,
    );
  }
}

enum ReportCategory {
  listrik,
  furniture,
  ac,
  kebersihan,
  it,
  lainnya;

  String get label => switch (this) {
        ReportCategory.listrik => 'Kelistrikan',
        ReportCategory.furniture => 'Furniture',
        ReportCategory.ac => 'AC / Ventilasi',
        ReportCategory.kebersihan => 'Kebersihan',
        ReportCategory.it => 'IT / Jaringan',
        ReportCategory.lainnya => 'Lainnya',
      };

  static ReportCategory fromString(String? value) {
    return ReportCategory.values.firstWhere(
      (e) => e.name == value,
      orElse: () => ReportCategory.lainnya,
    );
  }
}
