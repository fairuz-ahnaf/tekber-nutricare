import '../models/consultation_models.dart';

// Kontrak data konsultasi. UI tidak memanggil Supabase langsung.
abstract interface class ConsultationRepository {
  Future<List<AhliGizi>> ambilAhliGizi();

  // Slot untuk satu ahli gizi pada satu tanggal, dengan status
  // tersedia/terisi/nonaktif/lewat (view jadwal_dengan_status).
  Future<List<JadwalSlot>> ambilJadwal(String ahliGiziId, DateTime tanggal);

  Future<List<Reservasi>> ambilReservasiSaya();

  // Insert reservasi status='menunggu'. Melempar [SlotPenuhException]
  // bila slot sudah terisi (unique index parsial 23505 di Supabase).
  Future<Reservasi> buatReservasi({required int jadwalId, String? topik});

  // K7/D-13: ganti jadwal_id, isi jadwal_id_lama, status='reschedule'.
  Future<void> reschedule({
    required int reservasiId,
    required int jadwalIdBaru,
    String? alasan,
  });

  // K6: soft delete -> status='dibatalkan', riwayat tetap tersimpan.
  Future<void> batalkan({required int reservasiId, String? alasan});
}

class SlotPenuhException implements Exception {
  final String pesan;
  const SlotPenuhException([
    this.pesan =
        'Slot ini baru saja terisi mahasiswa lain. Silakan pilih sesi lain.',
  ]);

  @override
  String toString() => pesan;
}
