import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/design_tokens.dart';
import '../data/expert_repository.dart';
import '../models/expert_models.dart';
import '../services/resume_pdf.dart';
import '../services/pdf_download.dart';
import '../widgets/expert_ui.dart';

class ResumeViewPage extends StatefulWidget {
  const ResumeViewPage({
    super.key,
    required this.repository,
    required this.patient,
    required this.session,
  });
  final ExpertRepository repository;
  final ExpertPatient patient;
  final ExpertRow session;
  @override
  State<ResumeViewPage> createState() => _ResumeViewPageState();
}

class _ResumeViewPageState extends State<ResumeViewPage> {
  bool downloading = false;
  Future<void> download(ExpertRow expert) async {
    if (downloading) return;
    setState(() => downloading = true);
    try {
      final r = widget.session['resume'] as ExpertRow?;
      final url = r?['pdf_url'] as String?;
      if (url != null) {
        final uri = Uri.tryParse(url);
        if (uri == null ||
            uri.scheme != 'https' ||
            !await launchUrl(uri, mode: LaunchMode.externalApplication)) {
          throw StateError('PDF belum dapat dibuka.');
        }
      } else if (isPreview(widget.repository) && r?['status'] == 'terbit') {
        final bytes = await buildResumePdf(
          widget.patient,
          widget.session,
          expert,
          ResumeInput(
            evaluation: '${r?['evaluasi_food_diary'] ?? ''}',
            diet: '${r?['rencana_diet'] ?? ''}',
            days: (r?['evaluasi_lanjutan_hari'] as num?)?.toInt() ?? 14,
          ),
        );
        if (!await downloadPreviewPdf(bytes, _filename())) {
          throw StateError('Unduh PDF preview tersedia pada versi web.');
        }
      } else {
        throw StateError('PDF tersedia setelah resume diterbitkan.');
      }
    } catch (e) {
      if (mounted) message(context, friendlyError(e));
    } finally {
      if (mounted) setState(() => downloading = false);
    }
  }

  String _filename() {
    final d = DateTime.parse(
      (widget.session['schedule'] as ExpertRow)['tanggal'] as String,
    );
    const m = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    return 'Resume-${widget.patient.name.split(' ').first}-${m[d.month - 1]}${d.year % 100}.pdf';
  }

  @override
  Widget build(BuildContext context) {
    final patient = widget.patient;
    final session = widget.session;
    final resume = session['resume'] as ExpertRow?;
    final schedule = session['schedule'] as ExpertRow;
    return ExpertScaffold(
      title: 'Resume Diet Pasien',
      greenHeader: true,
      headerHeight: 64,
      child: ExpertLoad(
        load: () async {
          final expert = await widget.repository.profile();
          final detail = await widget.repository.detail(
            patient,
            DateTime.parse(schedule['tanggal'] as String),
          );
          return (expert, detail);
        },
        builder: (data, reload) {
          final expert = data.$1;
          final detail = data.$2;
          final average = detail.diary.average;
          final target = number(patient.student['target_kalori']);
          final ratio = target > 0 ? (average / target).clamp(0.0, 1.0) : 0.0;
          final tags = (resume?['preview_diet_tags'] as List? ?? [])
              .map((s) => '$s')
              .toList();
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 56),
            children: [
              DesignCard(
                border: true,
                shadow: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        designPill(
                          resume?['status'] == 'terbit'
                              ? 'Resume Terbit · PDF'
                              : 'Draf',
                          background: mint,
                          color: teal,
                          icon: designIcon('a8b64.svg'),
                        ),
                        const SizedBox(width: 8),
                        const Text(
                          'DOKUMEN KLINIS',
                          style: TextStyle(
                            fontFamily: 'Manrope',
                            fontSize: 11,
                            height: 16 / 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: .55,
                            color: muted,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(patient.name, style: NutriCareText.heading1),
                    const SizedBox(height: 4),
                    Text(
                      'NRP ${patient.nrp} · ${patient.student['prodi'] ?? '-'}',
                      style: bodyText.copyWith(color: muted),
                    ),
                    const SizedBox(height: 16),
                    rule(),
                    const SizedBox(height: 20),
                    _documentInfo(
                      'TANGGAL SESI',
                      '${displayDate(schedule['tanggal'])} · Sesi ${schedule['sesi']}',
                      'b4e39.svg',
                    ),
                    const SizedBox(height: 12),
                    _documentInfo(
                      'AHLI GIZI',
                      '${expert['nama_lengkap']}, ${expert['gelar'] ?? ''}',
                      '369b2.svg',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              DesignCard(
                border: true,
                shadow: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        designIcon('bcc8a.svg'),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: Text(
                            'Pratinjau Isi Resume',
                            style: TextStyle(
                              fontFamily: 'Manrope',
                              fontSize: 17,
                              height: 24 / 17,
                              fontWeight: FontWeight.w600,
                              color: teal,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Text('1 dari 1 Halaman', style: captionText),
                      ],
                    ),
                    const SizedBox(height: 12),
                    rule(),
                    const SizedBox(height: 24),
                    _section(
                      '18e6c.svg',
                      '1. Diagnosa & Evaluasi Food Diary',
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _emphasis('${resume?['evaluasi_food_diary'] ?? '-'}'),
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: subtle,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Column(
                              children: [
                                Row(
                                  children: [
                                    const Expanded(
                                      child: Text(
                                        'Rata-rata Asupan\nHarian',
                                        style: captionText,
                                      ),
                                    ),
                                    Text(
                                      '${grouped(average)} / ${grouped(target)} kkal\n(${(ratio * 100).round()}%)',
                                      style: captionText.copyWith(
                                        color: ink,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                LinearProgressIndicator(
                                  value: ratio,
                                  minHeight: 8,
                                  color: leaf,
                                  backgroundColor: NutriCareColors.mist
                                      .withValues(alpha: .4),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    rule(),
                    const SizedBox(height: 24),
                    _section(
                      'c3245.svg',
                      '2. Preskripsi Nutrisi & Rencana Diet',
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _emphasis('${resume?['rencana_diet'] ?? '-'}'),
                          if (tags.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                for (var i = 0; i < tags.length; i++)
                                  designPill(
                                    tags[i],
                                    background: i == 0
                                        ? const Color(0xFFFDDEB5)
                                        : mint,
                                    color: i == 0
                                        ? const Color(0xFF604B2F)
                                        : teal,
                                    icon: i == 0
                                        ? designIcon('19587.svg')
                                        : null,
                                  ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    rule(),
                    const SizedBox(height: 24),
                    _section(
                      'a5b47.svg',
                      '3. Saran Evaluasi Lanjutan',
                      _emphasis(
                        'Evaluasi ulang dalam ${resume?['evaluasi_lanjutan_hari'] ?? '-'} hari${resume?['preview_followup_suffix'] ?? '.'}',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),
              DesignButton(
                label: downloading
                    ? 'Menyiapkan PDF…'
                    : 'Unduh PDF (${_filename()})',
                color: teal,
                icon: designIcon('fc6d4.svg'),
                height: 68,
                onTap: downloading ? null : () => download(expert),
              ),
              const SizedBox(height: 12),
              DesignButton(
                label: 'Kembali ke Daftar Pasien',
                outlined: true,
                height: 52,
                onTap: () {
                  Navigator.popUntil(
                    context,
                    (r) =>
                        r.isFirst ||
                        r.settings.name == '/ahli-gizi/pasien' ||
                        r.settings.name == '/ahli-gizi/portal',
                  );
                },
              ),
            ],
          );
        },
      ),
    );
  }
}

Widget _emphasis(String text) {
  final pattern = RegExp(r'\d[\d.,]*\s*(?:kkal|hari|g(?: per makan)?)');
  final spans = <TextSpan>[];
  var cursor = 0;
  for (final m in pattern.allMatches(text)) {
    if (m.start > cursor) {
      spans.add(TextSpan(text: text.substring(cursor, m.start)));
    }
    spans.add(
      TextSpan(
        text: m.group(0),
        style: const TextStyle(fontWeight: FontWeight.w600, color: ink),
      ),
    );
    cursor = m.end;
  }
  if (cursor < text.length) spans.add(TextSpan(text: text.substring(cursor)));
  return Text.rich(
    TextSpan(children: spans),
    style: bodyText.copyWith(color: muted),
  );
}

Widget _documentInfo(String label, String value, String icon) => Container(
  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
  decoration: BoxDecoration(
    color: subtle,
    borderRadius: BorderRadius.circular(12),
  ),
  child: Row(
    children: [
      Container(
        width: 36,
        height: 36,
        alignment: Alignment.center,
        decoration: const BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
        ),
        child: designIcon(icon),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontFamily: 'Manrope',
                fontSize: 11,
                height: 16 / 11,
                fontWeight: FontWeight.w700,
                letterSpacing: .55,
                color: muted,
              ),
            ),
            Text(
              value,
              style: captionText.copyWith(
                color: ink,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    ],
  ),
);
Widget _section(String icon, String title, Widget body) => Row(
  crossAxisAlignment: CrossAxisAlignment.start,
  children: [
    Padding(
      padding: const EdgeInsets.only(top: 2),
      child: Container(
        width: 32,
        height: 32,
        alignment: Alignment.center,
        decoration: const BoxDecoration(
          color: mintLight,
          shape: BoxShape.circle,
        ),
        child: designIcon(icon),
      ),
    ),
    const SizedBox(width: 12),
    Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: titleText),
          const SizedBox(height: 8),
          body,
        ],
      ),
    ),
  ],
);
