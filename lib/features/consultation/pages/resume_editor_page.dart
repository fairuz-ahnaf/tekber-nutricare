import 'package:flutter/material.dart';

import '../../../core/design_tokens.dart';
import '../data/expert_repository.dart';
import '../models/expert_models.dart';
import '../widgets/expert_ui.dart';
import 'resume_view_page.dart';

class ResumeEditorPage extends StatefulWidget {
  const ResumeEditorPage({
    super.key,
    required this.repository,
    required this.patient,
    required this.session,
  });
  final ExpertRepository repository;
  final ExpertPatient patient;
  final ExpertRow session;
  @override
  State<ResumeEditorPage> createState() => _ResumeEditorPageState();
}

class _ResumeEditorPageState extends State<ResumeEditorPage> {
  final form = GlobalKey<FormState>();
  late final evaluation = TextEditingController(
    text:
        (widget.session['resume'] as ExpertRow?)?['evaluasi_food_diary']
            as String? ??
        '',
  );
  late final diet = TextEditingController(
    text:
        (widget.session['resume'] as ExpertRow?)?['rencana_diet'] as String? ??
        '',
  );
  late final days = TextEditingController(
    text:
        '${(widget.session['resume'] as ExpertRow?)?['evaluasi_lanjutan_hari'] ?? 14}',
  );
  bool busy = false, dirty = false;
  @override
  void dispose() {
    evaluation.dispose();
    diet.dispose();
    days.dispose();
    super.dispose();
  }

  Future<void> save(bool publish) async {
    if (!form.currentState!.validate()) return;
    setState(() => busy = true);
    try {
      final row = await widget.repository.saveResume(
        widget.patient,
        widget.session,
        ResumeInput(
          evaluation: evaluation.text,
          diet: diet.text,
          days: int.parse(days.text),
        ),
        publish: publish,
      );
      widget.session['resume'] = row;
      if (!mounted) return;
      setState(() {
        dirty = false;
        busy = false;
      });
      message(context, publish ? 'Resume diterbitkan.' : 'Draf tersimpan.');
      if (publish) {
        await Navigator.push(
          context,
          MaterialPageRoute<void>(
            builder: (_) => ResumeViewPage(
              repository: widget.repository,
              patient: widget.patient,
              session: widget.session,
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) message(context, friendlyError(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  InputDecoration _decoration() => InputDecoration(
    constraints: const BoxConstraints(minHeight: 122),
    isDense: true,
    filled: true,
    fillColor: Colors.white,
    contentPadding: const EdgeInsets.all(16),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: NutriCareColors.border),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: NutriCareColors.border),
    ),
  );
  @override
  Widget build(BuildContext context) {
    final schedule = widget.session['schedule'] as ExpertRow;
    final enabled = !busy && widget.session['status'] == 'selesai';
    return PopScope(
      canPop: !dirty && !busy,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop || busy) return;
        final leave = await showDialog<bool>(
          context: context,
          builder: (c) => AlertDialog(
            title: const Text('Tinggalkan perubahan?'),
            content: const Text('Perubahan resume belum disimpan.'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(c, false),
                child: const Text('Lanjutkan menulis'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(c, true),
                child: const Text('Tinggalkan'),
              ),
            ],
          ),
        );
        if (leave == true && mounted) {
          setState(() => dirty = false);
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) Navigator.pop(context);
          });
        }
      },
      child: ExpertScaffold(
        title: 'Tulis Resume Sesi',
        subtitle:
            '${widget.patient.name} · Sesi ${schedule['sesi']}, ${displayDate(schedule['tanggal'], year: false)}',
        child: Form(
          key: form,
          onChanged: () {
            if (!dirty) setState(() => dirty = true);
          },
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 48),
            children: [
              DesignCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('1. Evaluasi Food Diary', style: titleText),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: evaluation,
                      enabled: !busy,
                      minLines: 4,
                      maxLines: 12,
                      style: bodyText,
                      decoration: _decoration(),
                      validator: (v) => v == null || v.trim().isEmpty
                          ? 'Isi evaluasi Food Diary.'
                          : null,
                    ),
                    const SizedBox(height: 24),
                    rule(),
                    const SizedBox(height: 24),
                    const Text('2. Rencana diet', style: titleText),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: diet,
                      enabled: !busy,
                      minLines: 4,
                      maxLines: 12,
                      style: bodyText,
                      decoration: _decoration(),
                      validator: (v) => v == null || v.trim().isEmpty
                          ? 'Isi rencana diet.'
                          : null,
                    ),
                    const SizedBox(height: 24),
                    rule(),
                    const SizedBox(height: 24),
                    const Text('3. Evaluasi lanjutan', style: titleText),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: subtle,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: dividerColor),
                      ),
                      child: Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Evaluasi ulang dalam',
                              style: bodyText,
                            ),
                          ),
                          const SizedBox(width: 12),
                          SizedBox(
                            width: 64,
                            child: TextFormField(
                              controller: days,
                              enabled: !busy,
                              textAlign: TextAlign.center,
                              keyboardType: TextInputType.number,
                              style: titleText,
                              decoration: InputDecoration(
                                constraints: const BoxConstraints(
                                  minHeight: 42,
                                ),
                                isDense: true,
                                filled: true,
                                fillColor: Colors.white,
                                contentPadding: const EdgeInsets.all(8),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8),
                                  borderSide: const BorderSide(
                                    color: NutriCareColors.border,
                                  ),
                                ),
                              ),
                              onChanged: (_) => setState(() {}),
                              validator: (v) {
                                final n = int.tryParse(v ?? '');
                                return n == null || n < 1 || n > 90
                                    ? '1–90'
                                    : null;
                              },
                            ),
                          ),
                          const SizedBox(width: 12),
                          const Text('hari', style: bodyText),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        for (final n in [7, 14, 30])
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: Material(
                              color: days.text == '$n' ? forest : Colors.white,
                              shape: StadiumBorder(
                                side: BorderSide(
                                  color: days.text == '$n'
                                      ? forest
                                      : NutriCareColors.border,
                                ),
                              ),
                              child: InkWell(
                                onTap: busy
                                    ? null
                                    : () => setState(() {
                                        days.text = '$n';
                                        dirty = true;
                                      }),
                                customBorder: const StadiumBorder(),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 10,
                                  ),
                                  child: Text(
                                    '$n hari',
                                    style: captionText.copyWith(
                                      color: days.text == '$n'
                                          ? Colors.white
                                          : muted,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(17),
                decoration: BoxDecoration(
                  color: subtle,
                  border: Border.all(color: dividerColor),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    designIcon('a14a9.svg'),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Resume yang diterbitkan akan otomatis menghasilkan PDF dan muncul di Consultation Record mahasiswa.',
                        style: TextStyle(
                          fontFamily: 'Manrope',
                          fontSize: 13,
                          height: 21.13 / 13,
                          fontWeight: FontWeight.w500,
                          color: muted,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),
              if (!enabled && !busy)
                const Padding(
                  padding: EdgeInsets.only(bottom: 12),
                  child: Text(
                    'Selesaikan sesi konsultasi sebelum menyimpan resume.',
                    style: captionText,
                  ),
                ),
              if (busy)
                const Padding(
                  padding: EdgeInsets.only(bottom: 12),
                  child: Center(child: CircularProgressIndicator()),
                ),
              Row(
                children: [
                  Expanded(
                    child: DesignButton(
                      label: 'Simpan draf',
                      outlined: true,
                      height: 54,
                      onTap:
                          enabled &&
                              (widget.session['resume']
                                      as ExpertRow?)?['status'] !=
                                  'terbit'
                          ? () => save(false)
                          : null,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: DesignButton(
                      label: 'Terbitkan resume',
                      onTap: enabled ? () => save(true) : null,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
