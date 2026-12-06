// Dibuat oleh Azizah Alhasna NRP 5026241186
import '../../../core/format.dart';

// Filter tab di layar Notifikasi (11-notifikasi).
enum KategoriNotifikasi { semua, pengingat, konsultasi }

// Satu baris tabel `notifikasi` (skema 2.0).
class Notifikasi {
  final int id;

  // Kode DB: pengingat_makan, evaluasi_malam, reservasi_baru,
  // status_konsultasi, reschedule, pengingat_sesi, resume_terbit, artikel_baru.
  final String jenis;
  final String judul;
  final String pesan;
  final bool isRead;
  final DateTime createdAt;

  // Status reservasi terkait (untuk badge "Terkonfirmasi"), boleh kosong.
  final String? statusReservasi;

  const Notifikasi({
    required this.id,
    required this.jenis,
    required this.judul,
    required this.pesan,
    required this.isRead,
    required this.createdAt,
    this.statusReservasi,
  });

  factory Notifikasi.fromMap(Map<String, dynamic> map) {
    final reservasi = map['reservasi'];
    return Notifikasi(
      id: (map['id'] as num).toInt(),
      jenis: map['jenis'] as String,
      judul: map['judul'] as String,
      pesan: map['pesan'] as String,
      isRead: map['is_read'] as bool? ?? false,
      createdAt: DateTime.parse(map['created_at'] as String).toLocal(),
      statusReservasi: reservasi is Map ? reservasi['status'] as String? : null,
    );
  }

  Notifikasi tandaiDibaca() => Notifikasi(
    id: id,
    jenis: jenis,
    judul: judul,
    pesan: pesan,
    isRead: true,
    createdAt: createdAt,
    statusReservasi: statusReservasi,
  );

  // Tab "Pengingat" dan "Konsultasi". Artikel baru hanya muncul di "Semua".
  KategoriNotifikasi get kategori {
    switch (jenis) {
      case 'pengingat_makan':
      case 'evaluasi_malam':
      case 'pengingat_sesi':
        return KategoriNotifikasi.pengingat;
      case 'reservasi_baru':
      case 'status_konsultasi':
      case 'reschedule':
      case 'resume_terbit':
        return KategoriNotifikasi.konsultasi;
      default:
        return KategoriNotifikasi.semua;
    }
  }

  bool cocokDengan(KategoriNotifikasi filter) =>
      filter == KategoriNotifikasi.semua || kategori == filter;

  // Label badge di samping judul, contoh "Terkonfirmasi".
  String? get labelStatus {
    if (jenis != 'status_konsultasi') return null;
    switch (statusReservasi) {
      case 'menunggu':
        return 'Menunggu';
      case 'terkonfirmasi':
        return 'Terkonfirmasi';
      case 'reschedule':
        return 'Reschedule';
      case 'ditolak':
        return 'Ditolak';
      case 'dibatalkan':
        return 'Dibatalkan';
      case 'selesai':
        return 'Selesai';
      default:
        return null;
    }
  }
}

// "14.00 WIB" untuk hari ini, "Kemarin", atau "Senin 24 Nov".
String formatWaktuNotifikasi(DateTime waktu, {DateTime? sekarang}) {
  final now = sekarang ?? DateTime.now();
  final hariIni = DateTime(now.year, now.month, now.day);
  final hari = DateTime(waktu.year, waktu.month, waktu.day);
  final selisih = hariIni.difference(hari).inDays;

  if (selisih == 0) return '${formatJam(waktu)} WIB';
  if (selisih == 1) return 'Kemarin';
  return formatTanggalSingkat(waktu);
}
