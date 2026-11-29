class TumbuhDalamKasih {
  final int id;
  final String tanggalUtc;
  final String judul;
  final String refleksi;
  final String referensiAyat;
  final String gambarAsset;

  const TumbuhDalamKasih({
    required this.id,
    required this.tanggalUtc,
    required this.judul,
    required this.refleksi,
    required this.referensiAyat,
    required this.gambarAsset,
  });

  factory TumbuhDalamKasih.fromJson(Map<String, dynamic> json) {
    return TumbuhDalamKasih(
      id: json['id'] as int,
      tanggalUtc: json['tanggal_utc'] as String,
      judul: (json['judul'] ?? json['judul_sementara'] ?? '') as String,
      refleksi: (json['refleksi'] ?? '') as String,
      referensiAyat: (json['referensi_ayat'] ?? '') as String,
      gambarAsset: (json['gambar_asset'] ?? '') as String,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'tanggal_utc': tanggalUtc,
      'judul': judul,
      'refleksi': refleksi,
      'referensi_ayat': referensiAyat,
      'gambar_asset': gambarAsset,
    };
  }
}
