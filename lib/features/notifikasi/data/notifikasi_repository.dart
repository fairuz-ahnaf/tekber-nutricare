// Dibuat oleh Azizah Alhasna NRP 5026241186
import '../models/notifikasi.dart';

// Kontrak data Notifikasi. UI hanya bergantung pada interface ini,
// tidak pernah memanggil Supabase langsung.
//
// Operasi sesuai pembagian CRUD: Read (daftar) dan Update (tandai dibaca).
// Notifikasi dibuat otomatis oleh trigger database, jadi tidak ada Create.
abstract interface class NotifikasiRepository {
  // Notifikasi milik user yang login, terbaru lebih dulu.
  Future<List<Notifikasi>> ambilNotifikasi();

  // UPDATE notifikasi SET is_read = true WHERE id = ...
  Future<void> tandaiDibaca(int id);

  // UPDATE notifikasi SET is_read = true untuk semua yang belum dibaca.
  Future<void> tandaiSemuaDibaca();
}
