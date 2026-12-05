import '../models/menu.dart';

// Aturan filter & rekomendasi NutriPlate (H-08/K1, K9, K10).
// Fungsi murni supaya mudah dites tanpa Flutter.

List<Menu> saringMenus(
  List<Menu> menus, {
  required List<String> alergiUser,
  String query = '',
  String kategori = 'semua',
  bool tinggiProtein = false,
  bool bebasAlergen = false,
  bool tampilkanBerisiko = false,
}) {
  final q = query.trim().toLowerCase();
  return menus.where((menu) {
    final berisiko = menu.berisikoUntuk(alergiUser);
    // K1: menu beralergen disembunyikan kecuali toggle aktif.
    if (berisiko && !tampilkanBerisiko) return false;
    if (q.isNotEmpty && !menu.nama.toLowerCase().contains(q)) return false;
    if (kategori != 'semua' &&
        menu.kategori != 'semua' &&
        menu.kategori != kategori) {
      return false;
    }
    if (tinggiProtein && !menu.isTinggiProtein) return false;
    if (bebasAlergen && menu.alergen.isNotEmpty) return false;
    return true;
  }).toList();
}

// K9: menu aman dengan kalori <= sisa kalori, protein tertinggi dulu.
// Jika tidak ada yang muat, pilih rating tertinggi dari menu aman.
// `kandidat` harus sudah difilter aman (tanpa alergen pengguna).
Menu? pilihRekomendasi(List<Menu> kandidat, double sisaKalori) {
  final aman = [...kandidat];
  if (aman.isEmpty) return null;
  final muat = aman.where((m) => m.kalori <= sisaKalori).toList();
  if (muat.isNotEmpty) {
    muat.sort((a, b) => b.proteinG.compareTo(a.proteinG));
    return muat.first;
  }
  final salinan = [...aman]..sort((a, b) {
    final banding = b.ratingRataRata.compareTo(a.ratingRataRata);
    return banding != 0 ? banding : b.proteinG.compareTo(a.proteinG);
  });
  return salinan.first;
}
