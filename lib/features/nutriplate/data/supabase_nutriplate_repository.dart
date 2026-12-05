import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/demo_session.dart';
import '../../../core/format.dart';
import '../../../core/supabase_config.dart';
import '../models/menu.dart';
import 'nutriplate_repository.dart';

// Implementasi NutriPlate untuk Supabase lokal skema 2.0 (DBML).
// Nama tabel/kolom mengikuti NutriCare_ERD.dbml.
class SupabaseNutriPlateRepository implements NutriPlateRepository {
  final SupabaseClient _client;
  final DemoSession session;

  SupabaseNutriPlateRepository({SupabaseClient? client, this.session = demoSession})
      : _client = client ?? supabase;

  String get _userId => _client.auth.currentUser?.id ?? session.userId;

  @override
  Future<List<Menu>> ambilMenus() async {
    // Jangan embed menu_ratings(rating): RLS hanya meloloskan rating milik
    // user yang login, sehingga rata-rata dari embed akan salah. Agregat
    // diambil terpisah dari view security-definer ringkasan_rating_menu.
    final data = await _client
        .from('menus')
        .select('*, stan(*), menu_alergen(*, alergen(nama)), menu_opsi_pesan(*)')
        .eq('is_active', true)
        .order('id');
    final ringkasan = await _client
        .from('ringkasan_rating_menu')
        .select('menu_id, rata_rating, jumlah_ulasan');

    final perMenu = <int, Map<String, dynamic>>{};
    for (final row in ringkasan) {
      perMenu[(row['menu_id'] as num).toInt()] = row;
    }

    return data.map((row) {
      final menu = Menu.fromMap(row);
      final rating = perMenu[menu.id];
      if (rating == null) return menu;
      return menu.copyWith(
        ratingRataRata: ((rating['rata_rating'] as num?) ?? 0).toDouble(),
        jumlahUlasan: ((rating['jumlah_ulasan'] as num?) ?? 0).toInt(),
      );
    }).toList();
  }

  @override
  Future<List<MenuReview>> ambilUlasan(int menuId) async {
    // View ulasan_menu hanya membuka nama depan pengulas (G-41).
    final data = await _client
        .from('ulasan_menu')
        .select()
        .eq('menu_id', menuId)
        .order('created_at', ascending: false);
    final ulasan = data.map((row) => MenuReview.fromMap(row)).toList();
    ulasan.sort((a, b) {
      if (a.milikSaya != b.milikSaya) return a.milikSaya ? -1 : 1;
      final aTeks = a.ulasan?.isNotEmpty ?? false;
      final bTeks = b.ulasan?.isNotEmpty ?? false;
      if (aTeks != bTeks) return aTeks ? -1 : 1;
      return b.createdAt.compareTo(a.createdAt);
    });
    return ulasan;
  }

  @override
  Future<MenuReview> kirimUlasan({
    required int menuId,
    required int rating,
    String? ulasan,
  }) async {
    // Upsert pada (menu_id, mahasiswa_id): kirim ulang = update (K5).
    final data = await _client
        .from('menu_ratings')
        .upsert({
          'menu_id': menuId,
          'mahasiswa_id': _userId,
          'rating': rating,
          'ulasan': (ulasan?.trim().isEmpty ?? true) ? null : ulasan!.trim(),
        }, onConflict: 'menu_id,mahasiswa_id')
        .select()
        .single();
    return MenuReview(
      id: (data['id'] as num).toInt(),
      menuId: menuId,
      namaTampil: session.namaDepan,
      rating: (data['rating'] as num).toInt(),
      ulasan: data['ulasan'] as String?,
      createdAt:
          DateTime.tryParse((data['created_at'] as String?) ?? '') ??
          DateTime.now(),
      milikSaya: true,
    );
  }

  @override
  Future<double> totalKaloriHariIni({DateTime? tanggal}) async {
    final hariIni = tanggal ?? DateTime.now();
    final data = await _client
        .from('ringkasan_harian')
        .select('total_kalori')
        .eq('mahasiswa_id', _userId)
        .eq('tanggal', formatTanggalDb(hariIni))
        .maybeSingle();
    return ((data?['total_kalori'] as num?) ?? 0).toDouble();
  }

  @override
  Future<void> catatKeDiary({
    required Menu menu,
    required double porsi,
    required String waktuMakan,
    String? catatan,
    DateTime? sekarang,
  }) async {
    final kini = sekarang ?? DateTime.now();
    final entry = DiaryEntry(
      id: 0,
      menuId: menu.id,
      namaMakanan: menu.nama,
      waktuMakan: waktuMakan,
      tanggal: kini,
      porsi: porsi,
      kalori: menu.kalori * porsi,
      karboG: menu.karboG * porsi,
      proteinG: menu.proteinG * porsi,
      lemakG: menu.lemakG * porsi,
      catatan: catatan,
    );
    await _client.from('food_diary').insert({
      ...entry.toMap(_userId),
      'jam': kini.toIso8601String().substring(11, 19),
    });
  }
}
