import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutricare/core/theme.dart';
import 'package:nutricare/features/nutriplate/data/in_memory_nutriplate_repository.dart';
import 'package:nutricare/features/nutriplate/data/nutriplate_seed.dart';
import 'package:nutricare/features/nutriplate/pages/menu_detail_page.dart';

Future<void> _pump(
  WidgetTester tester,
  InMemoryNutriPlateRepository repo,
  int menuId,
) async {
  tester.view.physicalSize = const Size(500, 3400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  final menu = seedMenus(DateTime.now()).firstWhere((m) => m.id == menuId);
  await tester.pumpWidget(
    MaterialApp(
      theme: buildAppTheme(),
      home: MenuDetailPage(menu: menu, repository: repo),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Detail menu berisiko: peringatan alergen & opsi pesan tampil', (
    tester,
  ) async {
    final repo = InMemoryNutriPlateRepository();
    await _pump(tester, repo, 5);

    expect(find.text('Peringatan Alergen Otomatis'), findsOneWidget);
    expect(find.textContaining('Kacang tanah'), findsWidgets);
    expect(find.text('OPSI PESAN KE BU NANIK:'), findsOneWidget);
    expect(find.text('Saus Dipisah Sendiri'), findsOneWidget);
    expect(find.text('Ulasan anak ITS'), findsOneWidget);
    expect(find.text('Tulis ulasan'), findsOneWidget);
    // Klaim palsu dihapus (K3/D-20).
    expect(find.textContaining('Higienis'), findsNothing);
    expect(find.textContaining('Antrean'), findsNothing);
    expect(find.textContaining('Audit sanitasi'), findsNothing);
  });

  testWidgets('Detail menu aman: tanpa peringatan, catat tanpa konfirmasi', (
    tester,
  ) async {
    final repo = InMemoryNutriPlateRepository();
    await _pump(tester, repo, 1);

    expect(find.text('Peringatan Alergen Otomatis'), findsNothing);
    final awal = repo.diary.length;
    await tester.tap(find.text('Catat ke Nutri Track'));
    await tester.pumpAndSettle();
    expect(repo.diary.length, awal + 1);
    expect(repo.diary.last.sumber, 'nutriplate');
  });

  testWidgets('Detail: porsi 2 + opsi pesan masuk catatan, dengan konfirmasi', (
    tester,
  ) async {
    final repo = InMemoryNutriPlateRepository();
    await _pump(tester, repo, 5);

    await tester.tap(find.text('Saus Dipisah Sendiri'));
    await tester.tap(find.byTooltip('Tambah porsi'));
    await tester.pumpAndSettle();
    expect(find.text('2'), findsOneWidget);
    expect(find.text('770 kkal'), findsOneWidget);

    await tester.tap(find.text('Catat ke Nutri Track'));
    await tester.pumpAndSettle();
    expect(find.text('Menu mengandung alergenmu'), findsOneWidget);

    await tester.tap(find.text('Tetap catat'));
    await tester.pumpAndSettle();

    final entry = repo.diary.last;
    expect(entry.porsi, 2);
    expect(entry.kalori, 770);
    expect(entry.catatan, 'Saus Dipisah Sendiri');
    expect(entry.waktuMakan, isNotEmpty);
  });

  testWidgets('Detail: tulis ulasan lalu jadi ubah, tidak menambah baris', (
    tester,
  ) async {
    final repo = InMemoryNutriPlateRepository();
    await _pump(tester, repo, 5);

    await tester.tap(find.text('Tulis ulasan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kirim ulasan'));
    await tester.pumpAndSettle();

    expect((await repo.ambilUlasan(5)).length, 85);
    expect(find.text('Ubah ulasan saya'), findsOneWidget);

    // Kirim ulang = update.
    await tester.tap(find.text('Ubah ulasan saya'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kirim ulasan'));
    await tester.pumpAndSettle();
    expect((await repo.ambilUlasan(5)).length, 85);
  });
}
