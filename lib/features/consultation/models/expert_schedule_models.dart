// Dibuat oleh Muhammad Fairuz Ahnaf (NRP 5026241169)
//
// Model & aturan jadwal untuk portal Ahli Gizi: Homepage, Kelola Jadwal.
// Mengikuti tabel jadwal_ahli_gizi dan reservasi (skema 2.0).

/// Maksimal 3 sesi per hari (check `sesi between 1 and 3` di database).
const maksSesiPerHari = 3;

/// Jam standar tiap sesi (45 menit), sesuai desain 09-kelola-jadwal.
const jamSesiStandar = <int, (String, String)>{
  1: ('09:00:00', '09:45:00'),
  2: ('13:00:00', '13:45:00'),
  3: ('15:30:00', '16:15:00'),
};

/// Nilai kolom `platform` -> label tampilan.
const platformJadwal = <String, String>{
  'zoom': 'Zoom Meeting',
  'google_meet': 'Google Meet',
  'tatap_muka': 'Tatap muka',
};

String labelPlatform(String? platform) =>
    platformJadwal[platform] ??
    ((platform == null || platform.isEmpty) ? 'Online' : platform);

/// "09:00:00" -> "09.00".
String jamPendek(String jam) => jam.substring(0, 5).replaceAll(':', '.');

/// "09.00–09.45 WIB".
String rentangJam(String mulai, String selesai) =>
    '${jamPendek(mulai)}–${jamPendek(selesai)} WIB';

DateTime hanyaTanggal(DateTime d) => DateTime(d.year, d.month, d.day);

String kunciTanggal(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// "Besok · Sesi 2 (13.00 WIB)" / "Hari ini · ..." / "2 Des · ...".
String labelHariSesi(DateTime tanggal, int sesi, String jamMulai, DateTime sekarang) {
  final selisih = hanyaTanggal(tanggal).difference(hanyaTanggal(sekarang)).inDays;
  const bulan = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];
  final hari = switch (selisih) {
    0 => 'Hari ini',
    1 => 'Besok',
    _ => '${tanggal.day} ${bulan[tanggal.month - 1]}',
  };
  return '$hari · Sesi $sesi (${jamPendek(jamMulai)} WIB)';
}

/// "Selamat pagi" / siang / sore / malam menurut jam.
String sapaanWaktu(DateTime sekarang) {
  final h = sekarang.hour;
  if (h < 11) return 'Selamat pagi';
  if (h < 15) return 'Selamat siang';
  if (h < 18) return 'Selamat sore';
  return 'Selamat malam';
}

/// "dr. Sari Wulandari" -> "dr. Sari"; "Dimas Pratama" -> "Dimas".
String namaSapaan(String namaLengkap) {
  final kata = namaLengkap.trim().split(RegExp(r'\s+'));
  if (kata.length >= 2 && kata.first.endsWith('.')) {
    return '${kata[0]} ${kata[1]}';
  }
  return kata.first;
}

/// Mahasiswa yang memesan sebuah slot.
class SlotPemesan {
  final int reservasiId;
  final String status;
  final String nama;
  final String prodi;

  const SlotPemesan({
    required this.reservasiId,
    required this.status,
    required this.nama,
    this.prodi = '',
  });

  /// "Raka Adiputra" -> "Raka A."
  String get namaSingkat {
    final kata = nama.trim().split(RegExp(r'\s+'));
    return kata.length < 2 ? nama : '${kata.first} ${kata[1][0]}.';
  }
}

/// Satu baris jadwal_ahli_gizi + pemesannya (bila ada).
class ExpertSlot {
  final int id;
  final DateTime tanggal;
  final int sesi;
  final String jamMulai;
  final String jamSelesai;
  final String platform;
  final bool aktif;
  final SlotPemesan? pemesan;

  const ExpertSlot({
    required this.id,
    required this.tanggal,
    required this.sesi,
    required this.jamMulai,
    required this.jamSelesai,
    this.platform = 'zoom',
    this.aktif = true,
    this.pemesan,
  });

  bool get terisi => pemesan != null;

  /// Slot yang sudah dipesan terkunci: tidak boleh dinonaktifkan / dihapus.
  bool get terkunci => terisi;

  /// 'terisi' | 'tersedia' | 'nonaktif'
  String get status => terisi ? 'terisi' : (aktif ? 'tersedia' : 'nonaktif');

  ExpertSlot copyWith({String? platform, bool? aktif, SlotPemesan? pemesan}) =>
      ExpertSlot(
        id: id,
        tanggal: tanggal,
        sesi: sesi,
        jamMulai: jamMulai,
        jamSelesai: jamSelesai,
        platform: platform ?? this.platform,
        aktif: aktif ?? this.aktif,
        pemesan: pemesan ?? this.pemesan,
      );
}

/// Baris sesi / permintaan di Homepage ahli gizi.
class ExpertSessionItem {
  final int reservasiId;
  final String studentId;
  final String nama;
  final String prodi;
  final String? topik;
  final String status;
  final DateTime tanggal;
  final int sesi;
  final String jamMulai;
  final String jamSelesai;

  const ExpertSessionItem({
    required this.reservasiId,
    required this.studentId,
    required this.nama,
    this.prodi = '',
    this.topik,
    required this.status,
    required this.tanggal,
    required this.sesi,
    required this.jamMulai,
    required this.jamSelesai,
  });
}

/// Seluruh data Homepage ahli gizi.
class ExpertHomeData {
  final String namaLengkap;
  final String gelar;
  final String instansi;
  final List<ExpertSessionItem> hariIni;
  final List<ExpertSessionItem> permintaan;

  const ExpertHomeData({
    required this.namaLengkap,
    this.gelar = '',
    this.instansi = '',
    this.hariIni = const [],
    this.permintaan = const [],
  });

  String get subJudul => [gelar, instansi].where((e) => e.isNotEmpty).join(' · ');
}

/// Nomor sesi terkecil yang masih kosong (1..3), atau null bila penuh.
int? sesiKosongBerikutnya(List<ExpertSlot> slotHari) {
  final dipakai = slotHari.map((s) => s.sesi).toSet();
  for (var s = 1; s <= maksSesiPerHari; s++) {
    if (!dipakai.contains(s)) return s;
  }
  return null;
}

/// Pesan error bila slot baru tidak boleh dibuat, atau null bila boleh.
String? validasiTambahSlot({
  required List<ExpertSlot> slotHari,
  required DateTime tanggal,
  required int sesi,
  required DateTime sekarang,
}) {
  if (hanyaTanggal(tanggal).isBefore(hanyaTanggal(sekarang))) {
    return 'Tanggal yang sudah lewat tidak bisa diberi sesi baru.';
  }
  if (sesi < 1 || sesi > maksSesiPerHari) return 'Sesi harus 1 sampai $maksSesiPerHari.';
  if (slotHari.length >= maksSesiPerHari) {
    return 'Maksimal $maksSesiPerHari sesi konsultasi per hari.';
  }
  if (slotHari.any((s) => s.sesi == sesi)) return 'Sesi $sesi sudah ada di hari ini.';
  return null;
}