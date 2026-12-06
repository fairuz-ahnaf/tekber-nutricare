import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/design_tokens.dart';
import '../../auth/providers/auth_provider.dart';
import '../../auth/screens/login_screen.dart';
import '../data/expert_repository.dart';
import '../widgets/expert_ui.dart';

class ExpertProfilePage extends StatelessWidget {
  const ExpertProfilePage({super.key, required this.repository});
  final ExpertRepository repository;
  Future<void> _add(BuildContext context, VoidCallback reload) async {
    final controller = TextEditingController();
    final text = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Tambah bidang keahlian'),
        content: TextField(
          controller: controller,
          maxLength: 100,
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, controller.text),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 300));
    controller.dispose();
    if (text == null || text.trim().isEmpty) return;
    try {
      await repository.addExpertise(text);
      reload();
    } catch (e) {
      if (context.mounted) message(context, friendlyError(e));
    }
  }

  @override
  Widget build(BuildContext context) => ExpertLoad(
    load: repository.profile,
    builder: (p, reload) {
      final skills = (p['keahlian_ahli_gizi'] as List? ?? [])
          .map((s) => '${s['nama']}')
          .toList();
      return ListView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 52),
        children: [
          DesignCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 92,
                      height: 88,
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          profilePhoto(
                            p,
                            size: 80,
                            radius: 14,
                            fallbackAsset: isPreview(repository)
                                ? '31965.png'
                                : null,
                          ),
                          if (p['sip_terverifikasi'] == true)
                            Positioned(
                              left: 64,
                              top: 64,
                              child: Container(
                                width: 28,
                                height: 28,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: leaf,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Colors.white,
                                    width: 2,
                                  ),
                                ),
                                child: designIcon('82211.svg'),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${p['nama_lengkap']},\n${p['gelar'] ?? ''}',
                            style: NutriCareText.heading2.copyWith(
                              height: 27.5 / 20,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${p['instansi'] ?? '-'}',
                            style: bodyText.copyWith(color: muted),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                rule(),
                const SizedBox(height: 16),
                Row(
                  children: [
                    designIcon('c4148.svg'),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'SIP: ${p['no_sip'] ?? '-'}',
                        style: captionText,
                      ),
                    ),
                    const SizedBox(width: 8),
                    designPill(
                      p['sip_terverifikasi'] == true
                          ? 'Terverifikasi'
                          : 'Belum terverifikasi',
                      icon: designIcon('c433d.svg'),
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
                const Text('Bidang keahlian', style: titleText),
                const SizedBox(height: 12),
                for (var i = 0; i < skills.length; i += 2) ...[
                  Row(
                    children: [
                      Expanded(child: _skill(skills[i])),
                      const SizedBox(width: 4),
                      Expanded(
                        child: i + 1 < skills.length
                            ? _skill(skills[i + 1])
                            : const SizedBox(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                ],
                Align(
                  alignment: Alignment.centerLeft,
                  child: Material(
                    color: leaf.withValues(alpha: .4),
                    borderRadius: BorderRadius.circular(999),
                    child: InkWell(
                      onTap: () => _add(context, reload),
                      borderRadius: BorderRadius.circular(999),
                      child: const Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 5,
                        ),
                        child: Text('Tambah +', style: captionText),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: _stat(
                  '${p['pengalaman_tahun'] ?? 0} tahun',
                  'Pengalaman',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _stat(
                  '${p['jumlah_sesi'] ?? 0} sesi',
                  'Konsultasi di\nNutriCare',
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          DesignCard(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Pengaturan notifikasi', style: titleText),
                const SizedBox(height: 12),
                for (var i = 0; i < 2; i++) ...[
                  if (i == 1) ...[
                    const SizedBox(height: 16),
                    rule(),
                    const SizedBox(height: 16),
                  ],
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              i == 0
                                  ? 'Notifikasi reservasi baru'
                                  : 'Pengingat 15 menit sebelum sesi',
                              style: bodyText,
                            ),
                            Text(
                              i == 0
                                  ? 'Dapatkan info saat mahasiswa membuat jadwal'
                                  : 'Pengingat otomatis sebelum konsultasi dimulai',
                              style: captionText,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      _NotificationSwitch(
                        value:
                            p[i == 0
                                ? 'notif_reservasi_baru'
                                : 'notif_pengingat_sesi'] ==
                            true,
                        onChanged: (v) async {
                          try {
                            await repository.saveProfile({
                              i == 0
                                      ? 'notif_reservasi_baru'
                                      : 'notif_pengingat_sesi':
                                  v,
                            });
                            reload();
                          } catch (e) {
                            if (context.mounted) {
                              message(context, friendlyError(e));
                            }
                          }
                        },
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 24),
          DesignButton(
            label: 'Keluar',
            icon: designIcon('fe727.svg'),
            outlined: true,
            color: NutriCareColors.error,
            textColor: NutriCareColors.error,
            height: 54,
            onTap: () async {
              await context.read<AuthProvider>().logout();
              if (context.mounted) {
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
                  (_) => false,
                );
              }
            },
          ),
        ],
      );
    },
  );
}

Widget _skill(String label) => Container(
  height: 28,
  alignment: Alignment.centerLeft,
  padding: const EdgeInsets.symmetric(horizontal: 12),
  decoration: BoxDecoration(
    color: leaf.withValues(alpha: .4),
    borderRadius: BorderRadius.circular(999),
  ),
  child: FittedBox(
    fit: BoxFit.scaleDown,
    child: Text(
      label,
      style: captionText.copyWith(color: ink, fontWeight: FontWeight.w600),
      maxLines: 1,
    ),
  ),
);
Widget _stat(String value, String caption) => DesignCard(
  padding: const EdgeInsets.all(16),
  child: SizedBox(
    height: 70,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(value, style: NutriCareText.heading1.copyWith(color: forest)),
        const SizedBox(height: 2),
        Text(caption, style: captionText),
      ],
    ),
  ),
);

class _NotificationSwitch extends StatefulWidget {
  const _NotificationSwitch({required this.value, required this.onChanged});
  final bool value;
  final Future<void> Function(bool) onChanged;
  @override
  State<_NotificationSwitch> createState() => _NotificationSwitchState();
}

class _NotificationSwitchState extends State<_NotificationSwitch> {
  bool busy = false;
  @override
  Widget build(BuildContext context) => Semantics(
    toggled: widget.value,
    button: true,
    label: 'Ubah pengaturan notifikasi',
    child: GestureDetector(
      onTap: busy
          ? null
          : () async {
              setState(() => busy = true);
              try {
                await widget.onChanged(!widget.value);
              } finally {
                if (mounted) setState(() => busy = false);
              }
            },
      child: Container(
        width: 48,
        height: 28,
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: widget.value ? forest : NutriCareColors.mist,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Align(
          alignment: widget.value
              ? Alignment.centerRight
              : Alignment.centerLeft,
          child: Container(
            width: 24,
            height: 24,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
          ),
        ),
      ),
    ),
  );
}
