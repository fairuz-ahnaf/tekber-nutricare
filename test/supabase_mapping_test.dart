import 'package:flutter_test/flutter_test.dart';
import 'package:nutricare/features/consultation/models/consultation_models.dart';
import 'package:nutricare/features/nutriplate/models/menu.dart';

// Tes mapping model dari Map contoh yang bentuknya sama dengan respons
// Supabase skema 2.0 (T6). Tidak menghubungi database.
void main() {
  test('Menu.fromMap: stan, alergen, opsi, rata-rata rating', () {
    final menu = Menu.fromMap({
      'id': 5,
      'nama': 'Gado-Gado Telur & Tahu Mantap',
      'deskripsi': 'Porsi kenyang seimbang',
      'kategori': 'makan_siang',
      'harga': 13000,
      'porsi': '~350 g',
      'kalori': 385,
      'karbo_g': 42,
      'protein_g': 18,
      'lemak_g': 16,
      'serat_g': 6.2,
      'komposisi': 'Tahu Goreng\nTempe Kukus\n',
      'sumber_gizi': 'TKPI',
      'stan': {
        'id': 5,
        'nama': 'Depot Bu Nanik',
        'nama_penjual': 'Bu Nanik',
        'lokasi_kantin': 'Kantin Pusat Sukolilo',
        'blok': 'Blok A',
        'nomor_stan': '12',
        'jam_buka': '07:00:00',
        'jam_tutup': '20:00:00',
      },
      'menu_alergen': [
        {
          'menu_id': 5,
          'alergen_id': 1,
          'keterangan': 'pada bumbu saus siram',
          'alergen': {'id': 1, 'nama': 'Kacang tanah'},
        },
      ],
      'menu_opsi_pesan': [
        {'id': 1, 'menu_id': 5, 'label': 'Saus Dipisah Sendiri'},
      ],
      'rata_rating': 4.5,
      'jumlah_ulasan': 2,
    });

    expect(menu.stan.nama, 'Depot Bu Nanik');
    expect(menu.stan.nomorStan, '12');
    expect(menu.alergen.single.nama, 'Kacang tanah');
    expect(menu.berisikoUntuk(['Kacang tanah']), isTrue);
    expect(menu.berisikoUntuk(['Gluten']), isFalse);
    expect(menu.opsiPesan.single.label, 'Saus Dipisah Sendiri');
    expect(menu.ratingRataRata, 4.5);
    expect(menu.jumlahUlasan, 2);
    expect(menu.komposisi.length, 2);
    expect(menu.kaloriUntuk(2), 770);
    expect(menu.stan.isBuka(DateTime(2026, 12, 5, 12)), isTrue);
    expect(menu.stan.isBuka(DateTime(2026, 12, 5, 22)), isFalse);
  });

  test('Menu.fromMap mengabaikan menu_ratings mentah (RLS per-user)', () {
    final menu = Menu.fromMap({
      'id': 5,
      'nama': 'Ayam Bakar',
      'harga': 15000,
      'kalori': 400,
      'stan': {'id': 5, 'nama': 'Depot Bu Nanik'},
      'menu_ratings': [
        {'rating': 5},
      ],
    });
    expect(menu.ratingRataRata, 0);
    expect(menu.jumlahUlasan, 0);
  });

  test('Menu.copyWith menggabungkan agregat ringkasan_rating_menu', () {
    final menu = Menu.fromMap({
      'id': 5,
      'nama': 'Ayam Bakar',
      'harga': 15000,
      'kalori': 400,
      'stan': {'id': 5, 'nama': 'Depot Bu Nanik'},
      'rata_rating': 4.5,
      'jumlah_ulasan': 2,
    });
    final diperbarui = menu.copyWith(ratingRataRata: 3.5, jumlahUlasan: 2);
    expect(diperbarui.ratingRataRata, 3.5);
    expect(diperbarui.jumlahUlasan, 2);
  });

  test('MenuReview.fromMap dari view ulasan_menu', () {
    final review = MenuReview.fromMap({
      'id': 10,
      'menu_id': 5,
      'nama_tampil': 'Rian',
      'rating': 5,
      'ulasan': 'Legit',
      'created_at': '2026-12-04T10:00:00Z',
      'milik_saya': true,
    });
    expect(review.namaTampil, 'Rian');
    expect(review.milikSaya, isTrue);
    expect(review.createdAt.year, 2026);
  });

  test('JadwalSlot.fromMap dari view jadwal_dengan_status', () {
    final slot = JadwalSlot.fromMap({
      'jadwal_id': 11,
      'ahli_gizi_id': 'uuid-sari',
      'tanggal': '2026-12-05',
      'sesi': 2,
      'jam_mulai': '13:00:00',
      'jam_selesai': '13:45:00',
      'platform': 'google_meet',
      'status_slot': 'terisi',
      'reservasi_id': null,
    });
    expect(slot.status, StatusSlot.terisi);
    expect(slot.bisaDipesan, isFalse);
    expect(slot.reservasiId, isNull);
    expect(slot.durasiMenit, 45);
    expect(slot.rentangJam, '13.00–13.45 WIB');
    expect(slot.mulai, DateTime(2026, 12, 5, 13));
  });

  test('Reservasi.fromMap dengan join jadwal, ahli gizi, dan resume', () {
    final r = Reservasi.fromMap({
      'id': 2,
      'jadwal_id': 13,
      'jadwal_id_lama': 10,
      'status': 'reschedule',
      'topik': 'evaluasi defisit protein & alergi kacang',
      'link_meeting': 'https://meet.google.com/abc',
      'alasan': 'berbenturan kelas',
      'jadwal_ahli_gizi': {
        'id': 13,
        'ahli_gizi_id': 'uuid-sari',
        'tanggal': '2026-12-06',
        'sesi': 1,
        'jam_mulai': '09:00:00',
        'jam_selesai': '09:45:00',
        'platform': 'google_meet',
        'ahli_gizi': {
          'id': 'uuid-sari',
          'gelar': 'Sp.GK',
          'bidang_utama': 'Klinis & dietetik',
          'instansi': 'RS Pendidikan Unair / Mitra gizi ITS',
          'pengalaman_tahun': 8,
          'rating': 4.9,
          'profiles': {'nama_lengkap': 'dr. Sari Wulandari'},
          'keahlian_ahli_gizi': [
            {'nama': 'Gizi alergi'},
          ],
        },
      },
      'resume_konsultasi': [
        {
          'id': 1,
          'evaluasi_food_diary': 'Defisit protein',
          'rencana_diet': 'Tambah lauk protein',
          'target_air_ml': 2200,
          'evaluasi_lanjutan_hari': 14,
          'status': 'terbit',
          'pdf_url': 'https://demo.local/resume/Resume-Diet-Raka-Nov26.pdf',
        },
      ],
    });

    expect(r.status, StatusReservasi.reschedule);
    expect(r.jadwalIdLama, 10);
    expect(r.ahliGizi.namaLengkap, 'dr. Sari Wulandari, Sp.GK');
    expect(r.ahliGizi.keahlian, ['Gizi alergi']);
    expect(r.jadwal.sesi, 1);
    expect(r.resume?.status, 'terbit');
    expect(r.resume?.namaFilePdf, 'Resume-Diet-Raka-Nov26.pdf');
  });

  test('Reservasi.fromMap tanpa resume', () {
    final r = Reservasi.fromMap({
      'id': 3,
      'jadwal_id': 10,
      'status': 'menunggu',
      'jadwal_ahli_gizi': {
        'ahli_gizi_id': 'uuid-sari',
        'tanggal': '2026-12-05',
        'sesi': 1,
        'jam_mulai': '09:00:00',
        'jam_selesai': '09:45:00',
        'ahli_gizi': {'id': 'uuid-sari', 'gelar': 'Sp.GK'},
      },
      'resume_konsultasi': [],
    });
    expect(r.resume, isNull);
    expect(r.isAktif, isTrue);
    expect(r.bisaBukaMeet, isFalse);
  });

  test('DiaryEntry.toMap sesuai kolom food_diary', () {
    final entry = DiaryEntry(
      id: 0,
      menuId: 5,
      namaMakanan: 'Gado-Gado',
      waktuMakan: 'makan_siang',
      tanggal: DateTime(2026, 12, 5),
      porsi: 2,
      kalori: 770,
      karboG: 84,
      proteinG: 36,
      lemakG: 32,
      catatan: 'Saus Dipisah Sendiri',
    );
    final map = entry.toMap('uuid-raka');
    expect(map['mahasiswa_id'], 'uuid-raka');
    expect(map['tanggal'], '2026-12-05');
    expect(map['waktu_makan'], 'makan_siang');
    expect(map['sumber'], 'nutriplate');
    expect(map['porsi'], 2);
    expect(map['kalori'], 770);
    expect(map['catatan'], 'Saus Dipisah Sendiri');
  });
}
