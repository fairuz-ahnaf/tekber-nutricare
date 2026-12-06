// Dibuat oleh Azizah Alhasna NRP 5026241186
import '../models/catatan_makan.dart';

// Kontrak data Nutri Track (tabel food_diary). UI hanya bergantung pada
// interface ini, tidak pernah memanggil Supabase langsung.
// CRUD: Create (tambah), Read (daftar per tanggal), Update (ubah), Delete (hapus).
abstract interface class NutriTrackRepository {
  // Target kalori & makro harian mahasiswa.
  Future<TargetGizi> ambilTarget();

  // Semua catatan makan pada satu tanggal, urut jam.
  Future<List<CatatanMakan>> ambilCatatan(DateTime tanggal);

  // Hari berturut-turut yang punya catatan sampai [tanggal].
  Future<int> hitungStreak(DateTime tanggal);

  Future<CatatanMakan> tambahCatatan(CatatanMakan catatan);

  // RLS: hanya catatan milik sendiri yang dibuat < 7 hari lalu.
  // Melempar [NutriTrackException] bila ditolak.
  Future<void> ubahCatatan(CatatanMakan catatan);

  Future<void> hapusCatatan(int id);
}

class NutriTrackException implements Exception {
  final String pesan;
  const NutriTrackException(this.pesan);

  @override
  String toString() => pesan;
}
