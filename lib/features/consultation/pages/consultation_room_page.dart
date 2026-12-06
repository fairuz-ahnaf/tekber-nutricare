import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/design_tokens.dart';
import '../../auth/theme/auth_theme.dart';
import '../data/expert_repository.dart';
import '../models/expert_models.dart';
import '../widgets/expert_ui.dart';
import 'resume_editor_page.dart';

class ConsultationRoomPage extends StatefulWidget {
  const ConsultationRoomPage({
    super.key,
    required this.repository,
    required this.detail,
    required this.session,
  });
  final ExpertRepository repository;
  final PatientDetail detail;
  final ExpertRow session;
  @override
  State<ConsultationRoomPage> createState() => _ConsultationRoomPageState();
}

class _ConsultationRoomPageState extends State<ConsultationRoomPage> {
  Timer? timer;
  bool microphone = true, camera = true, swapped = false, busy = false;
  @override
  void initState() {
    super.initState();
    if (!isPreview(widget.repository)) {
      timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() {});
      });
    }
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  Future<void> end() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Akhiri sesi?'),
        content: Text(
          isPreview(widget.repository)
              ? 'Tutup pratinjau ruang konsultasi? Zoom belum aktif.'
              : 'Sesi konsultasi akan ditandai selesai.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Akhiri'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    if (isPreview(widget.repository)) {
      Navigator.pop(context);
      return;
    }
    setState(() => busy = true);
    try {
      await widget.repository.endSession(widget.session['id'] as int);
      widget.session['status'] = 'selesai';
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) message(context, friendlyError(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final preview = isPreview(widget.repository);
    final schedule = widget.session['schedule'] as ExpertRow;
    final p = widget.detail.patient;
    final started = DateTime.tryParse('${widget.session['mulai_at']}');
    final elapsed = started == null
        ? Duration.zero
        : DateTime.now().toUtc().difference(started);
    final time = preview
        ? '14:30'
        : '${elapsed.inMinutes.toString().padLeft(2, '0')}:${(elapsed.inSeconds % 60).toString().padLeft(2, '0')}';
    return AuthTheme(
      builder: (context) => Scaffold(
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 430),
              child: LayoutBuilder(
                builder: (context, c) => SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: c.maxHeight > 884 ? c.maxHeight : 884,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 16,
                      ),
                      child: Column(
                        children: [
                          Container(
                            height: 46,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(999),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x0A1C2B28),
                                  blurRadius: 16,
                                  offset: Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Row(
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
                                Expanded(
                                  child: ClipRect(
                                    child: Text(
                                      'Sesi ${preview ? 1 : schedule['sesi']} · ${schedule['jam_mulai'].toString().substring(0, 5)} - ${schedule['jam_selesai'].toString().substring(0, 5)} WIB',
                                      maxLines: 1,
                                      softWrap: false,
                                      overflow: TextOverflow.clip,
                                      style: captionText.copyWith(
                                        color: ink,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                designPill(
                                  time,
                                  background: mintLight,
                                  color: teal,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                designPill(
                                  preview ? 'Enkripsi Medis' : 'Zoom ditahan',
                                  background: mint,
                                  color: const Color(0xFF4A6B63),
                                  icon: designIcon('0d5c0.svg'),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                          Semantics(
                            label: preview
                                ? 'Pratinjau desain video, bukan panggilan langsung'
                                : 'Video belum terhubung',
                            child: AspectRatio(
                              aspectRatio: 3 / 4,
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(24),
                                child: Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    if (preview) ...[
                                      Image.asset(
                                        'assets/images/expert/0eb59.png',
                                        fit: BoxFit.cover,
                                      ),
                                      LayoutBuilder(
                                        builder: (context, v) => OverflowBox(
                                          alignment: Alignment.topLeft,
                                          maxHeight: v.maxHeight * 1.35,
                                          child: SizedBox(
                                            width: v.maxWidth,
                                            height: v.maxHeight * 1.35,
                                            child: Image.asset(
                                              'assets/images/expert/${swapped ? '34f8e.png' : 'bd397.png'}',
                                              fit: BoxFit.cover,
                                              alignment: Alignment.topCenter,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ] else
                                      const ColoredBox(
                                        color: Color(0xFF243330),
                                        child: Center(
                                          child: Text(
                                            'Video belum terhubung',
                                            style: TextStyle(
                                              color: Colors.white,
                                            ),
                                          ),
                                        ),
                                      ),
                                    const Positioned(
                                      left: 0,
                                      right: 0,
                                      bottom: 0,
                                      height: 112,
                                      child: DecoratedBox(
                                        decoration: BoxDecoration(
                                          gradient: LinearGradient(
                                            begin: Alignment.bottomCenter,
                                            end: Alignment.topCenter,
                                            colors: [
                                              Color(0xD9243330),
                                              Color(0x00243330),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                    Positioned(
                                      top: 14,
                                      right: 14,
                                      width: 104,
                                      height: 142,
                                      child: Container(
                                        decoration: BoxDecoration(
                                          border: Border.all(
                                            color: Colors.white.withValues(
                                              alpha: .9,
                                            ),
                                            width: 2,
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            18,
                                          ),
                                        ),
                                        child: ClipRRect(
                                          borderRadius: BorderRadius.circular(
                                            16,
                                          ),
                                          child: Stack(
                                            fit: StackFit.expand,
                                            children: [
                                              if (preview)
                                                Image.asset(
                                                  'assets/images/expert/${swapped ? 'bd397.png' : '34f8e.png'}',
                                                  fit: BoxFit.cover,
                                                )
                                              else
                                                const ColoredBox(
                                                  color: mintLight,
                                                ),
                                              Positioned(
                                                left: 0,
                                                right: 0,
                                                bottom: 0,
                                                child: Container(
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                        horizontal: 8,
                                                        vertical: 6,
                                                      ),
                                                  decoration:
                                                      const BoxDecoration(
                                                        gradient:
                                                            LinearGradient(
                                                              begin: Alignment
                                                                  .bottomCenter,
                                                              end: Alignment
                                                                  .topCenter,
                                                              colors: [
                                                                Color(
                                                                  0xE6243330,
                                                                ),
                                                                Color(
                                                                  0x00243330,
                                                                ),
                                                              ],
                                                            ),
                                                      ),
                                                  child: Text(
                                                    preview
                                                        ? 'dr. Sari\nWulandari'
                                                        : 'Ahli gizi',
                                                    style: const TextStyle(
                                                      fontFamily: 'Manrope',
                                                      fontSize: 11,
                                                      height: 16 / 11,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      letterSpacing: .55,
                                                      color: Colors.white,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                              Positioned(
                                                top: 6,
                                                right: 6,
                                                width: 24,
                                                height: 24,
                                                child: Tooltip(
                                                  message:
                                                      'Tukar tampilan preview',
                                                  child: Material(
                                                    color: const Color(
                                                      0x99243330,
                                                    ),
                                                    shape: const CircleBorder(),
                                                    child: InkWell(
                                                      onTap: preview
                                                          ? () => setState(
                                                              () => swapped =
                                                                  !swapped,
                                                            )
                                                          : null,
                                                      customBorder:
                                                          const CircleBorder(),
                                                      child: Center(
                                                        child: designIcon(
                                                          'dae4a.svg',
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                    Positioned(
                                      bottom: 14,
                                      left: 14,
                                      right: 14,
                                      child: Row(
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 14,
                                              vertical: 8,
                                            ),
                                            decoration: BoxDecoration(
                                              color: const Color(0xBF243330),
                                              borderRadius:
                                                  BorderRadius.circular(999),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                designIcon('582f6.svg'),
                                                const SizedBox(width: 8),
                                                Text(
                                                  p.name,
                                                  style: captionText.copyWith(
                                                    color: Colors.white,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          const Spacer(),
                                          Container(
                                            width: 36,
                                            height: 36,
                                            alignment: Alignment.center,
                                            decoration: const BoxDecoration(
                                              color: Color(0xE6FFFFFF),
                                              shape: BoxShape.circle,
                                            ),
                                            child: designIcon('c5a8c.svg'),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          DesignCard(
                            border: true,
                            shadow: true,
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      width: 25,
                                      height: 28,
                                      alignment: Alignment.center,
                                      decoration: const BoxDecoration(
                                        color: mintLight,
                                        shape: BoxShape.circle,
                                      ),
                                      child: designIcon('37652.svg'),
                                    ),
                                    const SizedBox(width: 8),
                                    const Expanded(
                                      child: Text(
                                        'Catatan Cepat\nPasien',
                                        style: titleText,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 4,
                                      ),
                                      constraints: const BoxConstraints(
                                        maxWidth: 112,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFFDDEB5),
                                        borderRadius: BorderRadius.circular(
                                          999,
                                        ),
                                      ),
                                      child: Text(
                                        widget.detail.allergies.isEmpty
                                            ? 'Alergi: -'
                                            : 'Alergi: ${widget.detail.allergies.first}',
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(
                                          fontFamily: 'Manrope',
                                          fontSize: 11,
                                          height: 16 / 11,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: .55,
                                          color: teal,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    Expanded(
                                      child: _note(
                                        'Target Harian',
                                        Text(
                                          '${grouped(number(p.student['target_kalori']))} kkal',
                                          style: titleText,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Container(
                                        height: 66,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 10,
                                        ),
                                        decoration: BoxDecoration(
                                          color: subtle,
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                        ),
                                        child: Column(
                                          children: [
                                            Row(
                                              children: [
                                                const Expanded(
                                                  child: Text(
                                                    'Protein\nkurang',
                                                    style: TextStyle(
                                                      fontFamily: 'Manrope',
                                                      fontSize: 11,
                                                      height: 16 / 11,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      letterSpacing: .55,
                                                      color: muted,
                                                    ),
                                                  ),
                                                ),
                                                Text(
                                                  '${widget.detail.diary.protein.round()}g/${p.student['target_protein_g'] ?? '-'}g',
                                                  style: captionText.copyWith(
                                                    color: leaf,
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 6),
                                            LinearProgressIndicator(
                                              value:
                                                  number(
                                                        p.student['target_protein_g'],
                                                      ) >
                                                      0
                                                  ? (widget
                                                                .detail
                                                                .diary
                                                                .protein /
                                                            number(
                                                              p.student['target_protein_g'],
                                                            ))
                                                        .clamp(0.0, 1.0)
                                                  : 0,
                                              minHeight: 8,
                                              borderRadius:
                                                  BorderRadius.circular(999),
                                              color: leaf,
                                              backgroundColor: NutriCareColors
                                                  .mist
                                                  .withValues(alpha: .4),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          SizedBox(
                            height:
                                (c.maxHeight > 884 ? c.maxHeight : 884) -
                                46 -
                                16 -
                                ((c.maxWidth - 40) * 4 / 3) -
                                16 -
                                160 -
                                76 -
                                32,
                          ),
                          Container(
                            height: 76,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFF243330),
                              borderRadius: BorderRadius.circular(999),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x241C2B28),
                                  offset: Offset(0, 12),
                                  blurRadius: 32,
                                  spreadRadius: -4,
                                ),
                              ],
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: _control(
                                    'Mikrofon',
                                    '0f50a.svg',
                                    () => setState(
                                      () => microphone = !microphone,
                                    ),
                                    enabled: preview,
                                    on: microphone,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: _control(
                                    'Kamera',
                                    'fc849.svg',
                                    () => setState(() => camera = !camera),
                                    enabled: preview,
                                    on: camera,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: _control(
                                    'Resume',
                                    'bc098.svg',
                                    () => Navigator.push(
                                      context,
                                      MaterialPageRoute<void>(
                                        builder: (_) => ResumeEditorPage(
                                          repository: widget.repository,
                                          patient: p,
                                          session: widget.session,
                                        ),
                                      ),
                                    ),
                                    enabled: true,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Material(
                                  color: NutriCareColors.error,
                                  borderRadius: BorderRadius.circular(999),
                                  child: InkWell(
                                    onTap: busy ? null : end,
                                    borderRadius: BorderRadius.circular(999),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 16,
                                        vertical: 10,
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          designIcon('fe280.svg'),
                                          const SizedBox(width: 6),
                                          const Text(
                                            'Akhiri',
                                            style: TextStyle(
                                              fontFamily: 'Manrope',
                                              fontSize: 11,
                                              height: 16 / 11,
                                              fontWeight: FontWeight.w700,
                                              letterSpacing: .55,
                                              color: Colors.white,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

Widget _note(String label, Widget value) => Container(
  height: 66,
  padding: const EdgeInsets.fromLTRB(12, 10, 12, 14),
  decoration: BoxDecoration(
    color: subtle,
    borderRadius: BorderRadius.circular(12),
  ),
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
      const SizedBox(height: 2),
      value,
    ],
  ),
);
Widget _control(
  String label,
  String asset,
  VoidCallback action, {
  required bool enabled,
  bool on = true,
}) => Tooltip(
  message: '${enabled ? 'Pratinjau kontrol' : 'Belum terhubung'} $label',
  child: InkWell(
    onTap: enabled ? action : null,
    borderRadius: BorderRadius.circular(999),
    child: Opacity(
      opacity: on ? 1 : .4,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          designIcon(asset),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              fontFamily: 'Manrope',
              fontSize: 11,
              height: 16 / 11,
              fontWeight: FontWeight.w700,
              letterSpacing: .55,
              color: Color(0xFFE3F5EF),
            ),
          ),
        ],
      ),
    ),
  ),
);
