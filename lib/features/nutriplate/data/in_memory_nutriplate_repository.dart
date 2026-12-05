import '../../../core/demo_session.dart';
import '../models/menu.dart';
import 'nutriplate_repository.dart';
import 'nutriplate_seed.dart';

// Implementasi default tanpa database. Perubahan bertahan selama app hidup.
// `delay`/`gagal` disediakan untuk mengetes state loading & error di UI.
class InMemoryNutriPlateRepository implements NutriPlateRepository {
  final DemoSession session;
  final Duration delay;
  bool gagal;

  final List<DiaryEntry> diary;
  final List<MenuReview> _ulasan;
  final List<Menu> _menus;

  InMemoryNutriPlateRepository({
    this.session = demoSession,
    this.delay = Duration.zero,
    this.gagal = false,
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
}
