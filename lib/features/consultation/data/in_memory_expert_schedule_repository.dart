// Dibuat oleh Muhammad Fairuz Ahnaf (NRP 5026241169)
import '../models/expert_schedule_models.dart';
import 'expert_schedule_repository.dart';

class _Booking {
  _Booking({
    required this.id,
    required this.slotId,
    required this.studentId,
    required this.nama,
    required this.prodi,
    this.topik,
    required this.status,
  });
  final int id;
  final int slotId;
  final String studentId;
  final String nama;
  final String prodi;
  final String? topik;
  String status;
}

/// Data contoh (mode memory) mengikuti desain 07-home & 09-kelola-jadwal.
/// ID reservasi 1-3 dan studentId demo-0..2 sama dengan MemoryExpertRepository
/// supaya tombol "Lihat detail" / "Masuk ruang sesi" menemukan pasiennya.
class InMemoryExpertScheduleRepository implements ExpertScheduleRepository {
  InMemoryExpertScheduleRepository({DateTime? sekarang, this.gagal = false})
    : _sekarang = sekarang ?? DateTime.now() {
    final hari = hanyaTanggal(_sekarang);
    final besok = hari.add(const Duration(days: 1));
    ExpertSlot slot(DateTime t, int sesi, {bool aktif = true, String platform = 'zoom'}) {
      final jam = jamSesiStandar[sesi]!;
      return ExpertSlot(
        id: _idSlot++,
        tanggal: t,
        sesi: sesi,
        jamMulai: jam.$1,
        jamSelesai: jam.$2,
        platform: platform,
        aktif: aktif,
      );
    }

    final nadia = slot(hari, 1);
    final raka = slot(hari, 2);
    final nonaktif = slot(hari, 3, aktif: false);
    final bagus = slot(besok, 2);
    final kosong = slot(besok, 1);
    _slots.addAll([nadia, raka, nonaktif, bagus, kosong]);
    _bookings.addAll([
      _Booking(id: 2, slotId: nadia.id, studentId: 'demo-1', nama: 'Nadia Putri', prodi: 'S1 Teknik Kimia', topik: 'Alergi kacang', status: 'terkonfirmasi'),
      _Booking(id: 1, slotId: raka.id, studentId: 'demo-0', nama: 'Raka Adiputra', prodi: 'S1 Sistem Informasi', topik: 'Defisit kalori', status: 'selesai'),
      _Booking(id: 3, slotId: bagus.id, studentId: 'demo-2', nama: 'Bagus Pratama', prodi: 'Teknik Mesin', status: 'menunggu'),
    ]);
  }

  final DateTime _sekarang;

  /// true = semua operasi melempar error (untuk tes error state).
  bool gagal;
  int _idSlot = 1;
  final List<ExpertSlot> _slots = [];
  final List<_Booking> _bookings = [];

  void _cek() {
    if (gagal) throw StateError('Data tidak dapat dimuat.');
  }

  _Booking? _bookingSlot(int slotId) {
    for (final b in _bookings) {
      if (b.slotId == slotId && b.status != 'ditolak' && b.status != 'dibatalkan') return b;
    }
    return null;
  }

  ExpertSlot _isi(ExpertSlot s) {
    final b = _bookingSlot(s.id);
    if (b == null) return s;
    return ExpertSlot(
      id: s.id,
      tanggal: s.tanggal,
      sesi: s.sesi,
      jamMulai: s.jamMulai,
      jamSelesai: s.jamSelesai,
      platform: s.platform,
      aktif: s.aktif,
      pemesan: SlotPemesan(reservasiId: b.id, status: b.status, nama: b.nama, prodi: b.prodi),
    );
  }

  ExpertSessionItem _item(_Booking b) {
    final s = _slots.firstWhere((x) => x.id == b.slotId);
    return ExpertSessionItem(
      reservasiId: b.id,
      studentId: b.studentId,
      nama: b.nama,
      prodi: b.prodi,
      topik: b.topik,
      status: b.status,
      tanggal: s.tanggal,
      sesi: s.sesi,
      jamMulai: s.jamMulai,
      jamSelesai: s.jamSelesai,
    );
  }

  @override
  Future<ExpertHomeData> home(DateTime sekarang) async {
    _cek();
    final hari = hanyaTanggal(sekarang);
    final items = _bookings.map(_item).toList()
      ..sort((a, b) => '${kunciTanggal(a.tanggal)} ${a.jamMulai}'.compareTo('${kunciTanggal(b.tanggal)} ${b.jamMulai}'));
    return ExpertHomeData(
      namaLengkap: 'dr. Sari Wulandari',
      gelar: 'Sp.GK',
      instansi: 'Mitra Kampus Sehat ITS',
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

  _Booking _menunggu(int id) {
    final b = _bookings.where((x) => x.id == id && x.status == 'menunggu');
    if (b.isEmpty) throw StateError('Permintaan sudah diproses atau tidak ditemukan.');
    return b.first;
  }

  @override
  Future<void> terima(int reservasiId) async {
    _cek();
    _menunggu(reservasiId).status = 'terkonfirmasi';
  }

  @override
  Future<void> tolak(int reservasiId, {String? alasan}) async {
    _cek();
    _menunggu(reservasiId).status = 'ditolak';
  }

  @override
  Future<void> mintaReschedule(int reservasiId, {String? alasan}) async {
    _cek();
    _menunggu(reservasiId).status = 'reschedule';
  }

  @override
  Future<List<ExpertSlot>> slotHari(DateTime tanggal) async {
    _cek();
    final t = hanyaTanggal(tanggal);
    return [
      for (final s in _slots)
        if (s.tanggal == t) _isi(s),
    ]..sort((a, b) => a.sesi.compareTo(b.sesi));
  }

  @override
  Future<ExpertSlot> tambahSlot({
    required DateTime tanggal,
    required int sesi,
    String platform = 'zoom',
  }) async {
    _cek();
    final hariIni = await slotHari(tanggal);
    final error = validasiTambahSlot(slotHari: hariIni, tanggal: tanggal, sesi: sesi, sekarang: _sekarang);
    if (error != null) throw StateError(error);
    final jam = jamSesiStandar[sesi]!;
    final baru = ExpertSlot(
      id: _idSlot++,
      tanggal: hanyaTanggal(tanggal),
      sesi: sesi,
      jamMulai: jam.$1,
      jamSelesai: jam.$2,
      platform: platform,
    );
    _slots.add(baru);
    return baru;
  }

  int _indeks(int slotId) {
    final i = _slots.indexWhere((s) => s.id == slotId);
    if (i < 0) throw StateError('Sesi tidak ditemukan.');
    if (_bookingSlot(slotId) != null) {
      throw StateError('Sesi sudah dipesan mahasiswa dan terkunci.');
    }
    return i;
  }

  @override
  Future<ExpertSlot> ubahSlot(int slotId, {String? platform, bool? aktif}) async {
    _cek();
    final i = _indeks(slotId);
    _slots[i] = _slots[i].copyWith(platform: platform, aktif: aktif);
    return _slots[i];
  }

  @override
  Future<void> hapusSlot(int slotId) async {
    _cek();
    _slots.removeAt(_indeks(slotId));
  }
}