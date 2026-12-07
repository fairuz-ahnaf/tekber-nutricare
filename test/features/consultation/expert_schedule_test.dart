// Dibuat oleh Muhammad Fairuz Ahnaf (NRP 5026241169)
//
// Tes portal Ahli Gizi: Homepage, Notifikasi, Kelola Jadwal, dan alur
// autentikasi ahli gizi (Masuk, Lupa Password).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutricare/core/theme.dart';
import 'package:nutricare/features/auth/screens/forgot_password_screen.dart';
import 'package:nutricare/features/auth/screens/login_screen.dart';
import 'package:nutricare/features/consultation/data/expert_schedule_providers.dart';
import 'package:nutricare/features/consultation/data/in_memory_expert_repository.dart';
import 'package:nutricare/features/consultation/data/in_memory_expert_schedule_repository.dart';
import 'package:nutricare/features/consultation/models/expert_schedule_models.dart';
import 'package:nutricare/features/consultation/pages/expert_home_page.dart';
import 'package:nutricare/features/consultation/pages/expert_notifikasi_page.dart';
import 'package:nutricare/features/consultation/pages/expert_schedule_page.dart';
import 'package:nutricare/features/notifikasi/data/in_memory_notifikasi_repository.dart';

import '../auth/auth_test_helpers.dart';

// Senin, 7 Des 2026 pukul 09.00.
final _sekarang = DateTime(2026, 12, 7, 9);

Future<void> _pump(WidgetTester tester, Widget halaman) async {
  tester.view.physicalSize = const Size(500, 3000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(theme: buildAppTheme(), home: halaman));
  await tester.pumpAndSettle();
}

void main() {
  group('Aturan jadwal (model)', () {
    test('sapaan mengikuti jam dan nama ringkas', () {
      expect(sapaanWaktu(DateTime(2026, 1, 1, 8)), 'Selamat pagi');
      expect(sapaanWaktu(DateTime(2026, 1, 1, 13)), 'Selamat siang');
      expect(sapaanWaktu(DateTime(2026, 1, 1, 20)), 'Selamat malam');
      expect(namaSapaan('dr. Sari Wulandari'), 'dr. Sari');
      expect(namaSapaan('Dimas Pratama'), 'Dimas');
    });

    test('label hari + sesi', () {
      expect(
        labelHariSesi(DateTime(2026, 12, 8), 2, '13:00:00', _sekarang),
        'Besok · Sesi 2 (13.00 WIB)',
      );
      expect(
        labelHariSesi(DateTime(2026, 12, 7), 1, '09:00:00', _sekarang),
        'Hari ini · Sesi 1 (09.00 WIB)',
      );
    });

    test('validasi tambah sesi: batas 3, tidak dobel, tidak di masa lalu', () {
      ExpertSlot s(int sesi) => ExpertSlot(
        id: sesi,
        tanggal: DateTime(2026, 12, 7),
        sesi: sesi,
        jamMulai: '09:00:00',
        jamSelesai: '09:45:00',
      );
      final hariIni = DateTime(2026, 12, 7);
      expect(
        validasiTambahSlot(slotHari: [s(1), s(2), s(3)], tanggal: hariIni, sesi: 1, sekarang: _sekarang),
        isNotNull,
      );
      expect(
        validasiTambahSlot(slotHari: [s(1)], tanggal: hariIni, sesi: 1, sekarang: _sekarang),
        isNotNull,
      );
      expect(
        validasiTambahSlot(slotHari: [], tanggal: DateTime(2026, 12, 6), sesi: 1, sekarang: _sekarang),
        isNotNull,
      );
      expect(
        validasiTambahSlot(slotHari: [s(1)], tanggal: hariIni, sesi: 2, sekarang: _sekarang),
        isNull,
      );
      expect(sesiKosongBerikutnya([s(1), s(3)]), 2);
      expect(sesiKosongBerikutnya([s(1), s(2), s(3)]), isNull);
    });
  });

  group('InMemoryExpertScheduleRepository', () {
    test('home: 2 sesi hari ini dan 1 permintaan', () async {
      final repo = InMemoryExpertScheduleRepository(sekarang: _sekarang);
      final data = await repo.home(_sekarang);
      expect(data.hariIni.length, 2);
      expect(data.permintaan.single.nama, 'Bagus Pratama');
    });

    test('terima / tolak / reschedule mengubah permintaan', () async {
      final repo = InMemoryExpertScheduleRepository(sekarang: _sekarang);
      await repo.terima(3);
      expect((await repo.home(_sekarang)).permintaan, isEmpty);
      // sudah diproses -> tidak bisa diproses lagi
      expect(() => repo.tolak(3), throwsStateError);
    });

    test('slot: Create, Update, Delete, dan slot terisi terkunci', () async {
      final repo = InMemoryExpertScheduleRepository(sekarang: _sekarang);
      final besok = DateTime(2026, 12, 8);
      final awal = await repo.slotHari(besok);
      expect(awal.map((s) => s.sesi), [1, 2]);

      final baru = await repo.tambahSlot(tanggal: besok, sesi: 3, platform: 'google_meet');
      expect((await repo.slotHari(besok)).length, 3);
      // batas 3 sesi per hari
      expect(() => repo.tambahSlot(tanggal: besok, sesi: 1), throwsStateError);

      final diubah = await repo.ubahSlot(baru.id, aktif: false, platform: 'zoom');
      expect(diubah.aktif, isFalse);
      expect(diubah.platform, 'zoom');

      await repo.hapusSlot(baru.id);
      expect((await repo.slotHari(besok)).length, 2);

      final terisi = awal.firstWhere((s) => s.terisi);
      expect(() => repo.ubahSlot(terisi.id, aktif: false), throwsStateError);
      expect(() => repo.hapusSlot(terisi.id), throwsStateError);
    });
  });

  group('Homepage Ahli Gizi', () {
    testWidgets('menampilkan sapaan, ringkasan, sesi, dan permintaan', (tester) async {
      final jadwal = InMemoryExpertScheduleRepository(sekarang: _sekarang);
      await _pump(
        tester,
        ExpertHomePage(
          repository: MemoryExpertRepository(),
          scheduleRepository: jadwal,
          sekarang: _sekarang,
        ),
      );

      expect(find.text('Selamat pagi, dr. Sari'), findsOneWidget);
      expect(find.text('Sp.GK · Mitra Kampus Sehat ITS'), findsOneWidget);
      expect(find.text('Nadia Putri'), findsOneWidget);
      expect(find.text('Raka Adiputra'), findsOneWidget);
      expect(find.text('Masuk ruang sesi'), findsOneWidget);
      expect(find.text('Bagus Pratama'), findsOneWidget);
      expect(find.text('Besok · Sesi 2 (13.00 WIB)'), findsOneWidget);
    });

    testWidgets('Terima memperbarui permintaan', (tester) async {
      final jadwal = InMemoryExpertScheduleRepository(sekarang: _sekarang);
      await _pump(
        tester,
        ExpertHomePage(
          repository: MemoryExpertRepository(),
          scheduleRepository: jadwal,
          sekarang: _sekarang,
        ),
      );

      await tester.tap(find.text('Terima'));
      await tester.pumpAndSettle();

      expect(find.text('Reservasi Bagus Pratama diterima.'), findsOneWidget);
      expect(find.text('Tidak ada permintaan reservasi baru.'), findsOneWidget);
    });

    testWidgets('Tolak meminta alasan lalu menolak', (tester) async {
      final jadwal = InMemoryExpertScheduleRepository(sekarang: _sekarang);
      await _pump(
        tester,
        ExpertHomePage(
          repository: MemoryExpertRepository(),
          scheduleRepository: jadwal,
          sekarang: _sekarang,
        ),
      );

      await tester.tap(find.text('Tolak'));
      await tester.pumpAndSettle();
      expect(find.text('Tolak reservasi Bagus Pratama?'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'Jadwal bentrok');
      await tester.tap(find.widgetWithText(TextButton, 'Tolak'));
      await tester.pumpAndSettle();

      expect(find.text('Reservasi Bagus Pratama ditolak.'), findsOneWidget);
      expect((await jadwal.home(_sekarang)).permintaan, isEmpty);
    });

    testWidgets('error state menampilkan Coba lagi', (tester) async {
      final jadwal = InMemoryExpertScheduleRepository(sekarang: _sekarang, gagal: true);
      await _pump(
        tester,
        ExpertHomePage(
          repository: MemoryExpertRepository(),
          scheduleRepository: jadwal,
          sekarang: _sekarang,
        ),
      );
      expect(find.text('Coba lagi'), findsOneWidget);
    });
  });

  group('Kelola Jadwal', () {
    Future<InMemoryExpertScheduleRepository> buka(WidgetTester tester) async {
      final jadwal = InMemoryExpertScheduleRepository(sekarang: _sekarang);
      await _pump(
        tester,
        ExpertSchedulePage(
          repository: MemoryExpertRepository(),
          scheduleRepository: jadwal,
          sekarang: _sekarang,
        ),
      );
      return jadwal;
    }

    testWidgets('menampilkan slot hari ini dengan status', (tester) async {
      await buka(tester);
      expect(find.text('3/3 slot'), findsOneWidget);
      expect(find.text('Sesi 1'), findsOneWidget);
      expect(find.text('Terisi (Nadia P.)'), findsOneWidget);
      expect(find.text('Terisi (Raka A.)'), findsOneWidget);
      expect(find.text('Terkunci'), findsNWidgets(2));
      expect(find.text('Nonaktif'), findsWidgets);
    });

    testWidgets('batas 3 sesi: tombol tambah menampilkan peringatan', (tester) async {
      await buka(tester);
      await tester.tap(find.text('Batas maksimal 3 sesi tercapai'));
      await tester.pumpAndSettle();
      expect(find.text('Batas Maksimal Tercapai'), findsOneWidget);
      await tester.tap(find.text('Mengerti'));
      await tester.pumpAndSettle();
      expect(find.text('Batas Maksimal Tercapai'), findsNothing);
    });

    testWidgets('hapus sesi lalu tambah lagi', (tester) async {
      await buka(tester);

      await tester.tap(find.byTooltip('Hapus Sesi 3'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ya, hapus'));
      await tester.pumpAndSettle();
      expect(find.text('2/3 slot'), findsOneWidget);

      await tester.tap(find.text('Tambah sesi'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Simpan sesi'));
      await tester.pumpAndSettle();
      expect(find.text('3/3 slot'), findsOneWidget);
    });

    testWidgets('pindah hari memuat slot hari itu', (tester) async {
      await buka(tester);
      await tester.tap(find.text('8')); // Selasa 8 Des
      await tester.pumpAndSettle();
      expect(find.text('2/3 slot'), findsOneWidget);
      expect(find.text('Terisi (Bagus P.)'), findsOneWidget);
    });
  });

  group('Notifikasi Ahli Gizi', () {
    InMemoryNotifikasiRepository repo() =>
        InMemoryNotifikasiRepository(data: seedNotifikasiAhli(_sekarang));

    testWidgets('daftar dan filter Pengingat', (tester) async {
      await _pump(tester, ExpertNotifikasiPage(repository: repo(), sekarang: _sekarang));
      expect(find.text('Reservasi Baru'), findsOneWidget);
      expect(find.text('Pengingat Sesi 15 Menit'), findsOneWidget);

      await tester.tap(find.text('Pengingat'));
      await tester.pumpAndSettle();
      expect(find.text('Reservasi Baru'), findsNothing);
      expect(find.text('Pengingat Sesi 15 Menit'), findsOneWidget);
    });

    testWidgets('Update: tandai dibaca satu dan semua', (tester) async {
      await _pump(tester, ExpertNotifikasiPage(repository: repo(), sekarang: _sekarang));
      final titik = find.byKey(const ValueKey('titik-belum-dibaca'));
      expect(titik, findsNWidgets(2));

      await tester.tap(find.text('Reservasi Baru'));
      await tester.pumpAndSettle();
      expect(titik, findsOneWidget);

      await tester.tap(find.text('Tandai semua dibaca'));
      await tester.pumpAndSettle();
      expect(titik, findsNothing);
    });
  });

  group('Autentikasi Ahli Gizi', () {
    testWidgets('layar Masuk memakai teks & tanpa fitur mahasiswa', (tester) async {
      useTallPhone(tester);
      await tester.pumpWidget(
        buildTestApp(home: const LoginScreen(expert: true), auth: FakeAuthService()),
      );
      expect(find.text('Masuk sebagai Ahli Gizi'), findsOneWidget);
      expect(find.text('Email profesional'), findsOneWidget);
      expect(find.text('Lupa kata sandi?'), findsOneWidget);
      expect(find.text('Daftar akun baru'), findsNothing);
      expect(find.text('Masuk dengan akun myITS SSO'), findsNothing);
      expect(find.textContaining('Akun dibuat oleh admin kampus'), findsOneWidget);
    });

    testWidgets('Lupa Password ahli gizi: teks profesional, tanpa daftar akun', (tester) async {
      useTallPhone(tester);
      await tester.pumpWidget(
        buildTestApp(
          home: const ForgotPasswordScreen(expert: true),
          auth: FakeAuthService(),
        ),
      );
      expect(find.textContaining('Masukkan email profesionalmu'), findsOneWidget);
      expect(find.text('Daftar akun baru'), findsNothing);
    });
  });
}