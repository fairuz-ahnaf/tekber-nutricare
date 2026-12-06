// Dibuat oleh Azizah Alhasna NRP 5026241186
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutricare/core/theme.dart';
import 'package:nutricare/features/nutriplate/data/in_memory_nutriplate_repository.dart';
import 'package:nutricare/features/tracking/data/calorie_scan_engine.dart';
import 'package:nutricare/features/tracking/data/in_memory_nutri_track_repository.dart';
import 'package:nutricare/features/tracking/pages/calorie_scan_page.dart';

final sekarang = DateTime(2026, 11, 30, 12, 30);

Future<InMemoryNutriTrackRepository> siapkan(WidgetTester tester) async {
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final diary = InMemoryNutriTrackRepository(sekarang: sekarang);
  await tester.pumpWidget(
    MaterialApp(
      theme: buildAppTheme(),
      home: CalorieScanPage(
        menuRepository: InMemoryNutriPlateRepository(sekarang: sekarang),
        diaryRepository: diary,
        engine: const DemoCalorieScanEngine(lama: Duration.zero),
        sekarang: sekarang,
      ),
    ),
  );
  await tester.pumpAndSettle();
  return diary;
}

void main() {
  testWidgets('Izin kamera -> hasil scan -> simpan ke makan malam', (
    tester,
  ) async {
    final diary = await siapkan(tester);

    expect(find.byKey(const ValueKey('dialog-izin-kamera')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('izinkan-kamera')));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('dialog-izin-kamera')), findsNothing);
    expect(find.text('Gado-Gado Telur & Tahu Mantap'), findsOneWidget);
    expect(find.text('96% cocok'), findsOneWidget);
    expect(find.byKey(const ValueKey('kartu-alergen')), findsOneWidget);
    expect(find.text('385'), findsOneWidget);
    // Jam 12.30 -> default makan siang.
    expect(find.text('Simpan ke Nutri Track (Makan siang)'), findsOneWidget);

    final malam = find.byKey(const ValueKey('slot-makan_malam'));
    await tester.ensureVisible(malam);
    await tester.tap(malam);
    await tester.pumpAndSettle();
    expect(find.text('Simpan ke Nutri Track (Makan malam)'), findsOneWidget);

    final catat = find.byKey(const ValueKey('catat-alergi'));
    await tester.ensureVisible(catat);
    await tester.tap(catat);
    await tester.pumpAndSettle();

    final simpan = find.byKey(const ValueKey('simpan-scan'));
    await tester.ensureVisible(simpan);
    await tester.tap(simpan);
    await tester.pumpAndSettle();

    final hasil = (await diary.ambilCatatan(sekarang))
        .where((c) => c.sumber == 'scan' && c.namaMakanan.startsWith('Gado'))
        .single;
    expect(hasil.waktuMakan, 'makan_malam');
    expect(hasil.kalori, 385);
    expect(hasil.akurasiScan, 96);
    expect(hasil.catatan, contains('kacang tanah'));
  });

  testWidgets('Koreksi nama makanan dari daftar menu kantin', (tester) async {
    await siapkan(tester);
    await tester.tap(find.byKey(const ValueKey('pilih-galeri')));
    await tester.pumpAndSettle();

    final koreksi = find.byKey(const ValueKey('koreksi-nama'));
    await tester.ensureVisible(koreksi);
    await tester.tap(koreksi);
    await tester.pumpAndSettle();

    final pilihan = find.byType(ListTile).first;
    final namaBaru = tester
        .widget<Text>(
          find.descendant(of: pilihan, matching: find.byType(Text)).first,
        )
        .data!;
    await tester.tap(pilihan);
    await tester.pumpAndSettle();

    expect(find.text('DIKOREKSI MANUAL'), findsOneWidget);
    expect(find.text('96% cocok'), findsNothing);
    expect(
      tester.widget<Text>(find.byKey(const ValueKey('nama-hasil'))).data,
      namaBaru,
    );
  });
}
