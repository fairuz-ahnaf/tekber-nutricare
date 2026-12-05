import '../models/menu.dart';

// Kontrak data NutriPlate. UI hanya bergantung pada interface ini,
// tidak pernah memanggil Supabase langsung.
abstract interface class NutriPlateRepository {
  Future<List<Menu>> ambilMenus();

  Future<List<MenuReview>> ambilUlasan(int menuId);

  // K5: satu ulasan per menu per mahasiswa; kirim ulang = update.
  Future<MenuReview> kirimUlasan({
    required int menuId,
    required int rating,
    String? ulasan,
  });

  // Total kalori food_diary hari ini (untuk sisa kalori, K8).
  Future<double> totalKaloriHariIni({DateTime? tanggal});

  // Insert food_diary dengan sumber='nutriplate', nutrisi sudah dikali porsi.
  Future<void> catatKeDiary({
    required Menu menu,
    required double porsi,
    required String waktuMakan,
    String? catatan,
    DateTime? sekarang,
  });
}
