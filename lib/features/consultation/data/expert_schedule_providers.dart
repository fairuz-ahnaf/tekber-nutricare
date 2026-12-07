// Dibuat oleh Muhammad Fairuz Ahnaf (NRP 5026241169)
import '../../../core/app_config.dart';
import '../../../core/supabase_config.dart';
import '../../notifikasi/data/in_memory_notifikasi_repository.dart';
import '../../notifikasi/data/notifikasi_repository.dart';
import '../../notifikasi/data/supabase_notifikasi_repository.dart';
import '../../notifikasi/models/notifikasi.dart';
import 'expert_schedule_repository.dart';
import 'in_memory_expert_schedule_repository.dart';
import 'supabase_expert_schedule_repository.dart';

// Satu instance memory dipakai bersama supaya perubahan di Kelola Jadwal
// terlihat di Homepage selama aplikasi hidup.
final _jadwalMemori = InMemoryExpertScheduleRepository();

/// Pilih sumber data sesuai DATA_SOURCE (memory / supabase).
ExpertScheduleRepository buatExpertScheduleRepository() =>
    AppConfig.useSupabase
    ? SupabaseExpertScheduleRepository(supabase)
    : _jadwalMemori;

/// Data contoh notifikasi ahli gizi, mengikuti desain 08-notifikasi.
List<Notifikasi> seedNotifikasiAhli(DateTime now) {
  DateTime waktu({int menit = 0, int jam = 0, int hari = 0}) =>
      now.subtract(Duration(days: hari, hours: jam, minutes: menit));
  return [
    Notifikasi(
      id: 1,
      jenis: 'reservasi_baru',
      judul: 'Reservasi Baru',
      pesan:
          'Bagus Pratama (Teknik Mesin) mengajukan reservasi konsultasi untuk Besok · Sesi 2 (13:00 WIB).',
      isRead: false,
      createdAt: waktu(menit: 10),
    ),
    Notifikasi(
      id: 2,
      jenis: 'pengingat_sesi',
      judul: 'Pengingat Sesi 15 Menit',
      pesan:
          'Sesi 1 bersama Raka Adiputra akan dimulai pukul 09:00 WIB melalui Zoom/Google Meet.',
      isRead: false,
      createdAt: waktu(hari: 0, jam: 1),
    ),
    Notifikasi(
      id: 3,
      jenis: 'reschedule',
      judul: 'Reschedule Disetujui',
      pesan:
          'Nadia Putri mengonfirmasi perubahan jadwal ke Kamis, Sesi 2.',
      isRead: true,
      createdAt: waktu(hari: 1),
    ),
    Notifikasi(
      id: 4,
      jenis: 'resume_terbit',
      judul: 'Resume Terbit',
      pesan:
          'Resume Diet untuk Nadia Putri (Sesi 24 Nov) berhasil diterbitkan ke Consultation Record mahasiswa.',
      isRead: true,
      createdAt: waktu(hari: 2),
    ),
  ];
}

final _notifikasiMemori = InMemoryNotifikasiRepository(
  data: seedNotifikasiAhli(DateTime.now()),
);

/// Repository notifikasi milik ahli gizi (RLS membatasi ke user_id = auth.uid()).
NotifikasiRepository buatNotifikasiAhliRepository() => AppConfig.useSupabase
    ? SupabaseNotifikasiRepository()
    : _notifikasiMemori;