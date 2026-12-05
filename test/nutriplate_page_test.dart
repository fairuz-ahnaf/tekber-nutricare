import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutricare/core/theme.dart';
import 'package:nutricare/features/nutriplate/data/in_memory_nutriplate_repository.dart';
import 'package:nutricare/features/nutriplate/pages/nutriplate_page.dart';

Future<void> _pump(WidgetTester tester, InMemoryNutriPlateRepository repo) async {
  tester.view.physicalSize = const Size(500, 3400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(theme: buildAppTheme(), home: NutriPlatePage(repository: repo)),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('NutriPlate: menu kacang tersembunyi saat toggle mati', (
    tester,
  ) async {
    final repo = InMemoryNutriPlateRepository();
    await _pump(tester, repo);

    expect(find.text('Rekomendasi terbaik'), findsOneWidget);
    expect(find.text('Ayam Bakar Madu Bu Siti'), findsOneWidget);
    expect(find.text('Nasi Pecel Madiun Bu Tin'), findsNothing);
    expect(find.textContaining('Gado-Gado'), findsNothing);
    // Sisa kalori dihitung dari 2.300 - 1.280 = 1.020 (K8).
    expect(find.textContaining('1.020 kkal'), findsOneWidget);
  });

  testWidgets('NutriPlate: toggle menampilkan menu berisiko dengan label', (
    tester,
  ) async {
    final repo = InMemoryNutriPlateRepository();
    await _pump(tester, repo);

    await tester.tap(find.text('Tampilkan menu berisiko'));
    await tester.pumpAndSettle();

    expect(find.text('Nasi Pecel Madiun Bu Tin'), findsOneWidget);
    // Pecel & Gado-Gado sama-sama berisiko.
    expect(find.textContaining('Mengandung Alergenmu'), findsNWidgets(2));
    expect(find.text('Tidak Disarankan'), findsNWidgets(2));
  });

  testWidgets('NutriPlate: pencarian tanpa hasil punya empty state', (
    tester,
  ) async {
    final repo = InMemoryNutriPlateRepository();
    await _pump(tester, repo);

    await tester.enterText(find.byType(TextField), 'zzz');
    await tester.pumpAndSettle();

    expect(find.text('Tidak ada menu yang cocok'), findsOneWidget);
  });

  testWidgets('NutriPlate: error state + Coba Lagi', (tester) async {
    final repo = InMemoryNutriPlateRepository(gagal: true);
    await _pump(tester, repo);

    expect(find.text('Coba Lagi'), findsOneWidget);
    repo.gagal = false;
    await tester.tap(find.text('Coba Lagi'));
    await tester.pumpAndSettle();
    expect(find.text('Rekomendasi terbaik'), findsOneWidget);
  });

  testWidgets('NutriPlate: Tambah mencatat 1 porsi ke diary + snackbar', (
    tester,
  ) async {
    final repo = InMemoryNutriPlateRepository();
    await _pump(tester, repo);
    final awal = repo.diary.length;

    await tester.tap(find.text('Tambah ke Nutri Track'));
    await tester.pumpAndSettle();

    expect(repo.diary.length, awal + 1);
    expect(repo.diary.last.menuId, 1);
    expect(repo.diary.last.porsi, 1);
    expect(find.textContaining('dicatat ke'), findsOneWidget);
  });
}
