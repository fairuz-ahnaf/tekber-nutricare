import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutricare/core/theme.dart';
import 'package:nutricare/features/consultation/data/in_memory_consultation_repository.dart';
import 'package:nutricare/features/consultation/models/consultation_models.dart';
import 'package:nutricare/features/consultation/pages/dokter_page.dart';

Future<void> _pump(
  WidgetTester tester,
  InMemoryConsultationRepository repo,
) async {
  tester.view.physicalSize = const Size(500, 3400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(theme: buildAppTheme(), home: DokterPage(repository: repo)),
  );
  await tester.pumpAndSettle();
}

InMemoryConsultationRepository _repo() {
  // Jam 07.00 agar sesi 1 hari ini masih tersedia (deterministik).
  final kini = DateTime.now();
  final jam07 = DateTime(kini.year, kini.month, kini.day, 7);
  return InMemoryConsultationRepository(clock: () => jam07);
}

void main() {
  testWidgets('Dokter: daftar ahli gizi & disclaimer tampil', (tester) async {
    await _pump(tester, _repo());
    expect(find.text('Konsultasi Ahli Gizi'), findsOneWidget);
    expect(find.text('dr. Sari Wulandari, Sp.GK'), findsOneWidget);
    expect(find.text('Dimas Pratama, S.Gz, M.Gizi'), findsOneWidget);
    expect(find.textContaining('bukan diagnosis'), findsOneWidget);
  });

  testWidgets('Dokter: booking slot -> slot jadi penuh -> masuk Record', (
    tester,
  ) async {
    final repo = _repo();
    await _pump(tester, repo);

    await tester.tap(find.text('Pilih jadwal konsultasi').first);
    await tester.pumpAndSettle();

    // Slot 13.00 penuh oleh mahasiswa lain.
    expect(find.text('Sesi 2 (13.00–13.45 WIB)'), findsOneWidget);
    expect(find.text('Penuh'), findsOneWidget);

    // CTA disabled sebelum memilih slot.
    var cta = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Konfirmasi reservasi'),
    );
    expect(cta.onPressed, isNull);

    await tester.tap(find.text('Sesi 1 (09.00–09.45 WIB)'));
    await tester.pumpAndSettle();
    cta = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Konfirmasi reservasi'),
    );
    expect(cta.onPressed, isNotNull);

    await tester.tap(find.text('Konfirmasi reservasi'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ya, reservasi'));
    await tester.pumpAndSettle();

    final milik = await repo.ambilReservasiSaya();
    expect(milik.any((r) => r.jadwalId == 10 && r.status == StatusReservasi.menunggu),
        isTrue);
    // Setelah booking, pengguna diarahkan ke Consultation Record.
    expect(find.text('Consultation Record'), findsWidgets);
  });

  testWidgets('Dokter: tidak ada slot di tanggal untuk Dimas hari ini', (
    tester,
  ) async {
    await _pump(tester, _repo());
    await tester.tap(find.text('Pilih jadwal konsultasi').last);
    await tester.pumpAndSettle();
    expect(find.text('Tidak ada slot di tanggal ini'), findsOneWidget);
  });

  testWidgets('Dokter: error state + Coba Lagi', (tester) async {
    final repo = _repo()..gagal = true;
    await _pump(tester, repo);
    expect(find.text('Coba Lagi'), findsOneWidget);
  });
}
