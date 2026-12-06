// Dibuat oleh Azizah Alhasna NRP 5026241186
import '../../nutriplate/models/menu.dart';

// Hasil deteksi Calorie Scan: menu kantin yang paling cocok dengan foto.
class HasilScan {
  final Menu menu;

  // Persen kecocokan dari mesin AI. null = nama dikoreksi manual.
  final double? akurasi;

  const HasilScan({required this.menu, this.akurasi});
}

// Kontrak mesin pengenal makanan. Halaman Calorie Scan hanya bergantung pada
// interface ini, jadi mesin demo bisa diganti AI sungguhan tanpa mengubah UI.
abstract interface class CalorieScanEngine {
  // [kandidat] = daftar menu kantin (NutriPlate) yang bisa dikenali.
  Future<HasilScan> pindai(List<Menu> kandidat);
}

// Mesin DEMO: belum ada kamera & model AI, jadi hasilnya diambil dari daftar
// menu kantin (sesuai desain: Gado-Gado Telur & Tahu, akurasi 96%).
class DemoCalorieScanEngine implements CalorieScanEngine {
  final Duration lama;

  const DemoCalorieScanEngine({this.lama = const Duration(milliseconds: 1200)});

  @override
  Future<HasilScan> pindai(List<Menu> kandidat) async {
    if (kandidat.isEmpty) {
      throw StateError('Belum ada data menu kantin untuk dicocokkan.');
    }
    await Future<void>.delayed(lama);
    final menu = kandidat.firstWhere(
      (m) => m.nama.toLowerCase().contains('gado'),
      orElse: () => kandidat.first,
    );
    return HasilScan(menu: menu, akurasi: 96);
  }
}
