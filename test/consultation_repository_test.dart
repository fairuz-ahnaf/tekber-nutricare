import 'package:flutter_test/flutter_test.dart';
import 'package:nutricare/features/consultation/data/consultation_repository.dart';
import 'package:nutricare/features/consultation/data/consultation_seed.dart';
import 'package:nutricare/features/consultation/data/in_memory_consultation_repository.dart';
import 'package:nutricare/features/consultation/models/consultation_models.dart';

void main() {
  // Clock tetap: hari ini 07.00, supaya status "lewat" deterministik.
  final hariIni07 = DateTime(DateTime.now().year, DateTime.now().month,
      DateTime.now().day, 7);

  InMemoryConsultationRepository buatRepo({DateTime? jam}) =>
      InMemoryConsultationRepository(clock: () => jam ?? hariIni07);

  group('Slot & reservasi', () {
    test('slot 13.00 hari ini penuh karena reservasi mahasiswa lain', () async {
      final repo = buatRepo();
      final slots = await repo.ambilJadwal('demo-sari', hariIni07);
      expect(slots.length, 3);
      expect(slots[0].status, StatusSlot.tersedia); // 09.00
      expect(slots[1].status, StatusSlot.terisi); // 13.00
      expect(slots[1].reservasiId, isNull,
          reason: 'reservasi orang lain tidak boleh bocor');
      expect(slots[2].status, StatusSlot.tersedia); // 16.00
    });

    test('memesan slot terisi gagal (SlotPenuhException)', () async {
      final repo = buatRepo();
      expect(
        () => repo.buatReservasi(jadwalId: 11),
        throwsA(isA<SlotPenuhException>()),
      );
    });

    test('slot lewat tidak bisa dipesan', () async {
      final lewat = hariIni07.add(const Duration(hours: 3)); // 10.00
      final repo = buatRepo(jam: lewat);
      final slots = await repo.ambilJadwal('demo-sari', hariIni07);
      expect(slots[0].status, StatusSlot.lewat);
      expect(
        () => repo.buatReservasi(jadwalId: 10),
        throwsA(isA<SlotPenuhException>()),
      );
    });

    test('buat reservasi -> slot penuh; batal -> slot bebas lagi', () async {
      final repo = buatRepo();
      final baru = await repo.buatReservasi(
        jadwalId: 10,
        topik: 'evaluasi pola makan',
      );
      expect(baru.status, StatusReservasi.menunggu);

      var slots = await repo.ambilJadwal('demo-sari', hariIni07);
      expect(slots[0].status, StatusSlot.terisi);
      expect(slots[0].reservasiId, baru.id);

      await repo.batalkan(reservasiId: baru.id, alasan: 'ada kelas');
      slots = await repo.ambilJadwal('demo-sari', hariIni07);
      expect(slots[0].status, StatusSlot.tersedia);

      final milik = await repo.ambilReservasiSaya();
      final batal = milik.firstWhere((r) => r.id == baru.id);
      expect(batal.status, StatusReservasi.dibatalkan);
      expect(batal.alasan, 'ada kelas');
    });

    test('reschedule: status reschedule, jadwal_id_lama terisi, slot lama bebas',
        () async {
      final repo = buatRepo();
      final besok = hariIni07.add(const Duration(days: 1));
      // Reservasi id 2 = besok sesi 1 (jadwal 13).
      await repo.reschedule(reservasiId: 2, jadwalIdBaru: 15);

      final slots = await repo.ambilJadwal('demo-sari', besok);
      expect(slots[0].status, StatusSlot.tersedia, reason: 'slot lama bebas');
      expect(slots[2].status, StatusSlot.terisi, reason: 'slot baru terisi');

      final milik = await repo.ambilReservasiSaya();
      final r = milik.firstWhere((r) => r.id == 2);
      expect(r.status, StatusReservasi.reschedule);
      expect(r.jadwalId, 15);
      expect(r.jadwalIdLama, 13);
    });

    test('reschedule ke slot terisi ditolak', () async {
      final repo = buatRepo();
      // Buat dulu reservasi di slot tujuan (15) agar penuh.
      await repo.buatReservasi(jadwalId: 15);
      expect(
        () => repo.reschedule(reservasiId: 2, jadwalIdBaru: 15),
        throwsA(isA<SlotPenuhException>()),
      );
    });

    test('aturan H-1: reschedule ditolak bila melewati batas H-1', () async {
      // Sesi id 2 = besok 09.00; batas = hari ini 09.00.
      final repo = buatRepo(jam: hariIni07.add(const Duration(hours: 3)));
      expect(
        () => repo.reschedule(reservasiId: 2, jadwalIdBaru: 15),
        throwsA(isA<StateError>()),
      );
    });

    test('resume hanya untuk reservasi selesai dan berstatus terbit', () async {
      final repo = buatRepo();
      final milik = await repo.ambilReservasiSaya();
      final selesai = milik.firstWhere((r) => r.status == StatusReservasi.selesai);
      expect(selesai.resume?.status, 'terbit');
      expect(selesai.resume?.targetAirMl, 2200);
      expect(selesai.resume?.evaluasiLanjutanHari, 14);
      expect(selesai.topik, 'evaluasi defisit protein & alergi kacang');

      final aktif = milik.firstWhere((r) => r.id == 2);
      expect(aktif.bisaBukaMeet, isTrue);
      expect(aktif.resume, isNull);
    });
  });

  test('seed ahli gizi sesuai spec', () {
    final daftar = seedAhliGizi();
    expect(daftar[0].namaLengkap, 'dr. Sari Wulandari, Sp.GK');
    expect(daftar[1].namaLengkap, 'Dimas Pratama, S.Gz, M.Gizi');
  });
}
