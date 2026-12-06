import '../models/menu.dart';
import '../models/menu_form.dart';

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

  // ---- Dibuat oleh Muhammad Fairuz Ahnaf (NRP 5026241169) ----
  // CRUD data menu (halaman Kelola Menu). Menurut RLS hanya peran
  // admin / ahli_gizi yang boleh menulis ke tabel menus.

  // True bila pengguna saat ini boleh membuka Kelola Menu.
  Future<bool> bolehKelolaMenu();

  // Pilihan untuk formulir: stan aktif & master alergen.
  Future<List<Stan>> ambilStan();
  Future<List<AlergenOption>> ambilAlergen();

  // Create: menyimpan menu + alergen + opsi pesan, mengembalikan menu baru.
  Future<Menu> buatMenu(MenuForm form);

  // Update: mengganti seluruh isi menu (alergen & opsi pesan ikut diganti).
  Future<Menu> ubahMenu(int menuId, MenuForm form);

  // Delete: menu dinonaktifkan (is_active = false), bukan dihapus fisik,
  // karena menu_ratings memakai ON DELETE RESTRICT.
  Future<void> hapusMenu(int menuId);
  // ------------------------------------------------------------
}