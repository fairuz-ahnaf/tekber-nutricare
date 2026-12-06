// Dibuat oleh Azizah Alhasna NRP 5026241186
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutricare/core/theme.dart';
import 'package:nutricare/features/tracking/data/in_memory_nutri_track_repository.dart';
import 'package:nutricare/features/tracking/models/catatan_makan.dart';
import 'package:nutricare/features/tracking/pages/nutri_track_page.dart';

final hariIni = DateTime(2026, 11, 30, 15);

Widget app(InMemoryNutriTrackRepository repo) => MaterialApp(
  theme: buildAppTheme(),
  home: NutriTrackPage(
    repository: repo,
    hariIni: hariIni,
    onBukaNutriPlate: () {},
  ),
);

Future<void> siapkan(WidgetTester tester, InMemoryNutriTrackRepository repo) async {
  // Lebar 800 seperti test AppShell lain (font Ahem di test lebih lebar).
  tester.view.physicalSize = const Size(800, 3200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(app(repo));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Read: ringkasan kalori, makro, streak, dan grup makan', (
    tester,
  ) async {
    await siapkan(tester, InMemoryNutriTrackRepository(sekarang: hariIni));

    expect(find.text('Hari ini, 30 Nov 2026'), findsOneWidget);
    expect(find.byKey(const ValueKey('total-kalori')), findsOneWidget);
    expect(find.text('1.280'), findsOneWidget);
    expect(find.text('5 hari streak'), findsOneWidget);
    expect(find.text('Oatmeal Pisang Susu Low-fat'), findsOneWidget);
    expect(find.text('Kantin ITS'), findsOneWidget);
    expect(find.text('Belum ada catatan makan malam'), findsOneWidget);

    // Kemarin hanya 1 catatan.
    await tester.tap(find.byKey(const ValueKey('tanggal-mundur')));
    await tester.pumpAndSettle();
    expect(find.text('Kemarin, 29 Nov 2026'), findsOneWidget);
    expect(find.text('385'), findsOneWidget);
  });

  testWidgets('Create: tambah makanan manual ke makan malam', (tester) async {
    final repo = InMemoryNutriTrackRepository(sekarang: hariIni);
    await siapkan(tester, repo);

    final manual = find.text('Input manual').last;
    await tester.ensureVisible(manual);
    await tester.tap(manual);
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey('field-nama')),
      'Soto Ayam',
    );
    await tester.enterText(find.byKey(const ValueKey('field-kalori')), '320');
    final simpan = find.byKey(const ValueKey('simpan-catatan'));
    await tester.ensureVisible(simpan);
    await tester.tap(simpan);
    await tester.pumpAndSettle();

    expect(find.text('Soto Ayam'), findsOneWidget);
    expect(find.text('1.600'), findsOneWidget);
    final malam = await repo.ambilCatatan(hariIni);
    expect(
      malam.where((c) => c.waktuMakan == 'makan_malam').single.kalori,
      320,
    );
  });

  testWidgets('Update: ubah porsi menghitung ulang kalori', (tester) async {
    final repo = InMemoryNutriTrackRepository(sekarang: hariIni);
    await siapkan(tester, repo);

    final ubah = find.byKey(const ValueKey('ubah-2'));
    await tester.ensureVisible(ubah);
    await tester.tap(ubah);
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const ValueKey('field-porsi')), '2');
    await tester.pump();
    final simpan = find.byKey(const ValueKey('simpan-catatan'));
    await tester.ensureVisible(simpan);
    await tester.tap(simpan);
    await tester.pumpAndSettle();

    final telur = (await repo.ambilCatatan(hariIni)).firstWhere(
      (c) => c.id == 2,
    );
    expect(telur.porsi, 2);
    expect(telur.kalori, 280);
    expect(find.text('1.420'), findsOneWidget);
  });

  testWidgets('Delete: hapus makanan setelah konfirmasi', (tester) async {
    final repo = InMemoryNutriTrackRepository(sekarang: hariIni);
    await siapkan(tester, repo);

    final hapus = find.byKey(const ValueKey('hapus-5'));
    await tester.ensureVisible(hapus);
    await tester.tap(hapus);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
    await tester.pumpAndSettle();

    expect(find.text('Jus Alpukat Less Sugar'), findsNothing);
    expect(find.text('1.120'), findsOneWidget);
    expect((await repo.ambilCatatan(hariIni)).length, 4);
  });

  test('Streak berhenti saat ada hari kosong', () {
    final hari = DateTime(2026, 11, 30);
    expect(
      hitungStreakDari({'2026-11-30', '2026-11-29', '2026-11-27'}, hari),
      2,
    );
    // Hari ini belum mencatat: tetap hitung sampai kemarin.
    expect(hitungStreakDari({'2026-11-29', '2026-11-28'}, hari), 2);
  });
}
