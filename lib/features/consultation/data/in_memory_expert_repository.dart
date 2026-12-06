import '../models/expert_models.dart';
import 'expert_repository.dart';

/// Isolated preview data. Never writes demo patients to the group database.
class MemoryExpertRepository implements ExpertRepository {
  MemoryExpertRepository() {
    // Snapshot values from the Figma directory, isolated from cloud data.
    final dates = ['2026-11-30', '2026-11-24', '2026-11-18', '2026-11-10'];
    final nrps = ['5026211048', '5023211012', '5021221089', '5025211033'];
    for (var i = 0; i < 4; i++) {
      final session = <String, dynamic>{
        'id': i + 1,
        'status': 'selesai',
        'schedule': {
          'tanggal': dates[i],
          'jam_mulai': '09:00:00',
          'jam_selesai': '09:45:00',
          'sesi': 2,
        },
        'resume': i == 0
            ? {
                'status': 'draf',
                'evaluasi_food_diary': 'Asupan kalori cukup baik (2.050 \nkkal/hari), namun protein harian masih \ndi bawah target (66 g vs 86 g) dan \nlemak berlebih dari gorengan.',
                'rencana_diet': 'Tingkatkan asupan protein \nhewani/nabati di Kantin Pusat ITS (telur rebus, dada ayam, tempe kukus) \nminimal 25 g per makan.',
                'evaluasi_lanjutan_hari': 14,
              }
            : {
                'status': 'terbit',
                'evaluasi_food_diary': 'Defisit kalori harian rata-rata 1.450 kkal vs target 1.850 kkal, asupan protein masih rendah.',
                'rencana_diet': 'Tambahkan sumber protein\nnabati/hewani bebas kacang di Kantin\nPusat ITS minimal 20g per makan,\nhindari bumbu kacang.',
                'evaluasi_lanjutan_hari': 14,
                'preview_diet_tags': [
                  'Bebas Kacang & Bumbu Kacang',
                  'Min. 20g Protein / Makan',
                ],
                'preview_followup_suffix': ' untuk memantau peningkatan asupan protein dan kecukupan energi harian.',
              },
      };
      _patients.add(
        ExpertPatient(
          student: {
            'id': 'demo-$i',
            'nrp': nrps[i],
            'prodi': i == 1 ? 'S1 Teknik Kimia' : 'S1 Sistem Informasi ITS',
            'tanggal_lahir': '${DateTime.now().year - 20}-01-01',
            'bmi': 21.6,
            'bmi_status': 'Ideal',
            'tingkat_aktivitas': 'ringan',
            'faktor_aktivitas': 1.375,
            'target_kalori': i == 0 ? 2300 : 1850,
            'target_protein_g': 86,
          },
          profile: {
            if (i == 0) 'foto_asset': 'f4994.png',
            'nama_lengkap': [
              'Raka Adiputra',
              'Nadia Putri',
              'Bagus Pratama',
              'Siti Rahma',
            ][i],
          },
          sessions: [session],
        ),
      );
    }
  }
  final _patients = <ExpertPatient>[];
  final ExpertRow _profile = {
    'foto_asset': '31965.png',
    'nama_lengkap': 'dr. Sari Wulandari',
    'gelar': 'Sp.GK',
    'instansi': 'Medical Center ITS & Mitra Kampus Sehat',
    'no_sip': '440/128/SP.GK/2024',
    'sip_terverifikasi': true,
    'pengalaman_tahun': 8,
    'notif_reservasi_baru': true,
    'notif_pengingat_sesi': true,
    'keahlian_ahli_gizi': [
      {'nama': 'Gizi klinik'},
      {'nama': 'Diet mahasiswa & kos'},
      {'nama': 'Manajemen alergi'},
      {'nama': 'Nutrisi olahraga'},
    ],
  };
  @override
  Future<List<ExpertPatient>> patients() async => _patients;
  @override
  Future<PatientDetail> detail(ExpertPatient patient, DateTime end) async =>
      PatientDetail(
        patient,
        DiarySummary(
          List.generate(
            7,
            (i) => {
              'tanggal': dayKey(
                DateTime(2026, 11, 29).subtract(Duration(days: 6 - i)),
              ),
              'kalori': patient.id == 'demo-0'
                  ? [2070, 2150, 2190, 1910, 2150, 2190, 1690][i]
                  : 1450,
              'karbo_g': 275,
              'protein_g': 66,
              'lemak_g': 75,
            },
          ),
          DateTime(2026, 11, 29),
        ),
        ['Kacang tanah'],
        restrictions: ['Kacang mete'],
      );
  @override
  Future<ExpertRow> profile() async => {..._profile, 'jumlah_sesi': 142};
  @override
  Future<void> saveProfile(ExpertRow values) async {
    _profile.addAll(values);
  }

  @override
  Future<void> addExpertise(String name) async {
    if (name.trim().isNotEmpty) {
      (_profile['keahlian_ahli_gizi'] as List).add({'nama': name.trim()});
    }
  }

  ExpertRow _session(int id) =>
      _patients.expand((p) => p.sessions).firstWhere((s) => s['id'] == id);
  @override
  Future<void> startSession(int id) async {
    final s = _session(id);
    if (s['status'] != 'terkonfirmasi') {
      throw StateError('Sesi belum terkonfirmasi.');
    }
    s['mulai_at'] ??= DateTime.now().toUtc().toIso8601String();
  }

  @override
  Future<void> endSession(int id) async {
    final s = _session(id);
    if (s['mulai_at'] == null) throw StateError('Mulai sesi terlebih dahulu.');
    s.addAll({
      'status': 'selesai',
      'selesai_at': DateTime.now().toUtc().toIso8601String(),
    });
  }

  @override
  Future<ExpertRow> saveResume(
    ExpertPatient patient,
    ExpertRow session,
    ResumeInput input, {
    required bool publish,
  }) async {
    input.validate();
    if (session['status'] != 'selesai') {
      throw StateError('Selesaikan sesi terlebih dahulu.');
    }
    if (!publish && (session['resume'] as ExpertRow?)?['status'] == 'terbit') {
      throw StateError('Resume sudah terbit.');
    }
    final row = {
      ...input.toRow(),
      'status': publish ? 'terbit' : 'draf',
      'reservasi_id': session['id'],
    };
    session['resume'] = row;
    return row;
  }
}
