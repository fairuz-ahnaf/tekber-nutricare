// Dibuat oleh Muhammad Fairuz Ahnaf (NRP 5026241169)
//
// Tes CRUD data menu NutriPlate: validasi, repository memory, dan halaman.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutricare/core/theme.dart';
import 'package:nutricare/features/nutriplate/data/in_memory_nutriplate_repository.dart';
import 'package:nutricare/features/nutriplate/data/menu_validators.dart';
import 'package:nutricare/features/nutriplate/models/menu_form.dart';
import 'package:nutricare/features/nutriplate/pages/kelola_menu_page.dart';
import 'package:nutricare/features/nutriplate/pages/nutriplate_page.dart';

const _formContoh = MenuForm(
  stanId: 1,
  nama: 'Nasi Ayam Geprek',
  deskripsi: '',
  kategori: 'makan_siang',
  harga: 15000,
  kalori: 520,
  karboG: 55,
  proteinG: 28,
  lemakG: 20,
  komposisi: ['Nasi putih', 'Ayam geprek'],
  alergen: [MenuAlergenForm(alergenId: 6, keterangan: 'Tepung telur')],
  opsiPesan: ['Sambal dipisah'],
);

Future<void> _pump(WidgetTester tester, Widget halaman) async {
  tester.view.physicalSize = const Size(500, 4000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(theme: buildAppTheme(), home: halaman));
  await tester.pumpAndSettle();
}

void main() {
  group('Validasi formulir menu', () {
    test('nama menu', () {
      expect(validasiNamaMenu(''), 'Nama menu wajib diisi');
      expect(validasiNamaMenu('ab'), 'Nama menu minimal 3 karakter');
      expect(validasiNamaMenu('Soto Ayam'), isNull);
    });

    test('harga harus bilangan bulat >= 0', () {
      expect(validasiHarga(''), isNotNull);
      expect(validasiHarga('12,5'), isNotNull);
      expect(validasiHarga('-1'), isNotNull);
      expect(validasiHarga('18000'), isNull);
    });

    test('angka gizi menerima koma desimal', () {
      expect(parseAngka('3,5'), 3.5);
      expect(validasiKalori('480'), isNull);
      expect(validasiKalori('abc'), isNotNull);
      expect(validasiKalori('100000'), isNotNull);
      expect(validasiMakro('', 'Serat', wajib: false), isNull);
      expect(validasiMakro('', 'Karbo'), isNotNull);
    });

    test('komposisi dipecah per baris tanpa baris kosong', () {
      expect(pecahKomposisi('Nasi\n\n  Ayam  \n'), ['Nasi', 'Ayam']);
    });

    test('MenuForm.toMenuMap memetakan kolom tabel menus', () {
      final map = _formContoh.toMenuMap();
      expect(map['stan_id'], 1);
      expect(map['deskripsi'], isNull);
      expect(map['komposisi'], 'Nasi putih\nAyam geprek');
      expect(map['sumber_gizi'], 'TKPI');
    });
  });

  group('InMemoryNutriPlateRepository CRUD menu', () {
    test('buatMenu menambah menu lengkap dengan alergen & opsi', () async {
      final repo = InMemoryNutriPlateRepository();
      final awal = (await repo.ambilMenus()).length;
      final baru = await repo.buatMenu(_formContoh);

      expect((await repo.ambilMenus()).length, awal + 1);
      expect(baru.nama, 'Nasi Ayam Geprek');
      expect(baru.alergen.single.nama, 'Telur');
      expect(baru.opsiPesan.single.label, 'Sambal dipisah');
      expect(baru.stan.id, 1);
    });

    test('ubahMenu mengganti isi tanpa mengubah id / jumlah menu', () async {
      final repo = InMemoryNutriPlateRepository();
      final baru = await repo.buatMenu(_formContoh);
      final jumlah = (await repo.ambilMenus()).length;

      await repo.ubahMenu(
        baru.id,
        const MenuForm(
          stanId: 2,
          nama: 'Nasi Ayam Geprek Jumbo',
          harga: 18000,
          kalori: 640,
        ),
      );
      final menus = await repo.ambilMenus();
      final diubah = menus.firstWhere((m) => m.id == baru.id);
      expect(menus.length, jumlah);
      expect(diubah.nama, 'Nasi Ayam Geprek Jumbo');
      expect(diubah.stan.id, 2);
      expect(diubah.alergen, isEmpty);
    });

    test('hapusMenu menghilangkan menu dari katalog', () async {
      final repo = InMemoryNutriPlateRepository();
      await repo.hapusMenu(1);
      final menus = await repo.ambilMenus();
      expect(menus.any((m) => m.id == 1), isFalse);
      expect(() => repo.hapusMenu(1), throwsStateError);
    });

    test('stan tidak dikenal ditolak', () async {
      final repo = InMemoryNutriPlateRepository();
      expect(
        () => repo.buatMenu(
          const MenuForm(stanId: 999, nama: 'Menu X', harga: 1, kalori: 1),
        ),
        throwsStateError,
      );
    });
  });

  group('Halaman Kelola Menu', () {
    testWidgets('menampilkan daftar menu', (tester) async {
      final repo = InMemoryNutriPlateRepository();
      await _pump(tester, KelolaMenuPage(repository: repo));

      expect(find.text('Ayam Bakar Madu Bu Siti'), findsOneWidget);
      expect(find.text('Tambah menu'), findsOneWidget);
    });

    testWidgets('hapus menu: konfirmasi lalu hilang dari daftar', (
      tester,
    ) async {
      final repo = InMemoryNutriPlateRepository();
      await _pump(tester, KelolaMenuPage(repository: repo));

      await tester.tap(find.byTooltip('Hapus Ayam Bakar Madu Bu Siti'));
      await tester.pumpAndSettle();
      expect(find.text('Hapus menu?'), findsOneWidget);
      await tester.tap(find.text('Ya, hapus'));
      await tester.pumpAndSettle();

      expect(find.text('Ayam Bakar Madu Bu Siti'), findsNothing);
    });

    testWidgets('tambah menu: validasi lalu tersimpan', (tester) async {
      final repo = InMemoryNutriPlateRepository();
      await _pump(tester, KelolaMenuPage(repository: repo));

      await tester.tap(find.text('Tambah menu'));
      await tester.pumpAndSettle();

      // Simpan tanpa mengisi: muncul pesan validasi.
      await tester.tap(find.text('Simpan menu'));
      await tester.pumpAndSettle();
      expect(find.text('Nama menu wajib diisi'), findsOneWidget);
      expect(find.text('Pilih stan penjual'), findsOneWidget);

      await tester.tap(find.text('Depot Bu Siti'));
      Future<void> isi(String label, String nilai) async {
        await tester.enterText(
          find.widgetWithText(TextFormField, label),
          nilai,
        );
      }

      await isi('Nama menu', 'Soto Kambing Test');
      await isi('Harga (Rp)', '20000');
      await isi('Kalori (kkal)', '450');
      await isi('Karbo (g)', '30');
      await isi('Protein (g)', '25');
      await isi('Lemak (g)', '15');
      await tester.pumpAndSettle();

      await tester.tap(find.text('Simpan menu'));
      await tester.pumpAndSettle();

      expect(find.text('Menu baru ditambahkan.'), findsOneWidget);
      expect(find.text('Soto Kambing Test'), findsOneWidget);
    });

    testWidgets('ubah menu: form terisi data lama dan tersimpan', (
      tester,
    ) async {
      final repo = InMemoryNutriPlateRepository();
      await _pump(tester, KelolaMenuPage(repository: repo));

      await tester.tap(find.byTooltip('Ubah Ayam Bakar Madu Bu Siti'));
      await tester.pumpAndSettle();
      expect(find.text('Ubah Menu'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Nama menu'),
        'Ayam Bakar Madu Spesial',
      );
      await tester.tap(find.text('Simpan perubahan'));
      await tester.pumpAndSettle();

      expect(find.text('Ayam Bakar Madu Spesial'), findsOneWidget);
      expect(find.text('Ayam Bakar Madu Bu Siti'), findsNothing);
    });

    testWidgets('error state + Coba Lagi', (tester) async {
      final repo = InMemoryNutriPlateRepository(gagal: true);
      await _pump(tester, KelolaMenuPage(repository: repo));

      expect(find.text('Coba Lagi'), findsOneWidget);
      repo.gagal = false;
      await tester.tap(find.text('Coba Lagi'));
      await tester.pumpAndSettle();
      expect(find.text('Ayam Bakar Madu Bu Siti'), findsOneWidget);
    });
  });

  group('Tombol Kelola menu di NutriPlate', () {
    testWidgets('tampil untuk yang berhak', (tester) async {
      final repo = InMemoryNutriPlateRepository(bolehKelola: true);
      await _pump(tester, NutriPlatePage(repository: repo));
      expect(find.text('Kelola menu'), findsOneWidget);
    });

    testWidgets('tersembunyi untuk mahasiswa', (tester) async {
      final repo = InMemoryNutriPlateRepository(bolehKelola: false);
      await _pump(tester, NutriPlatePage(repository: repo));
      expect(find.text('Kelola menu'), findsNothing);
    });
  });
}