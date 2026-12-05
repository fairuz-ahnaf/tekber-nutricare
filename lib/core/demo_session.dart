// Sesi pengguna demo. Belum ada layar auth (PIC Erfan), jadi identitas
// mahasiswa dipakai bersama oleh semua fitur lewat objek ini.
//
// Titik sambung: ganti dengan user yang login setelah auth selesai.
class DemoSession {
  final String userId; // uuid di mode supabase, id bebas di mode memory
  final String nama;
  final List<String> alergi; // nama alergen dari tabel `alergen`
  final int targetKalori;

  const DemoSession({
    required this.userId,
    required this.nama,
    required this.alergi,
    required this.targetKalori,
  });

  String get namaDepan => nama.split(' ').first;

  String get daftarAlergi => alergi.join(', ');
}

// Raka: alergi Kacang tanah, target 2.300 kkal (sesuai backlog §5).
const demoSession = DemoSession(
  userId: 'demo-raka',
  nama: 'Raka Adiputra',
  alergi: ['Kacang tanah'],
  targetKalori: 2300,
);
