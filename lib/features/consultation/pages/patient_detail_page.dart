import 'package:flutter/material.dart';

import '../../../core/design_tokens.dart';
import '../data/expert_repository.dart';
import '../models/expert_models.dart';
import '../widgets/expert_ui.dart';
import 'resume_editor_page.dart';
import 'consultation_room_page.dart';

class PatientDetailPage extends StatelessWidget {
  const PatientDetailPage({
    super.key,
    required this.repository,
    required this.patient,
  });
  final ExpertRepository repository;
  final ExpertPatient patient;
  @override
  Widget build(BuildContext context) => ExpertScaffold(
    title: 'Detail pasien',
    trailing: designPill(
      isPreview(repository)
          ? 'Terkonfirmasi'
          : switch (patient.latest['status']) {
              'selesai' => 'Selesai',
              'terkonfirmasi' => 'Terkonfirmasi',
              'reschedule' => 'Reschedule',
              'dibatalkan' => 'Dibatalkan',
              'ditolak' => 'Ditolak',
              _ => 'Menunggu',
            },
      color: muted,
      icon: Container(
        width: 8,
        height: 8,
        decoration: const BoxDecoration(shape: BoxShape.circle, color: leaf),
      ),
    ),
    child: ExpertLoad(
      load: () => repository.detail(patient, DateTime.now()),
      builder: (detail, reload) {
        final p = patient.student;
        final d = detail.diary;
        final target = number(p['target_kalori']);
        final proteinTarget = number(p['target_protein_g']);
        final birthday = DateTime.tryParse('${p['tanggal_lahir']}');
        final now = DateTime.now();
        final age = birthday == null
            ? null
            : now.year -
                  birthday.year -
                  ((now.month < birthday.month ||
                          (now.month == birthday.month &&
                              now.day < birthday.day))
                      ? 1
                      : 0);
        Future<void> open(Widget page) async {
          await Navigator.push(
            context,
            MaterialPageRoute<void>(builder: (_) => page),
          );
          reload();
        }

        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 40),
          children: [
            DesignCard(
              child: Column(
                children: [
                  Row(
                    children: [
                      Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: NutriCareColors.border,
                            width: 2,
                          ),
                        ),
                        child: profilePhoto(patient.profile, size: 60),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(patient.name, style: NutriCareText.heading2),
                            const SizedBox(height: 2),
                            Text(
                              '${p['prodi'] ?? '-'}${age != null ? ' · $age tahun' : ''}',
                              style: captionText,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  rule(),
                  const SizedBox(height: 16),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: _metric(
                          'BMI',
                          '${p['bmi'] ?? '-'}'.replaceAll('.', ','),
                          p['bmi_status'] as String? ?? '',
                          color: forest,
                          subColor: leaf,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _metric(
                          'TARGET\nKALORI',
                          target > 0 ? grouped(target) : '-',
                          'kkal/hari',
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _metric(
                          'AKTIVITAS',
                          _capitalize('${p['tingkat_aktivitas'] ?? '-'}'),
                          'faktor\n${p['faktor_aktivitas'] ?? '-'}'.replaceAll(
                            '.',
                            ',',
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            DesignCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      designIcon('4ed1a.svg'),
                      const SizedBox(width: 8),
                      const Text('Alergi & pantangan', style: titleText),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final a in detail.allergies)
                        designPill(
                          'Alergi ${a.toLowerCase()}',
                          background: NutriCareColors.errorBg,
                          color: NutriCareColors.error,
                          icon: designIcon('67673.svg'),
                        ),
                      for (final r in detail.restrictions)
                        designPill(
                          r,
                          background: NutriCareColors.wheat,
                          color: ink,
                          icon: designIcon('27c96.svg'),
                        ),
                      if (detail.allergies.isEmpty &&
                          detail.restrictions.isEmpty)
                        const Text(
                          'Belum ada alergi tercatat.',
                          style: captionText,
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            DesignCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Rangkuman Food Diary 7\nhari',
                              style: titleText,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Rata-rata ${grouped(d.average)} kkal vs target\n${grouped(target)} kkal',
                              style: captionText,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      designPill(
                        '${d.average - target > 0 ? '+' : ''}${grouped(d.average - target)} kkal',
                      ),
                    ],
                  ),
                  const SizedBox(height: 32),
                  _DiaryChart(summary: d, target: target),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: leaf,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        'Hari yang mendekati target',
                        style: captionText,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  rule(),
                  const SizedBox(height: 32),
                  const Text(
                    'RATA-RATA MAKRO 7 HARI',
                    style: TextStyle(
                      fontFamily: 'Manrope',
                      fontSize: 11,
                      height: 16 / 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: .88,
                      color: muted,
                    ),
                  ),
                  const SizedBox(height: 20),
                  for (final m in [
                    ('Karbohidrat', d.carbs, 4),
                    ('Protein', d.protein, 4),
                    ('Lemak', d.fat, 9),
                  ]) ...[
                    Row(
                      children: [
                        Expanded(child: Text(m.$1, style: bodyText)),
                        Text(
                          '${(d.share(m.$2, m.$3) * 100).round()}% (${m.$2.round()} g${m.$1 == 'Protein' && m.$2 < proteinTarget ? ' – kurang' : ''})',
                          style: captionText.copyWith(
                            color: m.$1 == 'Protein' && m.$2 < proteinTarget
                                ? NutriCareColors.warning
                                : muted,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    LinearProgressIndicator(
                      value: d.share(m.$2, m.$3),
                      minHeight: 8,
                      borderRadius: BorderRadius.circular(999),
                      backgroundColor: subtle,
                      color: m.$1 == 'Protein' && m.$2 < proteinTarget
                          ? NutriCareColors.warning
                          : leaf,
                    ),
                    if (m.$1 != 'Lemak') const SizedBox(height: 20),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 32),
            DesignButton(
              label: 'Masuk ruang sesi',
              icon: designIcon('67463.svg'),
              onTap:
                  isPreview(repository) ||
                      patient.latest['status'] == 'terkonfirmasi'
                  ? () => open(
                      ConsultationRoomPage(
                        repository: repository,
                        detail: detail,
                        session: patient.latest,
                      ),
                    )
                  : null,
            ),
            const SizedBox(height: 12),
            DesignButton(
              label: 'Tulis resume',
              outlined: true,
              icon: designIcon('8c24e.svg'),
              onTap: () => open(
                ResumeEditorPage(
                  repository: repository,
                  patient: patient,
                  session: patient.actionable,
                ),
              ),
            ),
          ],
        );
      },
    ),
  );
}

String _capitalize(String s) =>
    s.isEmpty ? s : '${s[0].toUpperCase()}${s.substring(1)}';
Widget _metric(
  String label,
  String value,
  String sub, {
  Color color = ink,
  Color subColor = muted,
}) => Container(
  height: 104,
  padding: const EdgeInsets.all(12),
  decoration: BoxDecoration(
    color: subtle,
    borderRadius: BorderRadius.circular(14),
  ),
  child: Column(
    children: [
      FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontFamily: 'Manrope',
            fontSize: 11,
            height: 16 / 11,
            fontWeight: FontWeight.w700,
            letterSpacing: .88,
            color: muted,
          ),
        ),
      ),
      const SizedBox(height: 4),
      Text(value, style: titleText.copyWith(color: color)),
      Text(
        sub,
        textAlign: TextAlign.center,
        style: captionText.copyWith(color: subColor),
      ),
    ],
  ),
);

class _DiaryChart extends StatelessWidget {
  const _DiaryChart({required this.summary, required this.target});
  final DiarySummary summary;
  final double target;
  @override
  Widget build(BuildContext context) => SizedBox(
    height: 144,
    child: LayoutBuilder(
      builder: (context, c) => Stack(
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Row(
              children: [
                Expanded(
                  child: LayoutBuilder(
                    builder: (_, b) => Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: List.generate(
                        (b.maxWidth / 4).floor(),
                        (_) => Container(
                          width: 2,
                          height: 1,
                          color: NutriCareColors.sage,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'Target ${grouped(target)}',
                  style: const TextStyle(
                    fontFamily: 'Manrope',
                    fontSize: 11,
                    height: 16 / 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: .88,
                    color: forest,
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 8,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var i = 0; i < 7; i++)
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Container(
                          width: 24,
                          height:
                              (summary.calories[i] /
                                      (target > 0 ? target : 1) *
                                      94)
                                  .clamp(1, 100),
                          decoration: BoxDecoration(
                            color:
                                target > 0 &&
                                    (summary.calories[i] - target).abs() <=
                                        target * .05
                                ? leaf
                                : NutriCareColors.mist,
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(8),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          [
                            'Sen',
                            'Sel',
                            'Rab',
                            'Kam',
                            'Jum',
                            'Sab',
                            'Min',
                          ][summary.days[i].weekday - 1],
                          style: captionText,
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
