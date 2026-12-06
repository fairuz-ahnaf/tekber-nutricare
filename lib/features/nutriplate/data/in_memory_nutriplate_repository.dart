import '../../../core/demo_session.dart';
import '../models/menu.dart';
import '../models/menu_form.dart';
import 'nutriplate_repository.dart';
import 'nutriplate_seed.dart';

// Implementasi default tanpa database. Perubahan bertahan selama app hidup.
// `delay`/`gagal` disediakan untuk mengetes state loading & error di UI.
class InMemoryNutriPlateRepository implements NutriPlateRepository {
  final DemoSession session;
  final Duration delay;
  bool gagal;
  // Dibuat oleh Muhammad Fairuz Ahnaf (NRP 5026241169)
  // Mode memory tidak punya peran login, jadi default true agar CRUD bisa dicoba.
  bool bolehKelola;

  final List<DiaryEntry> diary;
  final List<MenuReview> _ulasan;
  final List<Menu> _menus;
  // Dibuat oleh Muhammad Fairuz Ahnaf (NRP 5026241169)
  late final List<Stan> _stan = _stanUnik(_menus);
  int _idBerikut = 1000;

  InMemoryNutriPlateRepository({
    this.session = demoSession,
    this.delay = Duration.zero,
    this.gagal = false,
    this.bolehKelola = true,
    DateTime? sekarang,
  }) : _menus = seedMenus(sekarang ?? DateTime.now()),
       _ulasan = seedUlasan(sekarang ?? DateTime.now()),
       diary = seedDiaryHariIni(sekarang ?? DateTime.now());

  Future<void> _tunggu() async {
    if (delay > Duration.zero) await Future.delayed(delay);
    if (gagal) throw Exception('Mode gagal diaktifkan (simulasi).');
  }

  @override
  Future<List<Menu>> ambilMenus() async {
    await _tunggu();
    return _menus.map((m) => m.copyWith(
      ratingRataRata: _rataRata(m.id),
      jumlahUlasan: _jumlah(m.id),
    )).toList();
  }

  double _rataRata(int menuId) {
    final milik = _ulasan.where((u) => u.menuId == menuId).toList();
    if (milik.isEmpty) return 0;
    return milik.fold(0, (sum, u) => sum + u.rating) / milik.length;
  }

  int _jumlah(int menuId) => _ulasan.where((u) => u.menuId == menuId).length;

  @override
  Future<List<MenuReview>> ambilUlasan(int menuId) async {
    await _tunggu();
    final milik = _ulasan.where((u) => u.menuId == menuId).toList()
      ..sort((a, b) {
        // Ulasan sendiri & yang punya teks tampil lebih dulu.
        if (a.milikSaya != b.milikSaya) return a.milikSaya ? -1 : 1;
        final aTeks = a.ulasan?.isNotEmpty ?? false;
        final bTeks = b.ulasan?.isNotEmpty ?? false;
        if (aTeks != bTeks) return aTeks ? -1 : 1;
        return b.createdAt.compareTo(a.createdAt);
      });
    return milik;
  }

  @override
  Future<MenuReview> kirimUlasan({
    required int menuId,
    required int rating,
    String? ulasan,
  }) async {
    await _tunggu();
    final index = _ulasan.indexWhere(
      (u) => u.menuId == menuId && u.milikSaya,
    );
    final baru = MenuReview(
      id: index >= 0 ? _ulasan[index].id : _ulasan.length + 10000,
      menuId: menuId,
      namaTampil: session.namaDepan,
      rating: rating,
      ulasan: ulasan?.trim().isEmpty ?? true ? null : ulasan!.trim(),
      createdAt: DateTime.now(),
      milikSaya: true,
    );
    if (index >= 0) {
      _ulasan[index] = baru; // upsert: tidak menambah baris
    } else {
      _ulasan.add(baru);
    }
    return baru;
  }

  @override
  Future<double> totalKaloriHariIni({DateTime? tanggal}) async {
    await _tunggu();
    final hariIni = tanggal ?? DateTime.now();
    return diary
        .where(
          (e) =>
              e.tanggal.year == hariIni.year &&
              e.tanggal.month == hariIni.month &&
              e.tanggal.day == hariIni.day,
        )
        .fold<double>(0.0, (sum, e) => sum + e.kalori);
  }

  @override
  Future<void> catatKeDiary({
    required Menu menu,
    required double porsi,
    required String waktuMakan,
    String? catatan,
    DateTime? sekarang,
  }) async {
    await _tunggu();
    final kini = sekarang ?? DateTime.now();
    diary.add(
      DiaryEntry(
        id: diary.length + 1,
        menuId: menu.id,
        namaMakanan: menu.nama,
        waktuMakan: waktuMakan,
        tanggal: DateTime(kini.year, kini.month, kini.day),
        porsi: porsi,
        kalori: menu.kalori * porsi,
        karboG: menu.karboG * porsi,
        proteinG: menu.proteinG * porsi,
        lemakG: menu.lemakG * porsi,
        catatan: catatan,
      ),
    );
  }

  // ---- Dibuat oleh Muhammad Fairuz Ahnaf (NRP 5026241169) ----
  // CRUD data menu. Perubahan hanya bertahan selama app hidup.

  static const _alergenContoh = [
    AlergenOption(id: 1, nama: 'Kacang tanah'),
    AlergenOption(id: 2, nama: 'Kacang pohon (mete)'),
    AlergenOption(id: 3, nama: 'Susu / laktosa'),
    AlergenOption(id: 4, nama: 'Seafood'),
    AlergenOption(id: 5, nama: 'Gluten'),
    AlergenOption(id: 6, nama: 'Telur'),
  ];

  static List<Stan> _stanUnik(List<Menu> menus) {
    final hasil = <int, Stan>{};
    for (final m in menus) {
      hasil.putIfAbsent(m.stan.id, () => m.stan);
    }
    return hasil.values.toList();
  }

  @override
  Future<bool> bolehKelolaMenu() async {
    await _tunggu();
    return bolehKelola;
  }

  @override
  Future<List<Stan>> ambilStan() async {
    await _tunggu();
    return List.unmodifiable(_stan);
  }

  @override
  Future<List<AlergenOption>> ambilAlergen() async {
    await _tunggu();
    return _alergenContoh;
  }

  Menu _susunMenu(int id, MenuForm form) {
    final stan = _stan.firstWhere(
      (s) => s.id == form.stanId,
      orElse: () => throw StateError('Stan tidak ditemukan.'),
    );
    return Menu(
      id: id,
      stan: stan,
      nama: form.nama.trim(),
      deskripsi: form.deskripsi.trim(),
      kategori: form.kategori,
      harga: form.harga,
      porsi: form.porsi.trim().isEmpty ? 'Porsi normal' : form.porsi.trim(),
      kalori: form.kalori,
      karboG: form.karboG,
      proteinG: form.proteinG,
      lemakG: form.lemakG,
      seratG: form.seratG,
      komposisi: form.komposisi,
      sumberGizi: form.sumberGizi.trim().isEmpty ? 'TKPI' : form.sumberGizi,
      alergen: [
        for (final a in form.alergen)
          MenuAlergen(
            alergenId: a.alergenId,
            nama: _alergenContoh
                .firstWhere(
                  (o) => o.id == a.alergenId,
                  orElse: () => AlergenOption(id: a.alergenId, nama: '?'),
                )
                .nama,
            keterangan: a.keterangan,
          ),
      ],
      opsiPesan: [
        for (final label in form.opsiPesan)
          OpsiPesan(id: _idBerikut++, label: label),
      ],
    );
  }

  @override
  Future<Menu> buatMenu(MenuForm form) async {
    await _tunggu();
    final baru = _susunMenu(_idBerikut++, form);
    _menus.add(baru);
    return baru;
  }

  @override
  Future<Menu> ubahMenu(int menuId, MenuForm form) async {
    await _tunggu();
    final index = _menus.indexWhere((m) => m.id == menuId);
    if (index < 0) throw StateError('Menu tidak ditemukan.');
    final baru = _susunMenu(menuId, form);
    _menus[index] = baru;
    return baru;
  }

  @override
  Future<void> hapusMenu(int menuId) async {
    await _tunggu();
    final index = _menus.indexWhere((m) => m.id == menuId);
    if (index < 0) throw StateError('Menu tidak ditemukan.');
    _menus.removeAt(index);
  }
  // ------------------------------------------------------------
}