import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutricare/core/format.dart';
import 'package:nutricare/core/theme.dart';
import 'package:nutricare/features/consultation/data/in_memory_consultation_repository.dart';
import 'package:nutricare/features/consultation/models/consultation_models.dart';
import 'package:nutricare/features/consultation/pages/consultation_record_page.dart';

class _RepoKosong extends InMemoryConsultationRepository {
  @override
  Future<List<Reservasi>> ambilReservasiSaya() async => [];
}

Future<void> _pump(
  WidgetTester tester,
  InMemoryConsultationRepository repo,
) async {
  tester.view.physicalSize = const Size(500, 3600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: buildAppTheme(),
      home: ConsultationRecordPage(repository: repo),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Record: kartu aktif + resume terbit, istilah K3/K4 diterapkan', (
    tester,
  ) async {
    await _pump(tester, InMemoryConsultationRepository());

    expect(find.text('Terkonfirmasi · Sesi 1'), findsOneWidget);
    expect(find.text('Buka Tautan Meet'), findsOneWidget);
    expect(find.text('Riwayat & catatan konsultasi'), findsOneWidget);
    expect(find.text('RESUME RESMI'), findsOneWidget);
    expect(find.text('EVALUASI FOOD DIARY'), findsOneWidget);
    expect(find.text('RENCANA MAKAN'), findsOneWidget);
    expect(find.text('Unduh'), findsOneWidget);
    // Dihapus: klaim & istilah medis (K3/K4).
    expect(find.textContaining('Tervalidasi Sp.GK'), findsNothing);
    expect(find.textContaining('E-Prescription'), findsNothing);
    expect(find.textContaining('Diagnosa'), findsNothing);
    expect(find.textContaining('Preskripsi'), findsNothing);
  });

  testWidgets('Record: batalkan lewat dialog destruktif, riwayat tetap ada', (
    tester,
  ) async {
    final repo = InMemoryConsultationRepository();
    await _pump(tester, repo);

    await tester.tap(find.text('Batalkan reservasi'));
    await tester.pumpAndSettle();
    expect(find.text('Batalkan reservasi?'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Batalkan reservasi'));
    await tester.pumpAndSettle();

    final milik = await repo.ambilReservasiSaya();
    expect(
      milik.firstWhere((r) => r.id == 2).status,
      StatusReservasi.dibatalkan,
    );
    // Slot besok sesi 1 bebas lagi.
    final besok = DateTime.now().add(const Duration(days: 1));
    final slots = await repo.ambilJadwal('demo-sari', besok);
    expect(slots.firstWhere((s) => s.id == 13).status, StatusSlot.tersedia);
  });

  testWidgets('Record: reschedule lewat sheet dengan pemilih slot yang sama', (
    tester,
  ) async {
    final repo = InMemoryConsultationRepository();
    // Reservasi baru di lusa agar aturan H-1 selalu terpenuhi saat test.
    await repo.buatReservasi(jadwalId: 16, topik: 'persiapan lab');
    await _pump(tester, repo);

    await tester.tap(find.text('Reschedule Jadwal').first);
    await tester.pumpAndSettle();
    expect(find.text('Simpan jadwal baru'), findsOneWidget);

    final lusa = DateTime.now().add(const Duration(days: 2));
    await tester.ensureVisible(find.text(formatTanggalSingkat(lusa)));
    await tester.tap(find.text(formatTanggalSingkat(lusa)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sesi 3 (16.00–16.45 WIB)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simpan jadwal baru'));
    await tester.pumpAndSettle();

    final milik = await repo.ambilReservasiSaya();
    final r = milik.firstWhere((r) => r.jadwalIdLama == 16);
    expect(r.status, StatusReservasi.reschedule);
    expect(r.jadwalId, 18);
    // Slot lama (16) bebas lagi.
    final slots = await repo.ambilJadwal('demo-sari', lusa);
    expect(slots.firstWhere((s) => s.id == 16).status, StatusSlot.tersedia);
  });

  testWidgets('Record: filter Selesai hanya menampilkan riwayat selesai', (
    tester,
  ) async {
    await _pump(tester, InMemoryConsultationRepository());
    await tester.ensureVisible(find.text('Selesai'));
    await tester.tap(find.text('Selesai'));
    await tester.pumpAndSettle();
    expect(find.text('RESUME RESMI'), findsOneWidget);
    expect(find.text('Buka Tautan Meet'), findsNothing);
  });

  testWidgets('Record: empty state dengan tombol ke Dokter', (tester) async {
    await _pump(tester, _RepoKosong());
    expect(find.text('Belum ada konsultasi'), findsOneWidget);
    expect(find.text('+ Reservasi Ahli Gizi Kampus'), findsWidgets);
  });
}
