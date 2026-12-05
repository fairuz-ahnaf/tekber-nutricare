// E2E data nyata terhadap Supabase LOKAL (skema 2.0).
//
// Default: SKIP, supaya `flutter test` biasa tetap hijau tanpa Docker.
// Jalankan dengan stack lokal hidup:
//
//   flutter test test/supabase_live_e2e_test.dart ^
//     --dart-define=SUPABASE_E2E=true ^
//     --dart-define=SUPABASE_URL=http://127.0.0.1:54321 ^
//     --dart-define=SUPABASE_PUBLISHABLE_KEY=<anon key>
//
// Test ini memakai repository produksi (SupabaseNutriPlateRepository /
// SupabaseConsultationRepository) dengan sesi login raka@demo.local, bukan
// mock. Data seed bisa berubah setelah dijalankan; jalankan `db reset` untuk
// mengembalikan kondisi awal.
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutricare/features/consultation/data/consultation_repository.dart';
import 'package:nutricare/features/consultation/data/supabase_consultation_repository.dart';
import 'package:nutricare/features/consultation/models/consultation_models.dart';
import 'package:nutricare/features/nutriplate/data/supabase_nutriplate_repository.dart';
import 'package:nutricare/features/nutriplate/models/menu.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const _runE2E = bool.fromEnvironment('SUPABASE_E2E');
const _url = String.fromEnvironment(
  'SUPABASE_URL',
  defaultValue: 'http://127.0.0.1:54321',
);
const _key = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');
const _raka = '11111111-1111-1111-1111-111111111111';
const _sari = '33333333-3333-3333-3333-333333333333';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // Binding flutter_test memalsukan semua HttpClient (selalu 400). Test E2E
  // ini memang butuh jaringan nyata ke Supabase lokal, jadi override dimatikan.
  HttpOverrides.global = null;

  test(
    'E2E Supabase lokal: diary, ulasan, reservasi, reschedule, batal, slot penuh',
    () async {
      expect(
        _key,
        isNotEmpty,
        reason: 'Isi --dart-define=SUPABASE_PUBLISHABLE_KEY',
      );

      final client = SupabaseClient(_url, _key);
      addTearDown(client.dispose);

      final auth = await client.auth.signInWithPassword(
        email: 'raka@demo.local',
        password: 'demo-nutricare-123',
      );
      expect(auth.user?.id, _raka);
      debugPrint('[E2E] login raka: ${auth.user?.id}');

      final nutri = SupabaseNutriPlateRepository(client: client);
      final konsul = SupabaseConsultationRepository(client: client);

      // ---------------------------------------------------------------
      // 1) NutriPlate -> Nutri Track (porsi 2, opsi pesan jadi catatan)
      // ---------------------------------------------------------------
      final menus = await nutri.ambilMenus();
      expect(menus, isNotEmpty);
      final gado = menus.firstWhere(
        (m) => m.nama == 'Gado-Gado Telur & Tahu Mantap',
      );
      final opsi = gado.opsiPesan
          .firstWhere((o) => o.label == 'Saus Kacang Dipisah Sendiri')
          .label;
      final hariIni = DateTime.now();
      final tanggalDb =
          '${hariIni.year.toString().padLeft(4, '0')}-'
          '${hariIni.month.toString().padLeft(2, '0')}-'
          '${hariIni.day.toString().padLeft(2, '0')}';

      // Bersihkan baris E2E dari run sebelumnya (RLS mengizinkan milik sendiri).
      await client
          .from('food_diary')
          .delete()
          .eq('mahasiswa_id', _raka)
          .eq('menu_id', gado.id)
          .eq('tanggal', tanggalDb)
          .eq('catatan', opsi);

      await nutri.catatKeDiary(
        menu: gado,
        porsi: 2,
        waktuMakan: 'makan_siang',
        catatan: opsi,
      );

      final diary = await client
          .from('food_diary')
          .select()
          .eq('mahasiswa_id', _raka)
          .eq('menu_id', gado.id)
          .eq('tanggal', tanggalDb)
          .eq('catatan', opsi)
          .order('id', ascending: false)
          .limit(1)
          .single();
      debugPrint('[E2E] food_diary: $diary');

      expect((diary['porsi'] as num).toDouble(), 2);
      expect((diary['kalori'] as num).toDouble(), gado.kalori * 2);
      expect((diary['karbo_g'] as num).toDouble(), gado.karboG * 2);
      expect((diary['protein_g'] as num).toDouble(), gado.proteinG * 2);
      expect((diary['lemak_g'] as num).toDouble(), gado.lemakG * 2);
      expect(diary['catatan'], opsi);
      expect(diary['sumber'], 'nutriplate');
      expect(diary['waktu_makan'], 'makan_siang');
      expect(diary['jam'], isNotNull);

      final total = await nutri.totalKaloriHariIni();
      debugPrint('[E2E] total kalori hari ini: $total');
      expect(total, greaterThanOrEqualTo(gado.kalori * 2));

      // ---------------------------------------------------------------
      // 2) Ulasan: kirim, kirim ulang -> upsert, jumlah baris tetap
      // ---------------------------------------------------------------
      final ayam = menus.firstWhere((m) => m.nama == 'Ayam Bakar Madu Bu Siti');

      // Mulai bersih: hapus rating Raka untuk menu ini dari run sebelumnya
      // supaya agregat awal deterministik (seed: 1 ulasan Rian, rating 4).
      await client
          .from('menu_ratings')
          .delete()
          .eq('menu_id', ayam.id)
          .eq('mahasiswa_id', _raka);

      Future<Map<String, dynamic>?> ringkasanAyam() => client
          .from('ringkasan_rating_menu')
          .select('menu_id, rata_rating, jumlah_ulasan')
          .eq('menu_id', ayam.id)
          .maybeSingle();

      Future<Menu> menuAyam() async =>
          (await nutri.ambilMenus()).firstWhere((m) => m.id == ayam.id);

      final awal = await ringkasanAyam();
      final ayam0 = await menuAyam();
      debugPrint(
        '[E2E] ringkasan awal ayam: avg=${awal?['rata_rating']} '
        'n=${awal?['jumlah_ulasan']} | menu avg=${ayam0.ratingRataRata} '
        'n=${ayam0.jumlahUlasan}',
      );
      expect(awal, isNotNull);
      expect(ayam0.jumlahUlasan, 1);
      expect(ayam0.ratingRataRata, 4.0);
      expect(ayam0.ratingRataRata, (awal!['rata_rating'] as num).toDouble());
      expect(ayam0.jumlahUlasan, (awal['jumlah_ulasan'] as num).toInt());

      double rataRata(List<MenuReview> u) =>
          u.isEmpty ? 0 : u.fold<double>(0, (s, e) => s + e.rating) / u.length;

      final ulasanAwal = await nutri.ambilUlasan(ayam.id);
      await nutri.kirimUlasan(
        menuId: ayam.id,
        rating: 5,
        ulasan: 'E2E enak, porsi pas.',
      );
      final ulasan1 = await nutri.ambilUlasan(ayam.id);
      final ayam1 = await menuAyam();
      final after1 = await ringkasanAyam();
      debugPrint(
        '[E2E] setelah kirim 5: menu avg=${ayam1.ratingRataRata} '
        'n=${ayam1.jumlahUlasan} | view avg=${after1?['rata_rating']} '
        'n=${after1?['jumlah_ulasan']}',
      );
      expect(ayam1.ratingRataRata, 4.5);
      expect(ayam1.jumlahUlasan, 2);
      expect(ayam1.ratingRataRata, (after1!['rata_rating'] as num).toDouble());
      expect(ayam1.jumlahUlasan, (after1['jumlah_ulasan'] as num).toInt());

      await nutri.kirimUlasan(
        menuId: ayam.id,
        rating: 3,
        ulasan: 'E2E revisi: bumbu agak manis.',
      );
      final ulasan2 = await nutri.ambilUlasan(ayam.id);
      final ayam2 = await menuAyam();
      final after2 = await ringkasanAyam();
      debugPrint(
        '[E2E] ulasan ayam: awal=${ulasanAwal.length} '
        '(${rataRata(ulasanAwal)}) -> kirim1=${ulasan1.length} '
        '(${rataRata(ulasan1)}) -> kirim2=${ulasan2.length} '
        '(${rataRata(ulasan2)})',
      );
      debugPrint(
        '[E2E] setelah kirim ulang 3: menu avg=${ayam2.ratingRataRata} '
        'n=${ayam2.jumlahUlasan} | view avg=${after2?['rata_rating']} '
        'n=${after2?['jumlah_ulasan']}',
      );

      expect(
        ulasan2.length,
        ulasan1.length,
        reason: 'upsert tidak menambah baris',
      );
      expect(ayam2.jumlahUlasan, ayam1.jumlahUlasan,
          reason: 'kirim ulang tidak menambah jumlah ulasan');
      expect(ayam2.ratingRataRata, 3.5);
      expect(ayam2.ratingRataRata, (after2!['rata_rating'] as num).toDouble());
      expect(ayam2.jumlahUlasan, (after2['jumlah_ulasan'] as num).toInt());
      expect(ulasan2.where((u) => u.milikSaya).length, 1);
      expect(rataRata(ulasan2), isNot(rataRata(ulasan1)));
      expect(
        ulasan2.firstWhere((u) => u.milikSaya).ulasan,
        'E2E revisi: bumbu agak manis.',
      );

      // Bukti RLS: tabel mentah hanya memperlihatkan baris milik Raka,
      // sedangkan agregat menu tetap menghitung ulasan pengguna lain.
      final mentah = await client
          .from('menu_ratings')
          .select('menu_id, rating')
          .eq('menu_id', ayam.id);
      final barisSendiri = await client
          .from('menu_ratings')
          .select('menu_id')
          .eq('menu_id', ayam.id)
          .eq('mahasiswa_id', _raka);
      debugPrint(
        '[E2E] menu_ratings mentah terlihat: ${mentah.length} baris '
        '(milik raka=${barisSendiri.length}) | agregat n=${ayam2.jumlahUlasan}',
      );
      expect(mentah.length, 1, reason: 'RLS hanya meloloskan baris sendiri');
      expect(barisSendiri.length, 1);
      expect(ayam2.jumlahUlasan, greaterThan(mentah.length));

      // ---------------------------------------------------------------
      // 3) Reservasi: baru -> menunggu; slot yang sama jadi penuh
      // ---------------------------------------------------------------
      final ahli = await konsul.ambilAhliGizi();
      final sari = ahli.firstWhere((a) => a.id == _sari);
      debugPrint(
        '[E2E] ahli gizi: ${sari.namaLengkap}, sesi selesai=${sari.jumlahSesiSelesai}',
      );

      final besok = DateTime.now().add(const Duration(days: 1));
      var jadwal = await konsul.ambilJadwal(sari.id, besok);
      debugPrint(
        '[E2E] jadwal besok: '
        '${jadwal.map((s) => '${s.sesi}:${s.status.name}').join(', ')}',
      );

      // Slot 13.00 besok sudah diisi `lain` oleh seed.
      final slotPenuh = jadwal.firstWhere((s) => s.sesi == 2);
      expect(slotPenuh.status, StatusSlot.terisi);

      // Slot 16.00 besok: satu-satunya slot kosong yang masih > H-1.
      final slotA = jadwal.firstWhere(
        (s) => s.sesi == 3 && s.status == StatusSlot.tersedia,
        orElse: () => throw StateError(
          'Slot 16.00 besok tidak tersedia. Jalankan `npx supabase db reset` '
          'di worktree nutricare-db lalu ulangi E2E.',
        ),
      );

      final r1 = await konsul.buatReservasi(
        jadwalId: slotA.id,
        topik: 'E2E uji reservasi',
      );
      debugPrint('[E2E] reservasi baru: id=${r1.id} status=${r1.status.name}');
      expect(r1.status, StatusReservasi.menunggu);
      expect(r1.jadwalId, slotA.id);

      jadwal = await konsul.ambilJadwal(sari.id, besok);
      final slotASetelah = jadwal.firstWhere((s) => s.id == slotA.id);
      expect(slotASetelah.status, StatusSlot.terisi);
      expect(slotASetelah.reservasiId, r1.id);

      await expectLater(
        konsul.buatReservasi(jadwalId: slotA.id, topik: 'E2E duplikat'),
        throwsA(isA<SlotPenuhException>()),
      );

      // ---------------------------------------------------------------
      // 4) Reschedule -> jadwal_id_lama terisi, slot lama bebas
      // ---------------------------------------------------------------
      final slotB = jadwal.firstWhere(
        (s) => s.sesi == 1 && s.status == StatusSlot.tersedia,
      );
      await konsul.reschedule(
        reservasiId: r1.id,
        jadwalIdBaru: slotB.id,
        alasan: 'E2E reschedule',
      );

      final semua = await konsul.ambilReservasiSaya();
      final r1Baru = semua.firstWhere((r) => r.id == r1.id);
      debugPrint(
        '[E2E] reschedule: jadwal=${r1Baru.jadwalId} '
        'lama=${r1Baru.jadwalIdLama} status=${r1Baru.status.name}',
      );
      expect(r1Baru.status, StatusReservasi.reschedule);
      expect(r1Baru.jadwalId, slotB.id);
      expect(r1Baru.jadwalIdLama, slotA.id);

      jadwal = await konsul.ambilJadwal(sari.id, besok);
      expect(
        jadwal.firstWhere((s) => s.id == slotA.id).status,
        StatusSlot.tersedia,
      );
      final slotBSetelah = jadwal.firstWhere((s) => s.id == slotB.id);
      expect(slotBSetelah.status, StatusSlot.terisi);
      expect(slotBSetelah.reservasiId, r1.id);

      // Resume seed: hanya yang berstatus terbit yang boleh terlihat.
      final resumeTerlihat = semua.map((r) => r.resume?.status).toList();
      debugPrint('[E2E] resume terlihat: $resumeTerlihat');
      expect(resumeTerlihat, contains('terbit'));
      expect(resumeTerlihat, isNot(contains('draf')));

      // ---------------------------------------------------------------
      // 5) Batalkan -> status dibatalkan, slot bebas
      // ---------------------------------------------------------------
      final r2 = await konsul.buatReservasi(
        jadwalId: slotA.id,
        topik: 'E2E uji pembatalan',
      );
      expect(r2.status, StatusReservasi.menunggu);
      await konsul.batalkan(reservasiId: r2.id, alasan: 'E2E batal');

      final semua2 = await konsul.ambilReservasiSaya();
      final r2Baru = semua2.firstWhere((r) => r.id == r2.id);
      debugPrint('[E2E] batal: id=${r2Baru.id} status=${r2Baru.status.name}');
      expect(r2Baru.status, StatusReservasi.dibatalkan);

      jadwal = await konsul.ambilJadwal(sari.id, besok);
      expect(
        jadwal.firstWhere((s) => s.id == slotA.id).status,
        StatusSlot.tersedia,
      );

      // ---------------------------------------------------------------
      // 6) Pesan slot 13.00 yang sudah penuh -> gagal tertangani
      // ---------------------------------------------------------------
      await expectLater(
        konsul.buatReservasi(jadwalId: slotPenuh.id, topik: 'E2E slot penuh'),
        throwsA(isA<SlotPenuhException>()),
      );
      debugPrint(
        '[E2E] slot 13.00 besok: ${slotPenuh.status.name} (gagal sesuai harapan)',
      );
    },
    skip: _runE2E
        ? false
        : 'Supabase E2E dimatikan (pakai --dart-define=SUPABASE_E2E=true).',
    timeout: const Timeout(Duration(minutes: 3)),
  );
}
