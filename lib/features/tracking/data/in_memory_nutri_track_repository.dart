// Dibuat oleh Azizah Alhasna NRP 5026241186
import '../../../core/app_config.dart';
import '../../../core/format.dart';
import '../models/catatan_makan.dart';
import 'nutri_track_repository.dart';
import 'supabase_nutri_track_repository.dart';

// Data contoh sesuai desain 12-nutri-track, dipakai saat DATA_SOURCE=memory.
// Hari ini: 1.280 kkal (karbo 165 g, protein 55 g, lemak 38 g), streak 5 hari.
class InMemoryNutriTrackRepository implements NutriTrackRepository {
  final List<CatatanMakan> _data;
  final TargetGizi target;
  int _idBerikut;

  InMemoryNutriTrackRepository({
    List<CatatanMakan>? data,
    DateTime? sekarang,
    TargetGizi? target,
  }) : _data = data ?? _contoh(sekarang ?? DateTime.now()),
       target = target ?? TargetGizi.bawaan,
       _idBerikut = 100;

  static List<CatatanMakan> _contoh(DateTime now) {
    final hariIni = DateTime(now.year, now.month, now.day);
    DateTime hariLalu(int n) =>
        DateTime(hariIni.year, hariIni.month, hariIni.day - n);

    return [
      CatatanMakan(
        id: 1,
        tanggal: hariIni,
        jam: '07:30',
        waktuMakan: 'sarapan',
        namaMakanan: 'Oatmeal Pisang Susu Low-fat',
        kalori: 280,
        proteinG: 10,
        karboG: 48,
        lemakG: 5,
      ),
      CatatanMakan(
        id: 2,
        tanggal: hariIni,
        jam: '07:45',
        waktuMakan: 'sarapan',
        namaMakanan: 'Telur Rebus 2 Butir',
        kalori: 140,
        proteinG: 12,
        karboG: 1,
        lemakG: 10,
      ),
      CatatanMakan(
        id: 3,
        tanggal: hariIni,
        jam: '12:45',
        waktuMakan: 'makan_siang',
        sumber: 'nutriplate',
        namaMakanan: 'Nasi Merah + Ayam Bakar Madu Bu Siti',
        namaStan: 'Kantin Pusat ITS',
        kalori: 580,
        proteinG: 32,
        karboG: 65,
        lemakG: 18,
      ),
      CatatanMakan(
        id: 4,
        tanggal: hariIni,
        jam: '12:50',
        waktuMakan: 'makan_siang',
        namaMakanan: 'Sayur Bening Bayam Jagung',
        keteranganPorsi: 'Porsi reguler (1 mangkuk)',
        kalori: 120,
        proteinG: 1,
        karboG: 20,
        lemakG: 1,
      ),
      CatatanMakan(
        id: 5,
        tanggal: hariIni,
        jam: '13:00',
        waktuMakan: 'makan_siang',
        sumber: 'scan',
        namaMakanan: 'Jus Alpukat Less Sugar',
        keteranganPorsi: '1 gelas (250 ml)',
        kalori: 160,
        proteinG: 0,
        karboG: 31,
        lemakG: 4,
      ),
      // 4 hari sebelumnya masing-masing ada catatan -> streak 5 hari.
      for (var n = 1; n <= 4; n++)
        CatatanMakan(
          id: 10 + n,
          tanggal: hariLalu(n),
          jam: '12:30',
          waktuMakan: 'makan_siang',
          sumber: 'nutriplate',
          namaMakanan: 'Gado-Gado Telur & Tahu',
          namaStan: 'Kantin Pusat ITS',
          kalori: 385,
          proteinG: 18,
          karboG: 42,
          lemakG: 16,
        ),
    ];
  }

  @override
  Future<TargetGizi> ambilTarget() async => target;

  @override
  Future<List<CatatanMakan>> ambilCatatan(DateTime tanggal) async {
    final kunci = formatTanggalDb(tanggal);
    final hasil = _data
        .where((c) => formatTanggalDb(c.tanggal) == kunci)
        .toList()
      ..sort((a, b) => (a.jam ?? '').compareTo(b.jam ?? ''));
    return hasil;
  }

  @override
  Future<int> hitungStreak(DateTime tanggal) async {
    final tercatat = {for (final c in _data) formatTanggalDb(c.tanggal)};
    return hitungStreakDari(tercatat, tanggal);
  }

  @override
  Future<CatatanMakan> tambahCatatan(CatatanMakan catatan) async {
    final baru = catatan.copyWith(id: _idBerikut++);
    _data.add(baru);
    return baru;
  }

  @override
  Future<void> ubahCatatan(CatatanMakan catatan) async {
    final i = _data.indexWhere((c) => c.id == catatan.id);
    if (i < 0) throw const NutriTrackException('Catatan tidak ditemukan.');
    _data[i] = catatan;
  }

  @override
  Future<void> hapusCatatan(int id) async {
    _data.removeWhere((c) => c.id == id);
  }
}

// Satu instance memory dipakai bersama supaya data tidak hilang saat
// pindah tab atau halaman dibuka ulang.
final _memoryBersama = InMemoryNutriTrackRepository();

// Pilih sumber data sesuai DATA_SOURCE (memory / supabase).
NutriTrackRepository buatNutriTrackRepository() => AppConfig.useSupabase
    ? SupabaseNutriTrackRepository()
    : _memoryBersama;
