class CampusModel {
  final String id;
  final String nama;
  final String kota;
  final List<String> domains;

  const CampusModel({
    required this.id,
    required this.nama,
    required this.kota,
    required this.domains,
  });

  factory CampusModel.fromMap(String id, Map<String, dynamic> map) {
    return CampusModel(
      id: id,
      nama: (map['nama'] ?? '') as String,
      kota: (map['kota'] ?? '') as String,
      domains: (map['domains'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'nama': nama,
      'kota': kota,
      'domains': domains,
    };
  }
}
