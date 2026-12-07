// Dibuat oleh Muhammad Fairuz Ahnaf (NRP 5026241169)
import '../models/expert_schedule_models.dart';

/// Kontrak data Homepage & Kelola Jadwal ahli gizi.
/// Dipisah dari ExpertRepository supaya modul pasien / resume tidak terganggu.
abstract interface class ExpertScheduleRepository {
  // ---- Homepage (Read, Update) ----

  /// Sapaan + sesi hari ini + permintaan reservasi yang menunggu.
  Future<ExpertHomeData> home(DateTime sekarang);

  /// UPDATE reservasi -> 'terkonfirmasi'.
  Future<void> terima(int reservasiId);

  /// UPDATE reservasi -> 'ditolak' (+ alasan).
  Future<void> tolak(int reservasiId, {String? alasan});

  /// UPDATE reservasi -> 'reschedule': mahasiswa diminta memilih jadwal baru.
  Future<void> mintaReschedule(int reservasiId, {String? alasan});

  // ---- Kelola Jadwal (Create, Read, Update, Delete) ----

  /// Read: seluruh slot ahli gizi pada satu tanggal, urut sesi.
  Future<List<ExpertSlot>> slotHari(DateTime tanggal);

  /// Create: slot baru memakai jam standar sesi.
  Future<ExpertSlot> tambahSlot({
    required DateTime tanggal,
    required int sesi,
    String platform = 'zoom',
  });

  /// Update: aktif / nonaktif dan platform. Slot terisi terkunci.
  Future<ExpertSlot> ubahSlot(int slotId, {String? platform, bool? aktif});

  /// Delete: hanya slot yang belum dipesan.
  Future<void> hapusSlot(int slotId);
}