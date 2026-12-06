// Dibuat oleh Azizah Alhasna NRP 5026241186
import 'package:flutter/material.dart';

import '../../../core/design_tokens.dart';
import '../../../core/widgets/app_states.dart';
import '../data/in_memory_notifikasi_repository.dart';
import '../data/notifikasi_repository.dart';
import '../models/notifikasi.dart';

// Halaman Notifikasi (desain 11-notifikasi).
// Read  : daftar notifikasi + filter Semua / Pengingat / Konsultasi.
// Update: ketuk kartu = tandai dibaca, tombol "Tandai semua dibaca".
class NotifikasiPage extends StatefulWidget {
  final NotifikasiRepository? repository;

  const NotifikasiPage({super.key, this.repository});

  @override
  State<NotifikasiPage> createState() => _NotifikasiPageState();
}

class _NotifikasiPageState extends State<NotifikasiPage> {
  late final NotifikasiRepository repository =
      widget.repository ?? buatNotifikasiRepository();

  List<Notifikasi> notifikasi = [];
  KategoriNotifikasi filter = KategoriNotifikasi.semua;
  bool isLoading = true;
  String? error;

  List<Notifikasi> get tampil =>
      notifikasi.where((n) => n.cocokDengan(filter)).toList();

  bool get adaBelumDibaca => notifikasi.any((n) => !n.isRead);

  @override
  void initState() {
    super.initState();
    loadNotifikasi();
  }

  Future<void> loadNotifikasi() async {
    try {
      final hasil = await repository.ambilNotifikasi();
      if (!mounted) return;
      setState(() {
        notifikasi = hasil;
        isLoading = false;
        error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        isLoading = false;
        error = 'Gagal memuat notifikasi. Periksa koneksi lalu coba lagi.';
      });
    }
  }

  void muatUlang() {
    setState(() {
      isLoading = true;
      error = null;
    });
    loadNotifikasi();
  }

  // Tampilan langsung berubah, lalu disimpan. Kalau gagal, dikembalikan.
  Future<void> bukaNotifikasi(Notifikasi item) async {
    if (item.isRead) return;
    final sebelum = notifikasi;
    setState(() {
      notifikasi = [
        for (final n in notifikasi) n.id == item.id ? n.tandaiDibaca() : n,
      ];
    });
    try {
      await repository.tandaiDibaca(item.id);
    } catch (e) {
      if (!mounted) return;
      setState(() => notifikasi = sebelum);
      tampilkanSnackBar(context, 'Gagal menandai notifikasi. Coba lagi.');
    }
  }

  Future<void> tandaiSemua() async {
    final sebelum = notifikasi;
    setState(() {
      notifikasi = [for (final n in notifikasi) n.tandaiDibaca()];
    });
    try {
      await repository.tandaiSemuaDibaca();
      if (!mounted) return;
      tampilkanSnackBar(context, 'Semua notifikasi ditandai dibaca');
    } catch (e) {
      if (!mounted) return;
      setState(() => notifikasi = sebelum);
      tampilkanSnackBar(context, 'Gagal menandai notifikasi. Coba lagi.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: NutriCareColors.appBg,
      appBar: AppBar(
        backgroundColor: NutriCareColors.surface,
        surfaceTintColor: NutriCareColors.surface,
        elevation: 0,
        titleSpacing: 0,
        leading: IconButton(
          tooltip: 'Kembali',
          icon: const Icon(Icons.arrow_back_rounded),
          color: NutriCareColors.textPrimary,
          onPressed: () => Navigator.maybePop(context),
        ),
        title: const Text('Notifikasi', style: NutriCareText.title),
        actions: [
          TextButton(
            key: const ValueKey('tandai-semua'),
            onPressed: adaBelumDibaca ? tandaiSemua : null,
            style: TextButton.styleFrom(
              foregroundColor: NutriCareColors.forest,
              disabledForegroundColor: NutriCareColors.disabledText,
              textStyle: NutriCareText.label,
            ),
            child: const Text('Tandai semua dibaca'),
          ),
          const SizedBox(width: NutriCareSpacing.xs),
        ],
      ),
      body: Column(
        children: [
          _FilterTabs(
            terpilih: filter,
            onPilih: (k) => setState(() => filter = k),
          ),
          Expanded(child: _buildIsi()),
        ],
      ),
    );
  }

  Widget _buildIsi() {
    if (isLoading) return const LoadingState(pesan: 'Memuat notifikasi...');
    if (error != null) return ErrorState(pesan: error!, onRetry: muatUlang);

    final daftar = tampil;
    if (daftar.isEmpty) {
      return const EmptyState(
        ikon: Icons.notifications_none_rounded,
        judul: 'Belum ada notifikasi',
        pesan: 'Pengingat makan dan info konsultasi akan muncul di sini.',
      );
    }

    return RefreshIndicator(
      color: NutriCareColors.forest,
      onRefresh: loadNotifikasi,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
          NutriCareSpacing.screenMargin,
          NutriCareSpacing.sm,
          NutriCareSpacing.screenMargin,
          0,
        ),
        // +1 untuk catatan di bawah daftar.
        itemCount: daftar.length + 1,
        separatorBuilder: (_, _) => const SizedBox(height: NutriCareSpacing.sm),
        itemBuilder: (context, i) {
          if (i == daftar.length) {
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: NutriCareSpacing.xl),
              child: Text(
                'Menampilkan ${daftar.length} notifikasi terbaru',
                textAlign: TextAlign.center,
                style: NutriCareText.caption.copyWith(
                  color: NutriCareColors.textSecondary,
                ),
              ),
            );
          }
          final item = daftar[i];
          return _NotifikasiCard(
            key: ValueKey('notifikasi-${item.id}'),
            item: item,
            onTap: () => bukaNotifikasi(item),
          );
        },
      ),
    );
  }
}

class _FilterTabs extends StatelessWidget {
  final KategoriNotifikasi terpilih;
  final ValueChanged<KategoriNotifikasi> onPilih;

  const _FilterTabs({required this.terpilih, required this.onPilih});

  static const _label = {
    KategoriNotifikasi.semua: 'Semua',
    KategoriNotifikasi.pengingat: 'Pengingat',
    KategoriNotifikasi.konsultasi: 'Konsultasi',
  };

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(
        NutriCareSpacing.screenMargin,
        NutriCareSpacing.md,
        NutriCareSpacing.screenMargin,
        NutriCareSpacing.xs,
      ),
      child: Row(
        children: [
          for (final entry in _label.entries) ...[
            _FilterChip(
              key: ValueKey('filter-${entry.key.name}'),
              label: entry.value,
              aktif: entry.key == terpilih,
              onTap: () => onPilih(entry.key),
            ),
            const SizedBox(width: NutriCareSpacing.xs),
          ],
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool aktif;
  final VoidCallback onTap;

  const _FilterChip({
    super.key,
    required this.label,
    required this.aktif,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: aktif,
      button: true,
      child: Material(
        color: aktif ? NutriCareColors.forest : NutriCareColors.surface,
        shape: StadiumBorder(
          side: aktif
              ? BorderSide.none
              : const BorderSide(color: NutriCareColors.border),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: NutriCareSpacing.md,
              vertical: NutriCareSpacing.xs,
            ),
            child: Text(
              label,
              style: NutriCareText.caption.copyWith(
                fontWeight: aktif ? FontWeight.w700 : FontWeight.w600,
                color: aktif
                    ? NutriCareColors.textOnBrand
                    : NutriCareColors.textSecondary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NotifikasiCard extends StatelessWidget {
  final Notifikasi item;
  final VoidCallback onTap;

  const _NotifikasiCard({super.key, required this.item, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final belumDibaca = !item.isRead;
    final status = item.labelStatus;

    return Opacity(
      opacity: belumDibaca ? 1 : 0.9,
      child: Material(
        color: NutriCareColors.surface,
        borderRadius: BorderRadius.circular(NutriCareRadius.input),
        child: InkWell(
          borderRadius: BorderRadius.circular(NutriCareRadius.input),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(NutriCareSpacing.md),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _IkonNotifikasi(jenis: item.jenis),
                const SizedBox(width: NutriCareSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          // Wrap: badge pindah ke baris bawah kalau tidak muat.
                          Expanded(
                            child: Wrap(
                              spacing: NutriCareSpacing.xs,
                              runSpacing: NutriCareSpacing.xxs,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  item.judul,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: NutriCareText.caption.copyWith(
                                    fontWeight: belumDibaca
                                        ? FontWeight.w700
                                        : FontWeight.w600,
                                    color: belumDibaca
                                        ? NutriCareColors.textPrimary
                                        : NutriCareColors.textSecondary,
                                  ),
                                ),
                                if (status != null) _BadgeStatus(label: status),
                              ],
                            ),
                          ),
                          const SizedBox(width: NutriCareSpacing.xs),
                          Text(
                            formatWaktuNotifikasi(item.createdAt),
                            style: NutriCareText.caption.copyWith(
                              color: NutriCareColors.textSecondary,
                            ),
                          ),
                          if (belumDibaca) ...[
                            const SizedBox(width: NutriCareSpacing.xs),
                            Container(
                              key: ValueKey('dot-${item.id}'),
                              width: 8,
                              height: 8,
                              decoration: const BoxDecoration(
                                color: NutriCareColors.forest,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: NutriCareSpacing.xxs),
                      Text(
                        item.pesan,
                        style: NutriCareText.body.copyWith(
                          color: belumDibaca
                              ? NutriCareColors.textPrimary
                              : NutriCareColors.textSecondary,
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
    );
  }
}

class _BadgeStatus extends StatelessWidget {
  final String label;

  const _BadgeStatus({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: NutriCareSpacing.sm,
        vertical: 2,
      ),
      decoration: BoxDecoration(
        color: NutriCareColors.surfaceSubtle,
        borderRadius: BorderRadius.circular(NutriCareRadius.full),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: NutriCareText.overline.copyWith(color: NutriCareColors.forest),
      ),
    );
  }
}

class _IkonNotifikasi extends StatelessWidget {
  final String jenis;

  const _IkonNotifikasi({required this.jenis});

  @override
  Widget build(BuildContext context) {
    final (IconData ikon, Color warna) = switch (jenis) {
      'pengingat_makan' => (Icons.restaurant_rounded, NutriCareColors.forest),
      'evaluasi_malam' => (Icons.dark_mode_outlined, NutriCareColors.textSecondary),
      'pengingat_sesi' => (Icons.alarm_rounded, NutriCareColors.forest),
      'reservasi_baru' => (Icons.event_note_outlined, NutriCareColors.textSecondary),
      'status_konsultasi' => (
        Icons.event_available_outlined,
        NutriCareColors.textSecondary,
      ),
      'reschedule' => (Icons.edit_calendar_outlined, NutriCareColors.textSecondary),
      'resume_terbit' => (Icons.description_outlined, NutriCareColors.textPrimary),
      'artikel_baru' => (Icons.newspaper_outlined, NutriCareColors.textSecondary),
      _ => (Icons.notifications_none_rounded, NutriCareColors.textSecondary),
    };

    // Resume diberi lingkaran wheat yang lebih besar, sesuai desain.
    final resume = jenis == 'resume_terbit';
    final ukuran = resume ? 48.0 : 40.0;

    return Container(
      width: ukuran,
      height: ukuran,
      margin: const EdgeInsets.only(top: 2),
      decoration: BoxDecoration(
        color: resume ? NutriCareColors.wheat : NutriCareColors.surfaceSubtle,
        shape: BoxShape.circle,
      ),
      child: Icon(ikon, size: 18, color: warna),
    );
  }
}
