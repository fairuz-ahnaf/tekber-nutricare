import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/demo_session.dart';
import '../../../core/format.dart';
import '../../../core/supabase_config.dart';
import '../models/menu.dart';
import '../models/menu_form.dart';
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

  // ---- Dibuat oleh Muhammad Fairuz Ahnaf (NRP 5026241169) ----
  // CRUD data menu. RLS: menus_write hanya untuk admin / ahli_gizi.

  static const _selectMenu =
      '*, stan(*), menu_alergen(*, alergen(nama)), menu_opsi_pesan(*)';

  @override
  Future<bool> bolehKelolaMenu() async {
    final uid = _client.auth.currentUser?.id;
    if (uid == null) return false;
    final data = await _client
        .from('profiles')
        .select('role')
        .eq('id', uid)
        .maybeSingle();
    final peran = data?['role'] as String?;
    return peran == 'admin' || peran == 'ahli_gizi';
  }

  @override
  Future<List<Stan>> ambilStan() async {
    final data = await _client
        .from('stan')
        .select()
        .eq('is_active', true)
        .order('nama');
    return data.map((row) => Stan.fromMap(row)).toList();
  }

  @override
  Future<List<AlergenOption>> ambilAlergen() async {
    final data = await _client.from('alergen').select('id, nama').order('nama');
    return data.map((row) => AlergenOption.fromMap(row)).toList();
  }

  @override
  Future<Menu> buatMenu(MenuForm form) async {
    final baris = await _client
        .from('menus')
        .insert({...form.toMenuMap(), 'created_by': _userId})
        .select('id')
        .single();
    final id = (baris['id'] as num).toInt();
    try {
      await _simpanRelasi(id, form);
    } catch (_) {
      // Supabase tidak punya transaksi di sisi klien: batalkan menu setengah jadi.
      await _client.from('menus').delete().eq('id', id);
      rethrow;
    }
    return _ambilSatu(id);
  }

  @override
  Future<Menu> ubahMenu(int menuId, MenuForm form) async {
    final diubah = await _client
        .from('menus')
        .update({
          ...form.toMenuMap(),
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        })
        .eq('id', menuId)
        .select('id');
    // RLS yang menolak tidak melempar error, hanya mengembalikan 0 baris.
    if (diubah.isEmpty) {
      throw Exception('Menu tidak ditemukan atau kamu tidak punya izin.');
    }
    await _simpanRelasi(menuId, form);
    return _ambilSatu(menuId);
  }

  @override
  Future<void> hapusMenu(int menuId) async {
    final diubah = await _client
        .from('menus')
        .update({
          'is_active': false,
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        })
        .eq('id', menuId)
        .select('id');
    if (diubah.isEmpty) {
      throw Exception('Menu tidak ditemukan atau kamu tidak punya izin.');
    }
  }

  // Mengganti seluruh menu_alergen & menu_opsi_pesan milik satu menu.
  Future<void> _simpanRelasi(int menuId, MenuForm form) async {
    await _client.from('menu_alergen').delete().eq('menu_id', menuId);
    await _client.from('menu_opsi_pesan').delete().eq('menu_id', menuId);
    if (form.alergen.isNotEmpty) {
      await _client.from('menu_alergen').insert([
        for (final a in form.alergen)
          {
            'menu_id': menuId,
            'alergen_id': a.alergenId,
            'keterangan': a.keterangan.trim().isEmpty
                ? null
                : a.keterangan.trim(),
          },
      ]);
    }
    if (form.opsiPesan.isNotEmpty) {
      await _client.from('menu_opsi_pesan').insert([
        for (final label in form.opsiPesan)
          {'menu_id': menuId, 'label': label},
      ]);
    }
  }

  Future<Menu> _ambilSatu(int menuId) async {
    final data = await _client
        .from('menus')
        .select(_selectMenu)
        .eq('id', menuId)
        .single();
    final menu = Menu.fromMap(data);
    final rating = await _client
        .from('ringkasan_rating_menu')
        .select('rata_rating, jumlah_ulasan')
        .eq('menu_id', menuId)
        .maybeSingle();
    if (rating == null) return menu;
    return menu.copyWith(
      ratingRataRata: ((rating['rata_rating'] as num?) ?? 0).toDouble(),
      jumlahUlasan: ((rating['jumlah_ulasan'] as num?) ?? 0).toInt(),
    );
  }
  // ------------------------------------------------------------
}