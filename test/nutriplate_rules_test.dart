import 'package:flutter_test/flutter_test.dart';
import 'package:nutricare/features/nutriplate/data/in_memory_nutriplate_repository.dart';
import 'package:nutricare/features/nutriplate/data/menu_rules.dart';
import 'package:nutricare/features/nutriplate/data/nutriplate_seed.dart';

void main() {
  final sekarang = DateTime(2026, 12, 5, 12);
  final menus = seedMenus(sekarang);
  const alergi = ['Kacang tanah'];

  group('Filter alergen (H-08/K1)', () {
    test('menu kacang disembunyikan saat toggle mati', () {
      final hasil = saringMenus(menus, alergiUser: alergi);
      expect(hasil.any((m) => m.nama.contains('Pecel')), isFalse);
      expect(hasil.any((m) => m.nama.contains('Gado-Gado')), isFalse);
      expect(hasil.length, 3);
    });

    test('toggle tampilkan berisiko memunculkan menu kacang', () {
      final hasil = saringMenus(
        menus,
        alergiUser: alergi,
        tampilkanBerisiko: true,
      );
      expect(hasil.length, 5);
      final pecel = hasil.firstWhere((m) => m.nama.contains('Pecel'));
      expect(pecel.berisikoUntuk(alergi), isTrue);
      expect(pecel.alergenCocok(alergi).first.nama, 'Kacang tanah');
    });

    test('bebas alergen membuang semua menu dengan alergen', () {
      final hasil = saringMenus(
        menus,
        alergiUser: alergi,
        tampilkanBerisiko: true,
        bebasAlergen: true,
      );
      expect(hasil.every((m) => m.alergen.isEmpty), isTrue);
    });

    test('tinggi protein = protein >= 20 g (K10)', () {
      final hasil = saringMenus(menus, alergiUser: alergi, tinggiProtein: true);
      expect(hasil.every((m) => m.proteinG >= 20), isTrue);
      expect(hasil.length, 3);
    });

    test('pencarian tanpa hasil mengembalikan list kosong', () {
      final hasil = saringMenus(menus, alergiUser: alergi, query: 'zzz');
      expect(hasil, isEmpty);
    });

    test('filter kategori makan siang', () {
      final hasil = saringMenus(menus, alergiUser: alergi, kategori: 'makan_siang');
      expect(hasil.map((m) => m.id).toList(), [1, 2]);
    });
  });

  group('Rekomendasi (K9)', () {
    test('protein tertinggi yang muat sisa kalori', () {
      final aman = saringMenus(menus, alergiUser: alergi);
      final rekomendasi = pilihRekomendasi(aman, 1020);
      expect(rekomendasi?.nama, 'Ayam Bakar Madu Bu Siti');
    });

    test('fallback rating tertinggi bila tidak ada yang muat', () {
      final aman = saringMenus(menus, alergiUser: alergi);
      final rekomendasi = pilihRekomendasi(aman, 100);
      expect(rekomendasi?.nama, 'Bandeng Sambal Matah');
    });

    test('kandidat kosong -> null', () {
      expect(pilihRekomendasi(const [], 1000), isNull);
    });
  });

  group('InMemoryNutriPlateRepository', () {
    test('hitung porsi: nutrisi dikali porsi & opsi masuk catatan', () async {
      final repo = InMemoryNutriPlateRepository(sekarang: sekarang);
      final gado = menus.firstWhere((m) => m.id == 5);
      await repo.catatKeDiary(
        menu: gado,
        porsi: 2,
        waktuMakan: 'makan_siang',
        catatan: 'Saus Dipisah Sendiri',
        sekarang: sekarang,
      );
      final entry = repo.diary.last;
      expect(entry.kalori, 770);
      expect(entry.proteinG, 36);
      expect(entry.karboG, 84);
      expect(entry.lemakG, 32);
      expect(entry.catatan, 'Saus Dipisah Sendiri');
      expect(entry.sumber, 'nutriplate');
      expect(entry.menuId, 5);
    });

    test('sisa kalori dihitung dari target - catatan hari ini (K8)', () async {
      final repo = InMemoryNutriPlateRepository(sekarang: sekarang);
      expect(await repo.totalKaloriHariIni(tanggal: sekarang), 1280);
      final gado = menus.firstWhere((m) => m.id == 5);
      await repo.catatKeDiary(
        menu: gado,
        porsi: 1,
        waktuMakan: 'makan_siang',
        sekarang: sekarang,
      );
      expect(await repo.totalKaloriHariIni(tanggal: sekarang), 1665);
    });

    test('upsert ulasan: kirim kedua update, bukan menambah baris', () async {
      final repo = InMemoryNutriPlateRepository(sekarang: sekarang);
      final awal = await repo.ambilUlasan(5);
      expect(awal.length, 84);

      await repo.kirimUlasan(menuId: 5, rating: 4, ulasan: 'Enak');
      var sesudah = await repo.ambilUlasan(5);
      expect(sesudah.length, 85);
      expect(sesudah.first.milikSaya, isTrue);
      expect(sesudah.first.ulasan, 'Enak');

      await repo.kirimUlasan(menuId: 5, rating: 2, ulasan: 'Biasa saja');
      sesudah = await repo.ambilUlasan(5);
      expect(sesudah.length, 85, reason: 'tidak boleh menambah baris');
      expect(sesudah.first.rating, 2);
      expect(sesudah.first.ulasan, 'Biasa saja');
      expect(
        sesudah.where((u) => u.milikSaya).length,
        1,
        reason: 'satu ulasan per user per menu',
      );

      // Rata-rata ikut berubah pada daftar menu.
      final daftar = await repo.ambilMenus();
      final gado = daftar.firstWhere((m) => m.id == 5);
      expect(gado.jumlahUlasan, 85);
      expect(gado.ratingRataRata, lessThan(4.8));
    });
  });
}
