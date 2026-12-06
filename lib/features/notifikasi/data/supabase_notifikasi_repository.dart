// Dibuat oleh Azizah Alhasna NRP 5026241186
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase_config.dart';
import '../models/notifikasi.dart';
import 'notifikasi_repository.dart';

// Implementasi Notifikasi untuk Supabase skema 2.0 (tabel notifikasi).
// RLS sudah membatasi baris ke user_id = auth.uid(), filter user_id di sini
// hanya untuk memperjelas maksud query.
class SupabaseNotifikasiRepository implements NotifikasiRepository {
  final SupabaseClient _client;

  SupabaseNotifikasiRepository({SupabaseClient? client})
    : _client = client ?? supabase;

  String? get _userId => _client.auth.currentUser?.id;

  // reservasi(status) dipakai untuk badge "Terkonfirmasi".
  static const _kolom =
      'id, jenis, judul, pesan, is_read, created_at, reservasi(status)';

  @override
  Future<List<Notifikasi>> ambilNotifikasi() async {
    var query = _client.from('notifikasi').select(_kolom);
    final userId = _userId;
    if (userId != null) query = query.eq('user_id', userId);

    final data = await query.order('created_at', ascending: false).limit(50);
    return data.map(Notifikasi.fromMap).toList();
  }

  @override
  Future<void> tandaiDibaca(int id) async {
    await _client.from('notifikasi').update({'is_read': true}).eq('id', id);
  }

  @override
  Future<void> tandaiSemuaDibaca() async {
    var query = _client
        .from('notifikasi')
        .update({'is_read': true})
        .eq('is_read', false);
    final userId = _userId;
    if (userId != null) query = query.eq('user_id', userId);
    await query;
  }
}
