import '../../../core/demo_session.dart';
import '../models/consultation_models.dart';
import 'consultation_repository.dart';
import 'consultation_seed.dart';

// Implementasi konsultasi tanpa database. Status slot dihitung dari daftar
// reservasi, meniru view jadwal_dengan_status + unique index parsial:
// slot bebas lagi setelah reservasi dibatalkan atau di-reschedule.
class InMemoryConsultationRepository implements ConsultationRepository {
  final DemoSession session;
  final Duration delay;
  final DateTime Function() clock;
  bool gagal;

  final List<JadwalSlot> _jadwal;
  final List<Map<String, dynamic>> _reservasi;
  final ResumeKonsultasi _resume;

  InMemoryConsultationRepository({
    this.session = demoSession,
    this.delay = Duration.zero,
    DateTime Function()? clock,
    this.gagal = false,
  }) : clock = clock ?? DateTime.now,
       _jadwal = seedJadwal((clock ?? DateTime.now)()),
       _reservasi = seedReservasi(),
       _resume = seedResume();

  Future<void> _tunggu() async {
    if (delay > Duration.zero) await Future.delayed(delay);
    if (gagal) throw Exception('Mode gagal diaktifkan (simulasi).');
  }

  static const _statusAktif = {'menunggu', 'terkonfirmasi', 'reschedule'};

  Map<String, dynamic>? _reservasiAktifPada(int jadwalId) {
    for (final r in _reservasi) {
      if (r['jadwal_id'] == jadwalId && _statusAktif.contains(r['status'])) {
        return r;
      }
    }
    return null;
  }

  StatusSlot _statusSlot(JadwalSlot slot) {
    if (slot.mulai.isBefore(clock())) return StatusSlot.lewat;
    if (_reservasiAktifPada(slot.id) != null) return StatusSlot.terisi;
    return StatusSlot.tersedia;
  }

  JadwalSlot _denganStatus(JadwalSlot slot) {
    final pemilik = _reservasiAktifPada(slot.id);
    return slot.copyWith(
      status: _statusSlot(slot),
      // reservasi_id hanya dibuka bila milik sendiri (kontrak DB lokal).
      reservasiId: pemilik != null && pemilik['mahasiswa_id'] == session.userId
          ? pemilik['id'] as int
          : null,
    );
  }

  AhliGizi _ahli(String id) =>
      seedAhliGizi().firstWhere((a) => a.id == id);

  @override
  Future<List<AhliGizi>> ambilAhliGizi() async {
    await _tunggu();
    return seedAhliGizi();
  }

  @override
  Future<List<JadwalSlot>> ambilJadwal(
    String ahliGiziId,
    DateTime tanggal,
  ) async {
    await _tunggu();
    return _jadwal
        .where(
          (j) =>
              j.ahliGiziId == ahliGiziId &&
              j.tanggal.year == tanggal.year &&
              j.tanggal.month == tanggal.month &&
              j.tanggal.day == tanggal.day,
        )
        .map(_denganStatus)
        .toList()
      ..sort((a, b) => a.sesi.compareTo(b.sesi));
  }

  @override
  Future<List<Reservasi>> ambilReservasiSaya() async {
    await _tunggu();
    final milik = _reservasi.where(
      (r) => r['mahasiswa_id'] == session.userId,
    );
    return milik.map(_bangunReservasi).toList()
      ..sort((a, b) => b.jadwal.mulai.compareTo(a.jadwal.mulai));
  }

  Reservasi _bangunReservasi(Map<String, dynamic> r) {
    final jadwal = _jadwal.firstWhere((j) => j.id == r['jadwal_id']);
    final selesai = r['status'] == 'selesai';
    return Reservasi(
      id: r['id'] as int,
      jadwalId: r['jadwal_id'] as int,
      jadwalIdLama: r['jadwal_id_lama'] as int?,
      status: statusReservasiDariString(r['status'] as String?),
      topik: r['topik'] as String?,
      linkMeeting: r['link_meeting'] as String?,
      alasan: r['alasan'] as String?,
      jadwal: _denganStatus(jadwal),
      ahliGizi: _ahli(jadwal.ahliGiziId),
      resume: selesai ? _resume : null,
    );
  }

  @override
  Future<Reservasi> buatReservasi({
    required int jadwalId,
    String? topik,
  }) async {
    await _tunggu();
    final slot = _denganStatus(
      _jadwal.firstWhere((j) => j.id == jadwalId),
    );
    if (slot.status != StatusSlot.tersedia) {
      throw const SlotPenuhException();
    }
    final baru = <String, dynamic>{
      'id': _reservasi.fold(0, (m, r) => m > (r['id'] as int) ? m : r['id'] as int) + 1,
      'mahasiswa_id': session.userId,
      'jadwal_id': jadwalId,
      'status': 'menunggu',
      'topik': topik,
      'link_meeting': null,
    };
    _reservasi.add(baru);
    return _bangunReservasi(baru);
  }

  @override
  Future<void> reschedule({
    required int reservasiId,
    required int jadwalIdBaru,
    String? alasan,
  }) async {
    await _tunggu();
    final r = _reservasi.firstWhere(
      (r) => r['id'] == reservasiId && r['mahasiswa_id'] == session.userId,
    );
    final sekarang = clock();
    final lama = _bangunReservasi(r);
    if (!lama.bisaReschedule(sekarang)) {
      throw StateError(
        'Reschedule hanya bisa dilakukan paling lambat H-1 sebelum sesi.',
      );
    }
    final slotBaru = _denganStatus(
      _jadwal.firstWhere((j) => j.id == jadwalIdBaru),
    );
    if (slotBaru.status != StatusSlot.tersedia) {
      throw const SlotPenuhException();
    }
    r['jadwal_id_lama'] = r['jadwal_id'];
    r['jadwal_id'] = jadwalIdBaru;
    r['status'] = 'reschedule';
    if (alasan != null && alasan.isNotEmpty) r['alasan'] = alasan;
  }

  @override
  Future<void> batalkan({required int reservasiId, String? alasan}) async {
    await _tunggu();
    final r = _reservasi.firstWhere(
      (r) => r['id'] == reservasiId && r['mahasiswa_id'] == session.userId,
    );
    r['status'] = 'dibatalkan';
    if (alasan != null && alasan.isNotEmpty) r['alasan'] = alasan;
  }
}
