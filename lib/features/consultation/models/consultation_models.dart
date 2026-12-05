import '../../../core/format.dart';

// Model konsultasi mengikuti DBML: ahli_gizi, keahlian_ahli_gizi,
// jadwal_ahli_gizi (+ view jadwal_dengan_status), reservasi, resume_konsultasi.

class AhliGizi {
  final String id; // uuid
  final String nama; // "dr. Sari Wulandari"
  final String gelar; // "Sp.GK"
  final String bidangUtama;
  final String instansi;
  final int pengalamanTahun;
  final double rating;
  final int jumlahSesiSelesai; // dihitung dari reservasi selesai
  final List<String> keahlian;

  const AhliGizi({
    required this.id,
    required this.nama,
    required this.gelar,
    this.bidangUtama = '',
    this.instansi = '',
    this.pengalamanTahun = 0,
    this.rating = 0,
    this.jumlahSesiSelesai = 0,
    this.keahlian = const [],
  });

  String get namaLengkap => gelar.isEmpty ? nama : '$nama, $gelar';

  String get namaPendek {
    // "dr. Sari Wulandari, Sp.GK" -> "dr. Sari Wulandari"
    return nama;
  }

  factory AhliGizi.fromMap(Map<String, dynamic> map) => AhliGizi(
    id: map['id'] as String,
    nama: (map['nama_lengkap'] as String?) ??
        (map['profiles'] as Map<String, dynamic>?)?['nama_lengkap'] as String? ??
        '',
    gelar: (map['gelar'] as String?) ?? '',
    bidangUtama: (map['bidang_utama'] as String?) ?? '',
    instansi: (map['instansi'] as String?) ?? '',
    pengalamanTahun: ((map['pengalaman_tahun'] as num?) ?? 0).toInt(),
    rating: ((map['rating'] as num?) ?? 0).toDouble(),
    jumlahSesiSelesai: ((map['jumlah_sesi_selesai'] as num?) ?? 0).toInt(),
    keahlian: (map['keahlian_ahli_gizi'] as List<dynamic>? ?? [])
        .map((k) => (k as Map<String, dynamic>)['nama'] as String)
        .toList(),
  );
}

enum StatusSlot { tersedia, terisi, nonaktif, lewat }

StatusSlot statusSlotDariString(String? nilai) => switch (nilai) {
  'terisi' => StatusSlot.terisi,
  'nonaktif' => StatusSlot.nonaktif,
  'lewat' => StatusSlot.lewat,
  _ => StatusSlot.tersedia,
};

class JadwalSlot {
  final int id;
  final String ahliGiziId;
  final DateTime tanggal;
  final int sesi;
  final String jamMulai; // "09:00:00"
  final String jamSelesai;
  final String platform; // google_meet / zoom / tatap_muka
  final StatusSlot status;
  final int? reservasiId; // NULL bila reservasi milik mahasiswa lain

  const JadwalSlot({
    required this.id,
    required this.ahliGiziId,
    required this.tanggal,
    required this.sesi,
    required this.jamMulai,
    required this.jamSelesai,
    this.platform = 'google_meet',
    this.status = StatusSlot.tersedia,
    this.reservasiId,
  });

  DateTime get mulai {
    final bagian = jamMulai.split(':');
    return DateTime(
      tanggal.year,
      tanggal.month,
      tanggal.day,
      int.parse(bagian[0]),
      int.parse(bagian[1]),
    );
  }

  int get durasiMenit {
    int menit(String jam) {
      final b = jam.split(':');
      return int.parse(b[0]) * 60 + int.parse(b[1]);
    }

    return menit(jamSelesai) - menit(jamMulai);
  }

  String get rentangJam =>
      '${formatJamDb(jamMulai)}–${formatJamDb(jamSelesai)} WIB';

  String get labelSesi => 'Sesi $sesi ($rentangJam)';

  String get labelPlatform => switch (platform) {
    'zoom' => 'Tersedia via Zoom Meeting ITS',
    'tatap_muka' => 'Tersedia tatap muka di kampus ITS',
    _ => 'Tersedia via Google Meet ITS',
  };

  bool get bisaDipesan => status == StatusSlot.tersedia;

  JadwalSlot copyWith({StatusSlot? status, int? reservasiId}) => JadwalSlot(
    id: id,
    ahliGiziId: ahliGiziId,
    tanggal: tanggal,
    sesi: sesi,
    jamMulai: jamMulai,
    jamSelesai: jamSelesai,
    platform: platform,
    status: status ?? this.status,
    reservasiId: reservasiId ?? this.reservasiId,
  );

  // Mapping dari view jadwal_dengan_status.
  factory JadwalSlot.fromMap(Map<String, dynamic> map) => JadwalSlot(
    id: (map['jadwal_id'] as num).toInt(),
    ahliGiziId: map['ahli_gizi_id'] as String,
    tanggal: DateTime.parse(map['tanggal'] as String),
    sesi: (map['sesi'] as num).toInt(),
    jamMulai: map['jam_mulai'] as String,
    jamSelesai: map['jam_selesai'] as String,
    platform: (map['platform'] as String?) ?? 'google_meet',
    status: statusSlotDariString(map['status_slot'] as String?),
    reservasiId: (map['reservasi_id'] as num?)?.toInt(),
  );
}

enum StatusReservasi {
  menunggu,
  terkonfirmasi,
  reschedule,
  ditolak,
  dibatalkan,
  selesai,
}

StatusReservasi statusReservasiDariString(String? nilai) =>
    StatusReservasi.values.firstWhere(
      (s) => s.name == nilai,
      orElse: () => StatusReservasi.menunggu,
    );

String labelStatusReservasi(StatusReservasi status) => switch (status) {
  StatusReservasi.menunggu => 'Menunggu',
  StatusReservasi.terkonfirmasi => 'Terkonfirmasi',
  StatusReservasi.reschedule => 'Reschedule',
  StatusReservasi.ditolak => 'Ditolak',
  StatusReservasi.dibatalkan => 'Dibatalkan',
  StatusReservasi.selesai => 'Selesai',
};

class ResumeKonsultasi {
  final int id;
  final String evaluasiFoodDiary;
  final String rencanaDiet;
  final int? targetAirMl;
  final int? evaluasiLanjutanHari;
  final String status; // draf / terbit
  final String? pdfUrl;

  const ResumeKonsultasi({
    required this.id,
    required this.evaluasiFoodDiary,
    required this.rencanaDiet,
    this.targetAirMl,
    this.evaluasiLanjutanHari,
    this.status = 'terbit',
    this.pdfUrl,
  });

  String get namaFilePdf {
    final url = pdfUrl;
    if (url == null || url.isEmpty) return '';
    return Uri.parse(url).pathSegments.last;
  }

  factory ResumeKonsultasi.fromMap(Map<String, dynamic> map) =>
      ResumeKonsultasi(
        id: (map['id'] as num).toInt(),
        evaluasiFoodDiary: (map['evaluasi_food_diary'] as String?) ?? '',
        rencanaDiet: (map['rencana_diet'] as String?) ?? '',
        targetAirMl: (map['target_air_ml'] as num?)?.toInt(),
        evaluasiLanjutanHari: (map['evaluasi_lanjutan_hari'] as num?)?.toInt(),
        status: (map['status'] as String?) ?? 'draf',
        pdfUrl: map['pdf_url'] as String?,
      );
}

class Reservasi {
  final int id;
  final int jadwalId;
  final int? jadwalIdLama;
  final StatusReservasi status;
  final String? topik;
  final String? linkMeeting;
  final String? alasan;
  final JadwalSlot jadwal;
  final AhliGizi ahliGizi;
  final ResumeKonsultasi? resume;

  const Reservasi({
    required this.id,
    required this.jadwalId,
    this.jadwalIdLama,
    required this.status,
    this.topik,
    this.linkMeeting,
    this.alasan,
    required this.jadwal,
    required this.ahliGizi,
    this.resume,
  });

  bool get isAktif =>
      status == StatusReservasi.menunggu ||
      status == StatusReservasi.terkonfirmasi ||
      status == StatusReservasi.reschedule;

  bool get bisaBukaMeet =>
      status == StatusReservasi.terkonfirmasi &&
      (linkMeeting?.isNotEmpty ?? false);

  // Aturan H-1 (D-13/K7): hanya boleh reschedule bila sekarang <= H-1 sesi.
  bool bisaReschedule(DateTime sekarang) =>
      isAktif && !sekarang.isAfter(jadwal.mulai.subtract(const Duration(days: 1)));

  Reservasi copyWith({
    int? jadwalId,
    int? jadwalIdLama,
    StatusReservasi? status,
    String? topik,
    String? linkMeeting,
    String? alasan,
    JadwalSlot? jadwal,
  }) => Reservasi(
    id: id,
    jadwalId: jadwalId ?? this.jadwalId,
    jadwalIdLama: jadwalIdLama ?? this.jadwalIdLama,
    status: status ?? this.status,
    topik: topik ?? this.topik,
    linkMeeting: linkMeeting ?? this.linkMeeting,
    alasan: alasan ?? this.alasan,
    jadwal: jadwal ?? this.jadwal,
    ahliGizi: ahliGizi,
    resume: resume,
  );

  // Mapping dari reservasi.select('*, jadwal_ahli_gizi(*, ahli_gizi(*,
  //   profiles(nama_lengkap), keahlian_ahli_gizi(nama))), resume_konsultasi(*)')
  factory Reservasi.fromMap(Map<String, dynamic> map) {
    final jadwalMap =
        (map['jadwal_ahli_gizi'] as Map<String, dynamic>?) ?? const {};
    final ahliMap = (jadwalMap['ahli_gizi'] as Map<String, dynamic>?) ??
        (map['ahli_gizi'] as Map<String, dynamic>?) ??
        const {};
    final resumeList = map['resume_konsultasi'];
    final resumeMap = resumeList is List
        ? (resumeList.isEmpty
              ? null
              : resumeList.first as Map<String, dynamic>)
        : resumeList as Map<String, dynamic>?;

    return Reservasi(
      id: (map['id'] as num).toInt(),
      jadwalId: (map['jadwal_id'] as num).toInt(),
      jadwalIdLama: (map['jadwal_id_lama'] as num?)?.toInt(),
      status: statusReservasiDariString(map['status'] as String?),
      topik: map['topik'] as String?,
      linkMeeting: map['link_meeting'] as String?,
      alasan: map['alasan'] as String?,
      jadwal: JadwalSlot.fromMap({
        'jadwal_id': map['jadwal_id'],
        'ahli_gizi_id': jadwalMap['ahli_gizi_id'] ?? ahliMap['id'] ?? '',
        'tanggal': jadwalMap['tanggal'],
        'sesi': jadwalMap['sesi'],
        'jam_mulai': jadwalMap['jam_mulai'],
        'jam_selesai': jadwalMap['jam_selesai'],
        'platform': jadwalMap['platform'],
        'status_slot': 'terisi',
      }),
      ahliGizi: AhliGizi.fromMap(ahliMap),
      resume: resumeMap == null
          ? null
          : ResumeKonsultasi.fromMap(resumeMap),
    );
  }
}
