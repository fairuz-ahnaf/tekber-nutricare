import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/demo_session.dart';
import '../../../core/format.dart';
import '../../../core/supabase_config.dart';
import '../models/consultation_models.dart';
import 'consultation_repository.dart';

// Implementasi konsultasi untuk Supabase lokal skema 2.0 (DBML).
class SupabaseConsultationRepository implements ConsultationRepository {
  final SupabaseClient _client;
  final DemoSession session;

  SupabaseConsultationRepository({
    SupabaseClient? client,
    this.session = demoSession,
  }) : _client = client ?? supabase;

  String get _userId => _client.auth.currentUser?.id ?? session.userId;

  // reservasi punya dua FK ke jadwal_ahli_gizi (jadwal_id & jadwal_id_lama),
  // jadi embedding harus menyebut constraint-nya secara eksplisit (PGRST201).
  static const _jadwalEmbed = 'jadwal_ahli_gizi!reservasi_jadwal_id_fkey';
  static const _selectReservasi =
      '*, $_jadwalEmbed(*, ahli_gizi(*, profiles(nama_lengkap), '
      'keahlian_ahli_gizi(nama))), resume_konsultasi(*)';

  @override
  Future<List<AhliGizi>> ambilAhliGizi() async {
    final data = await _client
        .from('ahli_gizi')
        .select('*, profiles(nama_lengkap), keahlian_ahli_gizi(nama)')
        .order('id');
    final daftar = data.map((row) => AhliGizi.fromMap(row)).toList();

    // "84 sesi" = jumlah reservasi selesai (DBML, tidak disimpan).
    for (var i = 0; i < daftar.length; i++) {
      final hitung = await _client
          .from('reservasi')
          .select(
            'jadwal_ahli_gizi!inner!reservasi_jadwal_id_fkey(ahli_gizi_id)',
          )
          .eq('status', 'selesai')
          .eq('jadwal_ahli_gizi.ahli_gizi_id', daftar[i].id)
          .count();
      daftar[i] = AhliGizi(
        id: daftar[i].id,
        nama: daftar[i].nama,
        gelar: daftar[i].gelar,
        bidangUtama: daftar[i].bidangUtama,
        instansi: daftar[i].instansi,
        pengalamanTahun: daftar[i].pengalamanTahun,
        rating: daftar[i].rating,
        jumlahSesiSelesai: hitung.count,
        keahlian: daftar[i].keahlian,
      );
    }
    return daftar;
  }

  @override
  Future<List<JadwalSlot>> ambilJadwal(
    String ahliGiziId,
    DateTime tanggal,
  ) async {
    final data = await _client
        .from('jadwal_dengan_status')
        .select()
        .eq('ahli_gizi_id', ahliGiziId)
        .eq('tanggal', formatTanggalDb(tanggal))
        .order('sesi');
    return data.map((row) => JadwalSlot.fromMap(row)).toList();
  }

  @override
  Future<List<Reservasi>> ambilReservasiSaya() async {
    final data = await _client
        .from('reservasi')
        .select(_selectReservasi)
        .eq('mahasiswa_id', _userId)
        .order('created_at', ascending: false);
    return data.map((row) => Reservasi.fromMap(row)).toList();
  }

  @override
  Future<Reservasi> buatReservasi({
    required int jadwalId,
    String? topik,
  }) async {
    try {
      final data = await _client
          .from('reservasi')
          .insert({
            'mahasiswa_id': _userId,
            'jadwal_id': jadwalId,
            'status': 'menunggu',
            'topik': topik,
          })
          .select(_selectReservasi)
          .single();
      return Reservasi.fromMap(data);
    } on PostgrestException catch (e) {
      // Unique index parsial: slot sudah terisi reservasi aktif.
      if (e.code == '23505') throw const SlotPenuhException();
      rethrow;
    }
  }

  @override
  Future<void> reschedule({
    required int reservasiId,
    required int jadwalIdBaru,
    String? alasan,
  }) async {
    // Cek H-1 di sisi App juga (DB menegakkannya lewat policy/trigger).
    final sekarangData = await _client
        .from('reservasi')
        .select('jadwal_id, $_jadwalEmbed(tanggal, jam_mulai)')
        .eq('id', reservasiId)
        .single();
    final jadwalMap = sekarangData['jadwal_ahli_gizi'] as Map<String, dynamic>;
    final tanggal = DateTime.parse(jadwalMap['tanggal'] as String);
    final jam = (jadwalMap['jam_mulai'] as String).split(':');
    final mulai = DateTime(
      tanggal.year,
      tanggal.month,
      tanggal.day,
      int.parse(jam[0]),
      int.parse(jam[1]),
    );
    if (DateTime.now().isAfter(mulai.subtract(const Duration(days: 1)))) {
      throw StateError(
        'Reschedule hanya bisa dilakukan paling lambat H-1 sebelum sesi.',
      );
    }

    try {
      await _client
          .from('reservasi')
          .update({
            'jadwal_id': jadwalIdBaru,
            'jadwal_id_lama': sekarangData['jadwal_id'],
            'status': 'reschedule',
            if (alasan != null && alasan.isNotEmpty) 'alasan': alasan,
          })
          .eq('id', reservasiId)
          .eq('mahasiswa_id', _userId);
    } on PostgrestException catch (e) {
      if (e.code == '23505') throw const SlotPenuhException();
      rethrow;
    }
  }

  @override
  Future<void> batalkan({required int reservasiId, String? alasan}) async {
    await _client
        .from('reservasi')
        .update({
          'status': 'dibatalkan',
          if (alasan != null && alasan.isNotEmpty) 'alasan': alasan,
        })
        .eq('id', reservasiId)
        .eq('mahasiswa_id', _userId);
  }
}
