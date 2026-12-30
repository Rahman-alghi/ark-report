class BuildingModel {
  final String id;
  final String campusId;
  final String nama;

  const BuildingModel({
    required this.id,
    required this.campusId,
    required this.nama,
  });

  factory BuildingModel.fromMap(String id, Map<String, dynamic> map) {
    return BuildingModel(
      id: id,
      campusId: (map['campusId'] ?? '') as String,
      nama: (map['nama'] ?? '') as String,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'campusId': campusId,
      'nama': nama,
    };
  }
}
