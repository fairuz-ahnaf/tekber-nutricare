// Model NutriPlate mengikuti DBML: stan, menus, menu_alergen,
// menu_opsi_pesan, menu_ratings (view ulasan_menu untuk nama pengulas).
class Stan {
  final int id;
  final String nama;
  final String namaPenjual;
  final String lokasiKantin;
  final String blok;
  final String nomorStan;
  final String jamBuka; // "07:00:00"
  final String jamTutup;

  const Stan({
    required this.id,
    required this.nama,
    required this.namaPenjual,
    required this.lokasiKantin,
    required this.blok,
    required this.nomorStan,
    required this.jamBuka,
    required this.jamTutup,
  });

  bool isBuka(DateTime sekarang) {
    final buka = _menit(jamBuka);
    final tutup = _menit(jamTutup);
    final kini = sekarang.hour * 60 + sekarang.minute;
    return kini >= buka && kini < tutup;
  }

  static int _menit(String jam) {
    final bagian = jam.split(':');
    return int.parse(bagian[0]) * 60 + int.parse(bagian[1]);
  }

  factory Stan.fromMap(Map<String, dynamic> map) => Stan(
    id: (map['id'] as num).toInt(),
    nama: map['nama'] as String,
    namaPenjual: (map['nama_penjual'] as String?) ?? '',
    lokasiKantin: (map['lokasi_kantin'] as String?) ?? '',
    blok: (map['blok'] as String?) ?? '',
    nomorStan: (map['nomor_stan'] as String?) ?? '',
    jamBuka: (map['jam_buka'] as String?) ?? '00:00:00',
    jamTutup: (map['jam_tutup'] as String?) ?? '23:59:00',
  );
}

class MenuAlergen {
  final int alergenId;
  final String nama;
  final String keterangan;

  const MenuAlergen({
    required this.alergenId,
    required this.nama,
    required this.keterangan,
  });

  factory MenuAlergen.fromMap(Map<String, dynamic> map) => MenuAlergen(
    alergenId: (map['alergen_id'] as num).toInt(),
    nama: (map['alergen'] as Map<String, dynamic>?)?['nama'] as String? ??
        (map['nama_alergen'] as String?) ??
        '',
    keterangan: (map['keterangan'] as String?) ?? '',
  );
}

class OpsiPesan {
  final int id;
  final String label;

  const OpsiPesan({required this.id, required this.label});

  factory OpsiPesan.fromMap(Map<String, dynamic> map) => OpsiPesan(
    id: (map['id'] as num).toInt(),
    label: map['label'] as String,
  );
}

class Menu {
  final int id;
  final Stan stan;
  final String nama;
  final String deskripsi;
  final String kategori; // sarapan / makan_siang / makan_malam / semua
  final int harga;
  final String porsi;
  final double kalori;
  final double karboG;
  final double proteinG;
  final double lemakG;
  final double? seratG;
  final List<String> komposisi;
  final String sumberGizi;
  final List<MenuAlergen> alergen;
  final List<OpsiPesan> opsiPesan;
  final double ratingRataRata;
  final int jumlahUlasan;

  const Menu({
    required this.id,
    required this.stan,
    required this.nama,
    this.deskripsi = '',
    this.kategori = 'semua',
    required this.harga,
    this.porsi = 'Porsi normal',
    required this.kalori,
    this.karboG = 0,
    this.proteinG = 0,
    this.lemakG = 0,
    this.seratG,
    this.komposisi = const [],
    this.sumberGizi = 'TKPI',
    this.alergen = const [],
    this.opsiPesan = const [],
    this.ratingRataRata = 0,
    this.jumlahUlasan = 0,
  });

  // K10: "Tinggi Protein" = protein >= 20 g per porsi.
  bool get isTinggiProtein => proteinG >= 20;

  // Alergen menu yang cocok dengan alergi pengguna (H-08).
  List<MenuAlergen> alergenCocok(List<String> alergiUser) => alergen
      .where(
        (a) => alergiUser.any(
          (u) => u.toLowerCase() == a.nama.toLowerCase(),
        ),
      )
      .toList();

  bool berisikoUntuk(List<String> alergiUser) =>
      alergenCocok(alergiUser).isNotEmpty;

  double kaloriUntuk(double porsi) => kalori * porsi;

  double persenAkg(int targetKalori) =>
      targetKalori <= 0 ? 0 : kalori / targetKalori * 100;

  Menu copyWith({double? ratingRataRata, int? jumlahUlasan}) => Menu(
    id: id,
    stan: stan,
    nama: nama,
    deskripsi: deskripsi,
    kategori: kategori,
    harga: harga,
    porsi: porsi,
    kalori: kalori,
    karboG: karboG,
    proteinG: proteinG,
    lemakG: lemakG,
    seratG: seratG,
    komposisi: komposisi,
    sumberGizi: sumberGizi,
    alergen: alergen,
    opsiPesan: opsiPesan,
    ratingRataRata: ratingRataRata ?? this.ratingRataRata,
    jumlahUlasan: jumlahUlasan ?? this.jumlahUlasan,
  );

  // Mapping dari query Supabase:
  // menus.select('*, stan(*), menu_alergen(*, alergen(nama)),
  //   menu_opsi_pesan(*)')
  //
  // Rata-rata & jumlah ulasan TIDAK dihitung dari baris menu_ratings mentah:
  // RLS hanya mengembalikan rating milik user yang login. Nilai agregat
  // berasal dari view `ringkasan_rating_menu` (kolom rata_rating &
  // jumlah_ulasan) dan digabungkan oleh repository lewat copyWith.
  factory Menu.fromMap(Map<String, dynamic> map) {
    return Menu(
      id: (map['id'] as num).toInt(),
      stan: Stan.fromMap(
        (map['stan'] as Map<String, dynamic>?) ?? const {},
      ),
      nama: map['nama'] as String,
      deskripsi: (map['deskripsi'] as String?) ?? '',
      kategori: (map['kategori'] as String?) ?? 'semua',
      harga: (map['harga'] as num).toInt(),
      porsi: (map['porsi'] as String?) ?? 'Porsi normal',
      kalori: (map['kalori'] as num).toDouble(),
      karboG: ((map['karbo_g'] as num?) ?? 0).toDouble(),
      proteinG: ((map['protein_g'] as num?) ?? 0).toDouble(),
      lemakG: ((map['lemak_g'] as num?) ?? 0).toDouble(),
      seratG: (map['serat_g'] as num?)?.toDouble(),
      komposisi: ((map['komposisi'] as String?) ?? '')
          .split('\n')
          .where((b) => b.trim().isNotEmpty)
          .toList(),
      sumberGizi: (map['sumber_gizi'] as String?) ?? 'TKPI',
      alergen: (map['menu_alergen'] as List<dynamic>? ?? [])
          .map((a) => MenuAlergen.fromMap(a as Map<String, dynamic>))
          .toList(),
      opsiPesan: (map['menu_opsi_pesan'] as List<dynamic>? ?? [])
          .map((o) => OpsiPesan.fromMap(o as Map<String, dynamic>))
          .toList(),
      ratingRataRata: ((map['rata_rating'] as num?) ?? 0).toDouble(),
      jumlahUlasan: ((map['jumlah_ulasan'] as num?) ?? 0).toInt(),
    );
  }
}

// Satu baris view `ulasan_menu`.
class MenuReview {
  final int id;
  final int menuId;
  final String namaTampil;
  final int rating;
  final String? ulasan;
  final DateTime createdAt;
  final bool milikSaya;

  const MenuReview({
    required this.id,
    required this.menuId,
    required this.namaTampil,
    required this.rating,
    this.ulasan,
    required this.createdAt,
    this.milikSaya = false,
  });

  factory MenuReview.fromMap(Map<String, dynamic> map) => MenuReview(
    id: (map['id'] as num).toInt(),
    menuId: (map['menu_id'] as num).toInt(),
    namaTampil: (map['nama_tampil'] as String?) ?? 'Mahasiswa ITS',
    rating: (map['rating'] as num).toInt(),
    ulasan: map['ulasan'] as String?,
    createdAt:
        DateTime.tryParse((map['created_at'] as String?) ?? '') ??
        DateTime.now(),
    milikSaya: (map['milik_saya'] as bool?) ?? false,
  );
}

// Satu baris food_diary yang dicatat dari NutriPlate (sumber='nutriplate').
class DiaryEntry {
  final int id;
  final int? menuId;
  final String namaMakanan;
  final String waktuMakan;
  final DateTime tanggal;
  final double porsi;
  final double kalori;
  final double karboG;
  final double proteinG;
  final double lemakG;
  final String? catatan;
  final String sumber;

  const DiaryEntry({
    required this.id,
    this.menuId,
    required this.namaMakanan,
    required this.waktuMakan,
    required this.tanggal,
    this.porsi = 1,
    required this.kalori,
    this.karboG = 0,
    this.proteinG = 0,
    this.lemakG = 0,
    this.catatan,
    this.sumber = 'nutriplate',
  });

  Map<String, dynamic> toMap(String mahasiswaId) => {
    'mahasiswa_id': mahasiswaId,
    'tanggal': tanggal.toIso8601String().substring(0, 10),
    'waktu_makan': waktuMakan,
    'sumber': sumber,
    'menu_id': menuId,
    'nama_makanan': namaMakanan,
    'porsi': porsi,
    'kalori': kalori,
    'karbo_g': karboG,
    'protein_g': proteinG,
    'lemak_g': lemakG,
    'catatan': catatan,
  };
}
