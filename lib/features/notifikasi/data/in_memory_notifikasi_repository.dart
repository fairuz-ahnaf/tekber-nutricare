// Dibuat oleh Azizah Alhasna NRP 5026241186
import '../../../core/app_config.dart';
import '../models/notifikasi.dart';
import 'notifikasi_repository.dart';
import 'supabase_notifikasi_repository.dart';

// Data contoh sesuai desain 11-notifikasi, dipakai saat DATA_SOURCE=memory.
class InMemoryNotifikasiRepository implements NotifikasiRepository {
  final List<Notifikasi> _data;

  InMemoryNotifikasiRepository({List<Notifikasi>? data, DateTime? sekarang})
    : _data = data ?? _contoh(sekarang ?? DateTime.now());

  static List<Notifikasi> _contoh(DateTime now) {
    DateTime jam(int hariLalu, int jam) =>
        DateTime(now.year, now.month, now.day - hariLalu, jam);

    return [
      Notifikasi(
        id: 1,
        jenis: 'pengingat_makan',
        judul: 'Pengingat makan',
        pesan:
            'Waktunya makan siang. Catat asupanmu di Nutri Track atau scan menu kantin.',
        isRead: false,
        createdAt: jam(0, 14),
      ),
      Notifikasi(
        id: 2,
        jenis: 'status_konsultasi',
        judul: 'Status konsultasi',
        pesan:
            'Reservasi terkonfirmasi! Sesi 1 dengan dr. Sari Wulandari, Sp.GK besok pukul 09.00 WIB.',
        isRead: false,
        createdAt: jam(0, 11),
        statusReservasi: 'terkonfirmasi',
      ),
      Notifikasi(
        id: 3,
        jenis: 'resume_terbit',
        judul: 'Resume tersedia',
        pesan:
            'Resume diet kamu dari sesi 24 Nov sudah tersedia. Ketuk untuk unduh PDF.',
        isRead: false,
        createdAt: jam(0, 9),
      ),
      Notifikasi(
        id: 4,
        jenis: 'evaluasi_malam',
        judul: 'Pengingat evaluasi malam',
        pesan: 'Capaian protein hari ini baru 65%. Yuk, lengkapi sebelum tidur.',
        isRead: true,
        createdAt: jam(1, 20),
      ),
      Notifikasi(
        id: 5,
        jenis: 'artikel_baru',
        judul: 'Artikel baru Nutrisight',
        pesan:
            'Tips anti ngantuk kuliah pagi dengan sarapan indeks glikemik rendah.',
        isRead: true,
        createdAt: jam(1, 8),
      ),
      Notifikasi(
        id: 6,
        jenis: 'reschedule',
        judul: 'Info reschedule',
        pesan: 'Jadwal konsultasi Sesi 2 berhasil diubah ke hari Kamis.',
        isRead: true,
        createdAt: jam(2, 16),
      ),
    ];
  }

  @override
  Future<List<Notifikasi>> ambilNotifikasi() async {
    final hasil = [..._data]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return hasil;
  }

  @override
  Future<void> tandaiDibaca(int id) async {
    final i = _data.indexWhere((n) => n.id == id);
    if (i >= 0) _data[i] = _data[i].tandaiDibaca();
  }

  @override
  Future<void> tandaiSemuaDibaca() async {
    for (var i = 0; i < _data.length; i++) {
      _data[i] = _data[i].tandaiDibaca();
    }
  }
}

// Satu instance memory dipakai bersama supaya status "dibaca" tidak hilang
// saat layar ditutup lalu dibuka lagi.
final _memoryBersama = InMemoryNotifikasiRepository();

// Pilih sumber data sesuai DATA_SOURCE (memory / supabase).
NotifikasiRepository buatNotifikasiRepository() => AppConfig.useSupabase
    ? SupabaseNotifikasiRepository()
    : _memoryBersama;
