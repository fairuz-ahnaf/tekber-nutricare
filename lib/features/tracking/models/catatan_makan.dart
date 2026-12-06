// Dibuat oleh Azizah Alhasna NRP 5026241186
import '../../../core/demo_session.dart';
import '../../../core/format.dart';

// Urutan grup di layar Nutri Track (kode DB food_diary.waktu_makan).
const urutanWaktuMakan = ['sarapan', 'makan_siang', 'makan_malam'];

// Satu baris tabel `food_diary` (skema 2.0) untuk layar Nutri Track.
class CatatanMakan {
  final int? id; // null = belum disimpan
  final DateTime tanggal;
  final String? jam; // "07:30" (kolom time), boleh kosong
  final String waktuMakan; // sarapan / makan_siang / makan_malam
  final String sumber; // manual / nutriplate / scan
  final int? menuId;
  final String namaMakanan;
  final double porsi;
  final String? keteranganPorsi; // contoh "1 gelas (250 ml)"
  final double kalori;
  final double karboG;
  final double proteinG;
  final double lemakG;
  final String? catatan;
  final String? namaStan; // dari menus -> stan, untuk sumber nutriplate
  final double? akurasiScan; // persen kecocokan Calorie Scan (sumber scan)

  const CatatanMakan({
    this.id,
    required this.tanggal,
    this.jam,
    required this.waktuMakan,
    this.sumber = 'manual',
    this.menuId,
    required this.namaMakanan,
    this.porsi = 1,
    this.keteranganPorsi,
    required this.kalori,
    this.karboG = 0,
    this.proteinG = 0,
    this.lemakG = 0,
    this.catatan,
    this.namaStan,
    this.akurasiScan,
  });

  factory CatatanMakan.fromMap(Map<String, dynamic> map) {
    final menu = map['menus'];
    final stan = menu is Map ? menu['stan'] : null;
    final jam = map['jam'] as String?;
    return CatatanMakan(
      id: (map['id'] as num).toInt(),
      tanggal: DateTime.parse(map['tanggal'] as String),
      jam: jam?.substring(0, 5),
      waktuMakan: map['waktu_makan'] as String,
      sumber: (map['sumber'] as String?) ?? 'manual',
      menuId: (map['menu_id'] as num?)?.toInt(),
      namaMakanan: map['nama_makanan'] as String,
      porsi: _angka(map['porsi'], 1),
      keteranganPorsi: map['keterangan_porsi'] as String?,
      kalori: _angka(map['kalori'], 0),
      karboG: _angka(map['karbo_g'], 0),
      proteinG: _angka(map['protein_g'], 0),
      lemakG: _angka(map['lemak_g'], 0),
      catatan: map['catatan'] as String?,
      namaStan: stan is Map ? stan['nama'] as String? : null,
      akurasiScan: (map['akurasi_scan'] as num?)?.toDouble(),
    );
  }

  static double _angka(Object? nilai, double bawaan) {
    if (nilai is num) return nilai.toDouble();
    if (nilai is String) return double.tryParse(nilai) ?? bawaan;
    return bawaan;
  }

  // Kolom yang boleh diubah mahasiswa (UPDATE).
  Map<String, dynamic> toUpdateMap() => {
    'tanggal': formatTanggalDb(tanggal),
    'jam': jam == null ? null : '$jam:00',
    'waktu_makan': waktuMakan,
    'nama_makanan': namaMakanan,
    'porsi': porsi,
    'keterangan_porsi': keteranganPorsi,
    'kalori': kalori,
    'karbo_g': karboG,
    'protein_g': proteinG,
    'lemak_g': lemakG,
    'catatan': catatan,
  };

  // Baris baru (INSERT). mahasiswa_id wajib sama dengan auth.uid() (RLS).
  Map<String, dynamic> toInsertMap(String mahasiswaId) => {
    ...toUpdateMap(),
    'mahasiswa_id': mahasiswaId,
    'sumber': sumber,
    'menu_id': menuId,
    'akurasi_scan': akurasiScan,
  };

  CatatanMakan copyWith({
    int? id,
    DateTime? tanggal,
    String? jam,
    String? waktuMakan,
    String? namaMakanan,
    double? porsi,
    String? keteranganPorsi,
    double? kalori,
    double? karboG,
    double? proteinG,
    double? lemakG,
    String? catatan,
  }) => CatatanMakan(
    id: id ?? this.id,
    tanggal: tanggal ?? this.tanggal,
    jam: jam ?? this.jam,
    waktuMakan: waktuMakan ?? this.waktuMakan,
    sumber: sumber,
    menuId: menuId,
    namaMakanan: namaMakanan ?? this.namaMakanan,
    porsi: porsi ?? this.porsi,
    keteranganPorsi: keteranganPorsi ?? this.keteranganPorsi,
    kalori: kalori ?? this.kalori,
    karboG: karboG ?? this.karboG,
    proteinG: proteinG ?? this.proteinG,
    lemakG: lemakG ?? this.lemakG,
    catatan: catatan ?? this.catatan,
    namaStan: namaStan,
    akurasiScan: akurasiScan,
  );

  // Badge di samping nama makanan.
  String get labelSumber => switch (sumber) {
    'nutriplate' => 'Kantin ITS',
    'scan' => 'Scan',
    _ => 'Input manual',
  };

  // Baris kecil di bawah nama: jam & asal makanan.
  String get keterangan {
    final bagian = <String>[
      if (jam != null) '${jam!.replaceAll(':', '.')} WIB',
      if (sumber == 'nutriplate') 'NutriPlate ${namaStan ?? 'Kantin ITS'}',
      if (sumber == 'scan') 'Calorie Scan AI',
      if (keteranganPorsi != null && keteranganPorsi!.isNotEmpty)
        keteranganPorsi!
      else if (porsi != 1)
        '${formatDesimal(porsi)} porsi',
    ];
    return bagian.join(' • ');
  }
}

// Target harian dari tabel mahasiswa (target_kalori, target_*_g).
class TargetGizi {
  final int kalori;
  final int karboG;
  final int proteinG;
  final int lemakG;

  const TargetGizi({
    required this.kalori,
    required this.karboG,
    required this.proteinG,
    required this.lemakG,
  });

  // Bila target makro kosong: karbo 55%, protein 15%, lemak 30% dari kalori.
  factory TargetGizi.dariKalori(int kalori) => TargetGizi(
    kalori: kalori,
    karboG: (kalori * 0.55 / 4).round(),
    proteinG: (kalori * 0.15 / 4).round(),
    lemakG: (kalori * 0.30 / 9).round(),
  );

  static final bawaan = TargetGizi.dariKalori(demoSession.targetKalori);
}

// Jumlah kalori & makro dari beberapa catatan.
class TotalGizi {
  final double kalori;
  final double karboG;
  final double proteinG;
  final double lemakG;

  const TotalGizi(this.kalori, this.karboG, this.proteinG, this.lemakG);

  factory TotalGizi.dari(Iterable<CatatanMakan> daftar) {
    var kal = 0.0, karbo = 0.0, protein = 0.0, lemak = 0.0;
    for (final c in daftar) {
      kal += c.kalori;
      karbo += c.karboG;
      protein += c.proteinG;
      lemak += c.lemakG;
    }
    return TotalGizi(kal, karbo, protein, lemak);
  }
}

// Streak = hari berturut-turut yang punya catatan, dihitung mundur dari
// [tanggal]. Kalau [tanggal] belum ada catatan, mulai dari hari sebelumnya.
int hitungStreakDari(Set<String> tanggalTercatat, DateTime tanggal) {
  var hari = DateTime(tanggal.year, tanggal.month, tanggal.day);
  if (!tanggalTercatat.contains(formatTanggalDb(hari))) {
    hari = hari.subtract(const Duration(days: 1));
  }
  var streak = 0;
  while (tanggalTercatat.contains(formatTanggalDb(hari))) {
    streak++;
    hari = DateTime(hari.year, hari.month, hari.day - 1);
  }
  return streak;
}
