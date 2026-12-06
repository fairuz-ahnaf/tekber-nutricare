// Dibuat oleh Azizah Alhasna NRP 5026241186
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/format.dart';
import '../../../core/supabase_config.dart';
import '../models/catatan_makan.dart';
import 'nutri_track_repository.dart';

// Implementasi Nutri Track untuk Supabase skema 2.0 (tabel food_diary).
// Catatan dari NutriPlate (sumber='nutriplate') ikut tampil karena tabelnya sama.
class SupabaseNutriTrackRepository implements NutriTrackRepository {
  final SupabaseClient _client;

  SupabaseNutriTrackRepository({SupabaseClient? client})
    : _client = client ?? supabase;

  // menus(stan(nama)) untuk teks "NutriPlate Kantin Pusat ITS".
  static const _kolom = '*, menus(stan(nama))';

  String get _uid {
    final id = _client.auth.currentUser?.id;
    if (id == null) {
      throw const NutriTrackException('Sesi habis. Silakan masuk lagi.');
    }
    return id;
  }

  @override
  Future<TargetGizi> ambilTarget() async {
    final row = await _client
        .from('mahasiswa')
        .select('target_kalori, target_karbo_g, target_protein_g, target_lemak_g')
        .eq('id', _uid)
        .maybeSingle();

    final kalori = (row?['target_kalori'] as num?)?.toInt();
    if (kalori == null || kalori <= 0) return TargetGizi.bawaan;

    final cadangan = TargetGizi.dariKalori(kalori);
    return TargetGizi(
      kalori: kalori,
      karboG: (row?['target_karbo_g'] as num?)?.toInt() ?? cadangan.karboG,
      proteinG:
          (row?['target_protein_g'] as num?)?.toInt() ?? cadangan.proteinG,
      lemakG: (row?['target_lemak_g'] as num?)?.toInt() ?? cadangan.lemakG,
    );
  }

  @override
  Future<List<CatatanMakan>> ambilCatatan(DateTime tanggal) async {
    final data = await _client
        .from('food_diary')
        .select(_kolom)
        .eq('mahasiswa_id', _uid)
        .eq('tanggal', formatTanggalDb(tanggal))
        .order('jam', ascending: true)
        .order('id', ascending: true);
    return data.map(CatatanMakan.fromMap).toList();
  }

  @override
  Future<int> hitungStreak(DateTime tanggal) async {
    final awal = tanggal.subtract(const Duration(days: 90));
    final data = await _client
        .from('food_diary')
        .select('tanggal')
        .eq('mahasiswa_id', _uid)
        .gte('tanggal', formatTanggalDb(awal))
        .lte('tanggal', formatTanggalDb(tanggal));
    final tercatat = {for (final row in data) row['tanggal'] as String};
    return hitungStreakDari(tercatat, tanggal);
  }

  @override
  Future<CatatanMakan> tambahCatatan(CatatanMakan catatan) async {
    final row = await _client
        .from('food_diary')
        .insert(catatan.toInsertMap(_uid))
        .select(_kolom)
        .single();
    return CatatanMakan.fromMap(row);
  }

  @override
  Future<void> ubahCatatan(CatatanMakan catatan) async {
    final hasil = await _client
        .from('food_diary')
        .update(catatan.toUpdateMap())
        .eq('id', catatan.id!)
        .select('id');
    // RLS tidak melempar error, hanya mengembalikan 0 baris.
    if (hasil.isEmpty) {
      throw const NutriTrackException(
        'Catatan yang lebih dari 7 hari tidak bisa diubah.',
      );
    }
  }

  @override
  Future<void> hapusCatatan(int id) async {
    final hasil = await _client
        .from('food_diary')
        .delete()
        .eq('id', id)
        .select('id');
    if (hasil.isEmpty) {
      throw const NutriTrackException(
        'Catatan yang lebih dari 7 hari tidak bisa dihapus.',
      );
    }
  }
}
