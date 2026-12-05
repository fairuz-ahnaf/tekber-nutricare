import '../models/menu.dart';

// Data contoh NutriPlate. Angka mengikuti spec layar 15/16 (backlog §5);
// makro/komposisi yang tidak ada di spec diisi estimasi wajar.
// Foto tidak disertakan (lisensi aset Figma tidak diketahui).

const _stanBuSiti = Stan(
  id: 1,
  nama: 'Depot Bu Siti',
  namaPenjual: 'Bu Siti',
  lokasiKantin: 'Kantin Pusat ITS',
  blok: 'Blok Utama',
  nomorStan: '08',
  jamBuka: '07:00:00',
  jamTutup: '16:00:00',
);

const _stanCakHar = Stan(
  id: 2,
  nama: 'Soto Cak Har',
  namaPenjual: 'Cak Har',
  lokasiKantin: 'Kantin Pusat',
  blok: 'Blok B',
  nomorStan: '05',
  jamBuka: '07:00:00',
  jamTutup: '15:00:00',
);

const _stanBuTin = Stan(
  id: 3,
  nama: 'Pecel Bu Tin',
  namaPenjual: 'Bu Tin',
  lokasiKantin: 'Kantin Pusat',
  blok: 'Blok A',
  nomorStan: '03',
  jamBuka: '06:30:00',
  jamTutup: '14:00:00',
);

const _stanBandeng = Stan(
  id: 4,
  nama: 'Dapur Bandeng',
  namaPenjual: 'Pak Joko',
  lokasiKantin: 'Kantin Pusat',
  blok: 'Blok C',
  nomorStan: '09',
  jamBuka: '10:00:00',
  jamTutup: '19:00:00',
);

const stanBuNanik = Stan(
  id: 5,
  nama: 'Depot Bu Nanik',
  namaPenjual: 'Bu Nanik',
  lokasiKantin: 'Kantin Pusat Sukolilo',
  blok: 'Blok A',
  nomorStan: '12',
  jamBuka: '07:00:00',
  jamTutup: '20:00:00',
);

// Ulasan contoh: dibuat deterministik agar rata-rata & jumlah sesuai spec
// (mis. 4,8 dengan 120 ulasan). Hanya beberapa yang punya teks ulasan.
List<MenuReview> _ulasanContoh(
  int menuId,
  int jumlah,
  DateTime sekarang, {
  double targetRataRata = 4.8,
  String? namaPertama,
  String? teksPertama,
}) {
  // Sebaran bintang 4/5 yang menghasilkan rata-rata sesuai spec.
  final jumlahEmpat = ((5 - targetRataRata) * jumlah).round();
  return List.generate(jumlah, (i) {
    return MenuReview(
      id: menuId * 1000 + i,
      menuId: menuId,
      namaTampil: i == 0 && namaPertama != null
          ? namaPertama
          : 'Mahasiswa ITS',
      rating: i > 0 && i <= jumlahEmpat ? 4 : 5,
      ulasan: i == 0 ? teksPertama : null,
      createdAt: sekarang.subtract(Duration(days: 1 + i)),
    );
  });
}

List<Menu> seedMenus(DateTime sekarang) => [
  Menu(
    id: 1,
    stan: _stanBuSiti,
    nama: 'Ayam Bakar Madu Bu Siti',
    deskripsi: 'Ayam bakar madu dengan nasi hangat & lalapan segar',
    kategori: 'makan_siang',
    harga: 18000,
    kalori: 480,
    karboG: 45,
    proteinG: 32,
    lemakG: 14,
    seratG: 3.5,
    komposisi: const [
      'Ayam Bakar Bumbu Madu',
      'Nasi Putih Hangat',
      'Lalapan Timun & Kemangi',
      'Sambal Terasi',
    ],
    ratingRataRata: 4.8,
    jumlahUlasan: 120,
  ),
  Menu(
    id: 2,
    stan: _stanCakHar,
    nama: 'Soto Ayam Lamongan Cak Har',
    deskripsi: 'Tinggi Nutrisi',
    kategori: 'makan_siang',
    harga: 16000,
    kalori: 380,
    karboG: 35,
    proteinG: 24,
    lemakG: 12,
    seratG: 2.8,
    komposisi: const [
      'Kuah Kaldu Ayam Kuning',
      'Suiran Ayam Kampung',
      'Soun & Tauge Seduh',
      'Telur Rebus (1/2 Butir)',
      'Nasi Putih',
    ],
    ratingRataRata: 4.7,
    jumlahUlasan: 96,
  ),
  Menu(
    id: 3,
    stan: _stanBuTin,
    nama: 'Nasi Pecel Madiun Bu Tin',
    deskripsi: 'Bumbu sambal kacang kental',
    kategori: 'sarapan',
    harga: 12000,
    kalori: 460,
    karboG: 62,
    proteinG: 12,
    lemakG: 18,
    seratG: 5.1,
    komposisi: const [
      'Nasi Putih',
      'Sayur Rebus (Bayam, Kacang Panjang)',
      'Bumbu Sambal Kacang Kental',
      'Tempe Goreng',
      'Peyek Kacang',
    ],
    alergen: const [
      MenuAlergen(
        alergenId: 1,
        nama: 'Kacang tanah',
        keterangan: 'Bumbu sambal kacang kental',
      ),
    ],
    ratingRataRata: 4.6,
    jumlahUlasan: 64,
  ),
  Menu(
    id: 4,
    stan: _stanBandeng,
    nama: 'Bandeng Sambal Matah',
    deskripsi: 'Tinggi protein & Omega-3',
    kategori: 'makan_malam',
    harga: 20000,
    kalori: 410,
    karboG: 30,
    proteinG: 28,
    lemakG: 16,
    seratG: 3.0,
    komposisi: const [
      'Bandeng Presto Goreng',
      'Sambal Matah Segar',
      'Nasi Putih',
      'Tumis Kangkung',
    ],
    ratingRataRata: 4.9,
    jumlahUlasan: 88,
  ),
  Menu(
    id: 5,
    stan: stanBuNanik,
    nama: 'Gado-Gado Telur & Tahu Mantap',
    deskripsi:
        'Porsi kenyang seimbang dengan sayur kukus segar & telur utuh',
    kategori: 'makan_siang',
    harga: 13000,
    porsi: '~350 g',
    kalori: 385,
    karboG: 42,
    proteinG: 18,
    lemakG: 16,
    seratG: 6.2,
    komposisi: const [
      'Tahu Goreng Rendah Minyak',
      'Tempe Kukus Mas Bagong',
      'Telur Rebus Utuh (1 Butir)',
      'Tauge Seduh & Kol Segar',
      'Timun Iris Segar',
      'Kentang Rebus & Lontong',
    ],
    alergen: const [
      MenuAlergen(
        alergenId: 1,
        nama: 'Kacang tanah',
        keterangan: 'pada bumbu saus siram',
      ),
    ],
    opsiPesan: const [
      OpsiPesan(id: 1, label: 'Saus Dipisah Sendiri'),
      OpsiPesan(id: 2, label: 'Ganti Kuah Bening Sop'),
      OpsiPesan(id: 3, label: 'Kurangi Kerupuk (Rendah Minyak)'),
    ],
    ratingRataRata: 4.8,
    jumlahUlasan: 84,
  ),
];

List<MenuReview> seedUlasan(DateTime sekarang) => [
  ..._ulasanContoh(1, 120, sekarang),
  ..._ulasanContoh(2, 96, sekarang, targetRataRata: 4.7),
  ..._ulasanContoh(3, 64, sekarang, targetRataRata: 4.6),
  ..._ulasanContoh(4, 88, sekarang, targetRataRata: 4.9),
  ..._ulasanContoh(
    5,
    84,
    sekarang,
    namaPertama: "Rian (Teknik Informatika '22)",
    teksPertama:
        'Saus kacangnya legit tapi nggak terlalu oily. Porsinya pas banget sebelum masuk lab praktikum siang!',
  ),
];

// Catatan hari ini: 440 + 600 + 240 = 1.280 kkal, sehingga sisa target
// 2.300 - 1.280 = 1.020 kkal seperti banner di spec (dihitung, K8).
List<DiaryEntry> seedDiaryHariIni(DateTime sekarang) {
  final hariIni = DateTime(sekarang.year, sekarang.month, sekarang.day);
  return [
    DiaryEntry(
      id: 1,
      namaMakanan: 'Sereal Gandum',
      waktuMakan: 'sarapan',
      tanggal: hariIni,
      kalori: 440,
      karboG: 60,
      proteinG: 20,
      lemakG: 14,
      sumber: 'manual',
    ),
    DiaryEntry(
      id: 2,
      namaMakanan: 'Nasi Pecel Madiun',
      waktuMakan: 'makan_siang',
      tanggal: hariIni,
      kalori: 600,
      karboG: 95,
      proteinG: 35,
      lemakG: 25,
      sumber: 'manual',
    ),
    DiaryEntry(
      id: 3,
      namaMakanan: 'Sup Sayur',
      waktuMakan: 'makan_malam',
      tanggal: hariIni,
      kalori: 240,
      karboG: 45,
      proteinG: 25,
      lemakG: 16,
      sumber: 'manual',
    ),
  ];
}
