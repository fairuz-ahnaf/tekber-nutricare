// Dibuat oleh Muhammad Fairuz Ahnaf (NRP 5026241169)
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/expert_schedule_models.dart';
import 'expert_schedule_repository.dart';

typedef _Row = Map<String, dynamic>;

/// Implementasi Supabase skema 2.0. RLS: jadwal_write & reservasi_update
/// hanya untuk pemilik slot (ahli gizi) atau admin.
class SupabaseExpertScheduleRepository implements ExpertScheduleRepository {
  SupabaseExpertScheduleRepository(this.client);
  final SupabaseClient client;

  String get uid =>
      client.auth.currentUser?.id ??
      (throw StateError('Masuk sebagai ahli gizi terlebih dahulu.'));

  // Reservasi punya dua FK ke jadwal, jadi nama FK harus disebut eksplisit.
  static const _selectReservasi =
      'id, status, topik, mahasiswa_id, '
      'schedule:jadwal_ahli_gizi!reservasi_jadwal_id_fkey!inner(tanggal, sesi, jam_mulai, jam_selesai, ahli_gizi_id), '
      'mahasiswa(prodi, profiles(nama_lengkap))';

  ExpertSessionItem _item(_Row r) {
    final s = r['schedule'] as _Row;
    final m = (r['mahasiswa'] as _Row?) ?? {};
    final p = (m['profiles'] as _Row?) ?? {};
    return ExpertSessionItem(
      reservasiId: (r['id'] as num).toInt(),
      studentId: r['mahasiswa_id'] as String,
      nama: p['nama_lengkap'] as String? ?? 'Mahasiswa',
      prodi: m['prodi'] as String? ?? '',
      topik: r['topik'] as String?,
      status: r['status'] as String,
      tanggal: DateTime.parse(s['tanggal'] as String),
      sesi: (s['sesi'] as num).toInt(),
      jamMulai: s['jam_mulai'] as String,
      jamSelesai: s['jam_selesai'] as String,
    );
  }

  @override
  Future<ExpertHomeData> home(DateTime sekarang) async {
    final profil = await client
        .from('ahli_gizi')
        .select('gelar, instansi, profiles(nama_lengkap)')
        .eq('id', uid)
        .single();
    final rows = await client
        .from('reservasi')
        .select(_selectReservasi)
        .eq('schedule.ahli_gizi_id', uid)
        .inFilter('status', ['menunggu', 'terkonfirmasi', 'selesai']);
    final hari = hanyaTanggal(sekarang);
    final items = rows.map(_item).toList()
      ..sort((a, b) => '${kunciTanggal(a.tanggal)} ${a.jamMulai}'.compareTo('${kunciTanggal(b.tanggal)} ${b.jamMulai}'));
    return ExpertHomeData(
      namaLengkap: ((profil['profiles'] as _Row?)?['nama_lengkap'] as String?) ?? 'Ahli Gizi',
      gelar: profil['gelar'] as String? ?? '',
      instansi: profil['instansi'] as String? ?? '',
      hariIni: [
        for (final i in items)
          if (hanyaTanggal(i.tanggal) == hari && (i.status == 'terkonfirmasi' || i.status == 'selesai')) i,
      ],
      permintaan: [
        for (final i in items)
          if (i.status == 'menunggu' && !hanyaTanggal(i.tanggal).isBefore(hari)) i,
      ],
    );
  }

  /// Hanya permintaan yang masih 'menunggu' yang bisa diproses. RLS yang
  /// menolak tidak melempar error melainkan 0 baris, jadi hasilnya dicek.
  Future<void> _ubahStatus(int id, String status, String? alasan) async {
    final hasil = await client
        .from('reservasi')
        .update({
          'status': status,
          if (alasan != null && alasan.trim().isNotEmpty) 'alasan': alasan.trim(),
        })
        .eq('id', id)
        .eq('status', 'menunggu')
        .select('id');
    if (hasil.isEmpty) {
      throw StateError('Permintaan sudah diproses atau bukan milik Anda.');
    }
  }

  @override
  Future<void> terima(int reservasiId) => _ubahStatus(reservasiId, 'terkonfirmasi', null);

  @override
  Future<void> tolak(int reservasiId, {String? alasan}) => _ubahStatus(reservasiId, 'ditolak', alasan);

  @override
  Future<void> mintaReschedule(int reservasiId, {String? alasan}) =>
      _ubahStatus(reservasiId, 'reschedule', alasan);

  // ---------------- Kelola jadwal ----------------

  static const _selectSlot =
      '*, reservasi!reservasi_jadwal_id_fkey(id, status, mahasiswa(prodi, profiles(nama_lengkap)))';

  ExpertSlot _slot(_Row r) {
    SlotPemesan? pemesan;
    final list = r['reservasi'];
    if (list is List) {
      for (final b in list.cast<_Row>()) {
        final status = b['status'] as String;
        if (status == 'ditolak' || status == 'dibatalkan') continue;
        final m = (b['mahasiswa'] as _Row?) ?? {};
        pemesan = SlotPemesan(
          reservasiId: (b['id'] as num).toInt(),
          status: status,
          nama: ((m['profiles'] as _Row?)?['nama_lengkap'] as String?) ?? 'Mahasiswa',
          prodi: m['prodi'] as String? ?? '',
        );
        break;
      }
    }
    return ExpertSlot(
      id: (r['id'] as num).toInt(),
      tanggal: DateTime.parse(r['tanggal'] as String),
      sesi: (r['sesi'] as num).toInt(),
      jamMulai: r['jam_mulai'] as String,
      jamSelesai: r['jam_selesai'] as String,
      platform: r['platform'] as String? ?? 'google_meet',
      aktif: r['is_aktif'] as bool? ?? true,
      pemesan: pemesan,
    );
  }

  @override
  Future<List<ExpertSlot>> slotHari(DateTime tanggal) async {
    final rows = await client
        .from('jadwal_ahli_gizi')
        .select(_selectSlot)
        .eq('ahli_gizi_id', uid)
        .eq('tanggal', kunciTanggal(tanggal))
        .order('sesi');
    return rows.map(_slot).toList();
  }

  Future<ExpertSlot> _ambil(int id) async =>
      _slot(await client.from('jadwal_ahli_gizi').select(_selectSlot).eq('id', id).eq('ahli_gizi_id', uid).single());

  @override
  Future<ExpertSlot> tambahSlot({
    required DateTime tanggal,
    required int sesi,
    String platform = 'zoom',
  }) async {
    final jam = jamSesiStandar[sesi];
    if (jam == null) throw StateError('Sesi harus 1 sampai $maksSesiPerHari.');
    try {
      final row = await client
          .from('jadwal_ahli_gizi')
          .insert({
            'ahli_gizi_id': uid,
            'tanggal': kunciTanggal(tanggal),
            'sesi': sesi,
            'jam_mulai': jam.$1,
            'jam_selesai': jam.$2,
            'platform': platform,
          })
          .select('id')
          .single();
      return await _ambil((row['id'] as num).toInt());
    } on PostgrestException catch (e) {
      if (e.code == '23505') throw StateError('Sesi $sesi sudah ada di hari ini.');
      rethrow;
    }
  }

  Future<void> _pastikanBelumDipesan(int slotId) async {
    final slot = await _ambil(slotId);
    if (slot.terkunci) throw StateError('Sesi sudah dipesan mahasiswa dan terkunci.');
  }

  @override
  Future<ExpertSlot> ubahSlot(int slotId, {String? platform, bool? aktif}) async {
    await _pastikanBelumDipesan(slotId);
    final hasil = await client
        .from('jadwal_ahli_gizi')
        .update({
          'platform': ?platform,
          'is_aktif': ?aktif,
        })
        .eq('id', slotId)
        .eq('ahli_gizi_id', uid)
        .select('id');
    if (hasil.isEmpty) throw StateError('Sesi tidak ditemukan atau bukan milik Anda.');
    return _ambil(slotId);
  }

  @override
  Future<void> hapusSlot(int slotId) async {
    await _pastikanBelumDipesan(slotId);
    try {
      final hasil = await client
          .from('jadwal_ahli_gizi')
          .delete()
          .eq('id', slotId)
          .eq('ahli_gizi_id', uid)
          .select('id');
      if (hasil.isEmpty) throw StateError('Sesi tidak ditemukan atau bukan milik Anda.');
    } on PostgrestException catch (e) {
      if (e.code == '23503') {
        throw StateError('Sesi pernah dipesan sehingga tidak bisa dihapus. Nonaktifkan saja.');
      }
      rethrow;
    }
  }
}