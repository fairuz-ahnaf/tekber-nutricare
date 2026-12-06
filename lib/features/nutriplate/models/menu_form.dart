// Dibuat oleh Muhammad Fairuz Ahnaf (NRP 5026241169)
//
// Data formulir CRUD menu (halaman Kelola Menu NutriPlate).
// Dipisah dari menu.dart supaya model baca (Menu) tidak berubah.
import 'menu.dart';

// Satu baris tabel `alergen` (master alergen) untuk pilihan di formulir.
class AlergenOption {
  final int id;
  final String nama;

  const AlergenOption({required this.id, required this.nama});

  factory AlergenOption.fromMap(Map<String, dynamic> map) => AlergenOption(
    id: (map['id'] as num).toInt(),
    nama: map['nama'] as String,
  );
}

// Satu baris `menu_alergen` yang akan disimpan.
class MenuAlergenForm {
  final int alergenId;
  final String keterangan;

  const MenuAlergenForm({required this.alergenId, this.keterangan = ''});
}

// Isi formulir tambah/ubah menu. Nama kolom mengikuti tabel `menus`.
class MenuForm {
  final int stanId;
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
  final List<MenuAlergenForm> alergen;
  final List<String> opsiPesan;

  const MenuForm({
    required this.stanId,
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
  });

  // Mengisi formulir dari menu yang sudah ada (mode ubah).
  factory MenuForm.dariMenu(Menu menu) => MenuForm(
    stanId: menu.stan.id,
    nama: menu.nama,
    deskripsi: menu.deskripsi,
    kategori: menu.kategori,
    harga: menu.harga,
    porsi: menu.porsi,
    kalori: menu.kalori,
    karboG: menu.karboG,
    proteinG: menu.proteinG,
    lemakG: menu.lemakG,
    seratG: menu.seratG,
    komposisi: menu.komposisi,
    sumberGizi: menu.sumberGizi,
    alergen: [
      for (final a in menu.alergen)
        MenuAlergenForm(alergenId: a.alergenId, keterangan: a.keterangan),
    ],
    opsiPesan: [for (final o in menu.opsiPesan) o.label],
  );

  // Kolom tabel `menus` (tanpa created_by / updated_at; diisi repository).
  Map<String, dynamic> toMenuMap() => {
    'stan_id': stanId,
    'nama': nama.trim(),
    'deskripsi': deskripsi.trim().isEmpty ? null : deskripsi.trim(),
    'kategori': kategori,
    'harga': harga,
    'porsi': porsi.trim().isEmpty ? 'Porsi normal' : porsi.trim(),
    'kalori': kalori,
    'karbo_g': karboG,
    'protein_g': proteinG,
    'lemak_g': lemakG,
    'serat_g': seratG,
    'komposisi': komposisi.isEmpty ? null : komposisi.join('\n'),
    'sumber_gizi': sumberGizi.trim().isEmpty ? 'TKPI' : sumberGizi.trim(),
  };
}