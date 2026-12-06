import 'package:flutter_test/flutter_test.dart';
import 'package:nutricare/features/consultation/data/in_memory_expert_repository.dart';
import 'package:nutricare/features/consultation/models/expert_models.dart';
import 'package:nutricare/features/consultation/services/resume_pdf.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('Seven-day summary includes missing days, excludes outside dates and uses macro energy shares', () {
    final d = DiarySummary([
      {
        'tanggal': '2026-12-05',
        'kalori': 700,
        'karbo_g': 70,
        'protein_g': 35,
        'lemak_g': 15,
      },
      {'tanggal': '2026-11-28', 'kalori': 9000, 'karbo_g': 900},
    ], DateTime(2026, 12, 5));
    expect(d.days.first, DateTime(2026, 11, 29));
    expect(d.average, 100);
    expect(d.calories.where((n) => n == 0).length, 6);
    expect(d.protein, 5);
    expect(
      d.share(d.carbs, 4) + d.share(d.protein, 4) + d.share(d.fat, 9),
      closeTo(1, 0.00001),
    );
  });
  test('Resume blocked before completion, draft can publish, published cannot revert to draft', () async {
    final repo = MemoryExpertRepository();
    final patient = (await repo.patients()).first;
    final session = patient.latest;
    // Exercise a confirmed session; directory fixtures show completed sessions.
    session['status'] = 'terkonfirmasi';
    final input = ResumeInput(
      evaluation: 'Evaluasi',
      diet: 'Rencana',
      days: 14,
    );
    await expectLater(
      repo.saveResume(patient, session, input, publish: false),
      throwsStateError,
    );
    await expectLater(repo.endSession(session['id'] as int), throwsStateError);
    await repo.startSession(session['id'] as int);
    await repo.endSession(session['id'] as int);
    expect(patient.needsResume, true);
    expect(
      (await repo.saveResume(
        patient,
        session,
        input,
        publish: false,
      ))['status'],
      'draf',
    );
    expect(
      (await repo.saveResume(patient, session, input, publish: true))['status'],
      'terbit',
    );
    expect(patient.needsResume, false);
    await expectLater(
      repo.saveResume(patient, session, input, publish: false),
      throwsStateError,
    );
  });
  test('Follow-up and content validation', () {
    for (final days in [0, 91]) {
      expect(
        () => ResumeInput(evaluation: 'a', diet: 'b', days: days).validate(),
        throwsStateError,
      );
    }
    expect(
      () => ResumeInput(evaluation: ' ', diet: 'b', days: 14).validate(),
      throwsStateError,
    );
  });
  test(
    'PDF generator handles long multi-page notes with bundled fonts',
    () async {
      final repo = MemoryExpertRepository();
      final patient = (await repo.patients()).last;
      final bytes = await buildResumePdf(
        patient,
        patient.latest,
        await repo.profile(),
        ResumeInput(
          evaluation: List.filled(
            120,
            'Evaluasi asupan protein dan alergi pasien.',
          ).join('\n'),
          diet: 'Tambah protein nabati.',
          days: 14,
        ),
      );
      expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
      expect(bytes.length, greaterThan(2000));
    },
  );
}
