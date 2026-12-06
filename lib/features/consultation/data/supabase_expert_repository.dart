import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/expert_models.dart';
import '../services/resume_pdf.dart';
import 'expert_repository.dart';

class SupabaseExpertRepository implements ExpertRepository {
  SupabaseExpertRepository(this.client);
  final SupabaseClient client;
  static const bucket = 'resume-konsultasi';
  String get uid =>
      client.auth.currentUser?.id ??
      (throw StateError('Masuk sebagai ahli gizi terlebih dahulu.'));

  Future<void> requireExpert() async {
    final row = await client
        .from('profiles')
        .select('role,is_active')
        .eq('id', uid)
        .single();
    if (row['role'] != 'ahli_gizi' || row['is_active'] != true) {
      throw StateError('Akun ini bukan ahli gizi aktif.');
    }
  }

  @override
  Future<List<ExpertPatient>> patients() async {
    await requireExpert();
    final rows = await client
        .from('reservasi')
        .select(
          '*, schedule:jadwal_ahli_gizi!reservasi_jadwal_id_fkey!inner(*), mahasiswa(*, profiles(*)), resume_konsultasi(*)',
        )
        .eq('schedule.ahli_gizi_id', uid)
        .order('created_at', ascending: false);
    final grouped = <String, ExpertPatient>{};
    for (final row in rows) {
      if (['dibatalkan', 'ditolak'].contains(row['status'])) continue;
      final student = row['mahasiswa'] as ExpertRow;
      final id = student['id'] as String;
      final resumes = row['resume_konsultasi'];
      row['resume'] = resumes is List
          ? (resumes.isEmpty ? null : resumes.first)
          : resumes;
      grouped.putIfAbsent(
        id,
        () => ExpertPatient(
          student: student,
          profile: student['profiles'] as ExpertRow,
          sessions: [],
        ),
      );
      grouped[id]!.sessions.add(row);
    }
    final result = grouped.values.toList();
    for (final p in result) {
      p.sessions.sort(
        (
          a,
          b,
        ) => '${(b['schedule'] as ExpertRow)['tanggal']} ${(b['schedule'] as ExpertRow)['jam_mulai']}'
            .compareTo(
              '${(a['schedule'] as ExpertRow)['tanggal']} ${(a['schedule'] as ExpertRow)['jam_mulai']}',
            ),
      );
    }
    result.sort(
      (a, b) => '${(b.latest['schedule'] as ExpertRow)['tanggal']}'.compareTo(
        '${(a.latest['schedule'] as ExpertRow)['tanggal']}',
      ),
    );
    return result;
  }

  @override
  Future<PatientDetail> detail(ExpertPatient patient, DateTime end) async {
    final start = DateTime(
      end.year,
      end.month,
      end.day,
    ).subtract(const Duration(days: 6));
    final diary = await client
        .from('food_diary')
        .select('tanggal,kalori,karbo_g,protein_g,lemak_g')
        .eq('mahasiswa_id', patient.id)
        .gte('tanggal', dayKey(start))
        .lte('tanggal', dayKey(end));
    final allergies = await client
        .from('user_alergi')
        .select('alergen(nama)')
        .eq('mahasiswa_id', patient.id);
    return PatientDetail(
      patient,
      DiarySummary(diary, end),
      allergies
          .map((r) => (r['alergen'] as ExpertRow)['nama'] as String)
          .toList(),
    );
  }

  @override
  Future<ExpertRow> profile() async {
    await requireExpert();
    final row = await client
        .from('ahli_gizi')
        .select('*, profiles(*), keahlian_ahli_gizi(nama)')
        .eq('id', uid)
        .single();
    final count = await client
        .from('reservasi')
        .select(
          'id, schedule:jadwal_ahli_gizi!reservasi_jadwal_id_fkey!inner(ahli_gizi_id)',
        )
        .eq('schedule.ahli_gizi_id', uid)
        .eq('status', 'selesai')
        .count();
    return {
      ...row,
      ...row['profiles'] as ExpertRow,
      'jumlah_sesi': count.count,
    };
  }

  @override
  Future<void> saveProfile(ExpertRow values) async {
    // Only editable expert fields; role, SIP verification and session counts are server-owned.
    const allowed = {
      'bidang_utama',
      'pengalaman_tahun',
      'notif_reservasi_baru',
      'notif_pengingat_sesi',
    };
    final update = Map<String, dynamic>.fromEntries(
      values.entries.where((e) => allowed.contains(e.key)),
    );
    if (update.isEmpty) return;
    await client
        .from('ahli_gizi')
        .update(update)
        .eq('id', uid)
        .select('id')
        .single();
  }

  @override
  Future<void> addExpertise(String name) async {
    if (name.trim().isEmpty || name.trim().length > 100) {
      throw StateError('Isi keahlian maksimal 100 karakter.');
    }
    await client.from('keahlian_ahli_gizi').upsert({
      'ahli_gizi_id': uid,
      'nama': name.trim(),
    }, onConflict: 'ahli_gizi_id,nama');
  }

  @override
  Future<void> startSession(int id) async {
    final row = await client
        .from('reservasi')
        .select('mulai_at')
        .eq('id', id)
        .eq('status', 'terkonfirmasi')
        .single();
    if (row['mulai_at'] != null) return;
    await client
        .from('reservasi')
        .update({'mulai_at': DateTime.now().toUtc().toIso8601String()})
        .eq('id', id)
        .eq('status', 'terkonfirmasi')
        .select('id')
        .single();
  }

  @override
  Future<void> endSession(int id) async {
    final row = await client
        .from('reservasi')
        .select('mulai_at')
        .eq('id', id)
        .eq('status', 'terkonfirmasi')
        .single();
    if (row['mulai_at'] == null) {
      throw StateError('Mulai sesi terlebih dahulu.');
    }
    await client
        .from('reservasi')
        .update({
          'status': 'selesai',
          'selesai_at': DateTime.now().toUtc().toIso8601String(),
        })
        .eq('id', id)
        .eq('status', 'terkonfirmasi')
        .select('id')
        .single();
  }

  @override
  Future<ExpertRow> saveResume(
    ExpertPatient patient,
    ExpertRow session,
    ResumeInput input, {
    required bool publish,
  }) async {
    input.validate();
    final current = await client
        .from('reservasi')
        .select('status')
        .eq('id', session['id'])
        .single();
    if (current['status'] != 'selesai') {
      throw StateError('Resume hanya dapat disimpan setelah sesi selesai.');
    }
    final previous = await client
        .from('resume_konsultasi')
        .select('status')
        .eq('reservasi_id', session['id'])
        .maybeSingle();
    if (!publish && previous?['status'] == 'terbit') {
      throw StateError(
        'Resume sudah terbit. Gunakan Terbitkan untuk memperbarui PDF.',
      );
    }
    String? path;
    try {
      String? url;
      if (publish) {
        final bytes = await buildResumePdf(
          patient,
          session,
          await profile(),
          input,
        );
        path =
            '$uid/${session['id']}/${DateTime.now().microsecondsSinceEpoch}.pdf';
        await client.storage
            .from(bucket)
            .uploadBinary(
              path,
              bytes,
              fileOptions: const FileOptions(
                contentType: 'application/pdf',
                upsert: false,
              ),
            );
        url = client.storage.from(bucket).getPublicUrl(path);
      }
      return await client
          .from('resume_konsultasi')
          .upsert({
            'reservasi_id': session['id'],
            ...input.toRow(),
            'status': publish ? 'terbit' : 'draf',
            if (publish) 'pdf_url': url,
            if (publish) 'terbit_at': DateTime.now().toUtc().toIso8601String(),
          }, onConflict: 'reservasi_id')
          .select()
          .single();
    } catch (_) {
      if (path != null) {
        try {
          await client.storage.from(bucket).remove([path]);
        } catch (_) {
          /* Keep the original save error. */
        }
      }
      rethrow;
    }
  }
}
