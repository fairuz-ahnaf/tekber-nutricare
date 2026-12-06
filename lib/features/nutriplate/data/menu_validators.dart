// Dibuat oleh Muhammad Fairuz Ahnaf (NRP 5026241169)
//
// Validasi & parsing formulir menu. Fungsi murni supaya mudah dites.
// Batas angka mengikuti tipe kolom tabel `menus`
// (kalori numeric(6,1), makro numeric(5,1), harga integer >= 0).

const kategoriMenu = {
  'semua': 'Semua waktu',
  'sarapan': 'Sarapan',
  'makan_siang': 'Makan siang',
  'makan_malam': 'Makan malam',
};

// "3,5" / "3.5" -> 3.5; teks tidak valid -> null.
double? parseAngka(String? teks) {
  final bersih = (teks ?? '').trim().replaceAll(',', '.');
  if (bersih.isEmpty) return null;
  return double.tryParse(bersih);
}

String? validasiNamaMenu(String? nilai) {
  final teks = (nilai ?? '').trim();
  if (teks.isEmpty) return 'Nama menu wajib diisi';
  if (teks.length < 3) return 'Nama menu minimal 3 karakter';
  if (teks.length > 100) return 'Nama menu maksimal 100 karakter';
  return null;
}

String? validasiHarga(String? nilai) {
  final teks = (nilai ?? '').trim();
  if (teks.isEmpty) return 'Harga wajib diisi';
  final angka = int.tryParse(teks);
  if (angka == null) return 'Harga harus berupa bilangan bulat';
  if (angka < 0) return 'Harga tidak boleh negatif';
  if (angka > 1000000) return 'Harga terlalu besar';
  return null;
}

// Angka desimal >= 0 dan < batas. Bila [wajib] false, kosong dianggap valid.
String? validasiAngka(
  String? nilai, {
  required String label,
  required double batas,
  bool wajib = true,
}) {
  final teks = (nilai ?? '').trim();
  if (teks.isEmpty) return wajib ? '$label wajib diisi' : null;
  final angka = parseAngka(teks);
  if (angka == null) return '$label harus berupa angka';
  if (angka < 0) return '$label tidak boleh negatif';
  if (angka >= batas) return '$label terlalu besar';
  return null;
}

String? validasiKalori(String? nilai) =>
    validasiAngka(nilai, label: 'Kalori', batas: 100000);

String? validasiMakro(String? nilai, String label, {bool wajib = true}) =>
    validasiAngka(nilai, label: label, batas: 10000, wajib: wajib);

// Komposisi diketik satu bahan per baris -> daftar tanpa baris kosong.
List<String> pecahKomposisi(String teks) => teks
    .split('\n')
    .map((b) => b.trim())
    .where((b) => b.isNotEmpty)
    .toList();