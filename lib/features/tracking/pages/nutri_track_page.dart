// Dibuat oleh Azizah Alhasna NRP 5026241186
import 'package:flutter/material.dart';

import '../../../core/app_routes.dart';
import '../../../core/design_tokens.dart';
import '../../../core/format.dart';
import '../../../core/widgets/app_states.dart';
import '../../../core/widgets/confirm_dialog.dart';
import '../../../shared/widgets/brand_badge.dart';
import '../../../shared/widgets/user_avatar.dart';
import '../data/in_memory_nutri_track_repository.dart';
import '../data/nutri_track_repository.dart';
import '../models/catatan_makan.dart';
import '../widgets/form_catatan_makan_sheet.dart';

// Halaman Nutri Track / Food Diary (desain 12-nutri-track).
// Create: Tambah Makanan | Read: ringkasan & daftar per tanggal
// Update: ikon pensil (ubah porsi) | Delete: ikon tempat sampah
class NutriTrackPage extends StatefulWidget {
  final NutriTrackRepository? repository;

  // Dipanggil AppShell untuk pindah ke tab NutriPlate.
  final VoidCallback? onBukaNutriPlate;

  // Untuk test: tanggal "hari ini".
  final DateTime? hariIni;

  const NutriTrackPage({
    super.key,
    this.repository,
    this.onBukaNutriPlate,
    this.hariIni,
  });

  @override
  State<NutriTrackPage> createState() => _NutriTrackPageState();
}

class _NutriTrackPageState extends State<NutriTrackPage> {
  late final NutriTrackRepository repository =
      widget.repository ?? buatNutriTrackRepository();

  late final DateTime hariIni = _tanggalSaja(widget.hariIni ?? DateTime.now());
  late DateTime tanggal = hariIni;

  List<CatatanMakan> catatan = [];
  TargetGizi target = TargetGizi.bawaan;
  int streak = 0;
  bool isLoading = true;
  String? error;

  static DateTime _tanggalSaja(DateTime t) => DateTime(t.year, t.month, t.day);

  @override
  void initState() {
    super.initState();
    loadData();
  }

  Future<void> loadData() async {
    try {
      final hasil = await Future.wait([
        repository.ambilTarget(),
        repository.ambilCatatan(tanggal),
        repository.hitungStreak(tanggal),
      ]);
      if (!mounted) return;
      setState(() {
        target = hasil[0] as TargetGizi;
        catatan = hasil[1] as List<CatatanMakan>;
        streak = hasil[2] as int;
        isLoading = false;
        error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        isLoading = false;
        error = e is NutriTrackException
            ? e.pesan
            : 'Gagal memuat catatan makan. Periksa koneksi lalu coba lagi.';
      });
    }
  }

  void gantiTanggal(DateTime baru) {
    final t = _tanggalSaja(baru);
    if (t.isAfter(hariIni)) return; // tidak bisa mencatat hari esok
    setState(() {
      tanggal = t;
      isLoading = true;
      error = null;
    });
    loadData();
  }

  Future<void> pilihTanggal() async {
    final hasil = await showDatePicker(
      context: context,
      initialDate: tanggal,
      firstDate: DateTime(hariIni.year - 1),
      lastDate: hariIni,
    );
    if (hasil != null) gantiTanggal(hasil);
  }

  // Setelah kembali dari Calorie Scan, muat ulang supaya hasil scan tampil.
  Future<void> bukaCalorieScan() async {
    await Navigator.pushNamed(context, AppRoutes.calorieScan);
    if (!mounted) return;
    loadData();
  }

  // ---------------------------------------------------------------- CRUD

  Future<void> tambah(String waktuMakan) async {
    final baru = await tampilkanFormCatatanMakan(
      context,
      tanggal: tanggal,
      waktuMakan: waktuMakan,
    );
    if (baru == null) return;
    await _jalankan(
      () => repository.tambahCatatan(baru),
      '${baru.namaMakanan} dicatat di ${waktuMakanLabel[baru.waktuMakan]}',
    );
  }

  Future<void> ubah(CatatanMakan item) async {
    final hasil = await tampilkanFormCatatanMakan(
      context,
      tanggal: tanggal,
      awal: item,
    );
    if (hasil == null) return;
    await _jalankan(
      () => repository.ubahCatatan(hasil),
      'Catatan ${hasil.namaMakanan} diperbarui',
    );
  }

  Future<void> hapus(CatatanMakan item) async {
    final yakin = await tampilkanDialogKonfirmasi(
      context,
      judul: 'Hapus makanan?',
      pesan:
          '${item.namaMakanan} (${formatRibuan(item.kalori)} kkal) akan '
          'dihapus dari ${waktuMakanLabel[item.waktuMakan]}.',
      labelKonfirmasi: 'Hapus',
      destruktif: true,
    );
    if (!yakin) return;
    await _jalankan(
      () => repository.hapusCatatan(item.id!),
      '${item.namaMakanan} dihapus',
    );
  }

  Future<void> _jalankan(Future<void> Function() aksi, String pesanSukses) async {
    try {
      await aksi();
      if (!mounted) return;
      tampilkanSnackBar(context, pesanSukses);
      await loadData();
    } catch (e) {
      if (!mounted) return;
      tampilkanSnackBar(
        context,
        e is NutriTrackException ? e.pesan : 'Gagal menyimpan. Coba lagi.',
      );
    }
  }

  // ---------------------------------------------------------------- UI

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: NutriCareColors.appBg,
      body: Column(
        children: [
          _buildHeader(),
          Expanded(child: _buildIsi()),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      color: NutriCareColors.surface,
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: 56,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: NutriCareSpacing.screenMargin,
            ),
            child: Row(
              children: [
                const BrandBadge(),
                const SizedBox(width: NutriCareSpacing.xs),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'ITS SURABAYA',
                        style: NutriCareText.overline.copyWith(
                          color: NutriCareColors.textSecondary,
                          height: 1,
                        ),
                      ),
                      const Text(
                        'Nutri Track',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: NutriCareText.title,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Notifikasi',
                  onPressed: () =>
                      Navigator.pushNamed(context, AppRoutes.notifikasi),
                  icon: const Icon(
                    Icons.notifications_none_rounded,
                    size: 22,
                    color: NutriCareColors.textPrimary,
                  ),
                ),
                const SizedBox(width: NutriCareSpacing.xxs),
                UserAvatar(
                  onTap: () => Navigator.pushNamed(context, AppRoutes.profil),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildIsi() {
    if (isLoading) return const LoadingState(pesan: 'Memuat catatan makan...');
    if (error != null) {
      return ErrorState(
        pesan: error!,
        onRetry: () {
          setState(() => isLoading = true);
          loadData();
        },
      );
    }

    final total = TotalGizi.dari(catatan);

    return RefreshIndicator(
      color: NutriCareColors.forest,
      onRefresh: loadData,
      child: ListView(
        key: const ValueKey('nutri-track-list'),
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
          NutriCareSpacing.screenMargin,
          NutriCareSpacing.sm,
          NutriCareSpacing.screenMargin,
          NutriCareSpacing.xxl,
        ),
        children: [
          _PemilihTanggal(
            label: _labelTanggal(),
            bisaMaju: tanggal.isBefore(hariIni),
            onMundur: () => gantiTanggal(
              DateTime(tanggal.year, tanggal.month, tanggal.day - 1),
            ),
            onMaju: () => gantiTanggal(
              DateTime(tanggal.year, tanggal.month, tanggal.day + 1),
            ),
            onPilih: pilihTanggal,
          ),
          const SizedBox(height: NutriCareSpacing.xl),
          _KartuKalori(total: total, target: target, streak: streak),
          const SizedBox(height: NutriCareSpacing.xl),
          _KartuMakro(total: total, target: target),
          for (final waktu in urutanWaktuMakan) ...[
            const SizedBox(height: NutriCareSpacing.xl),
            _GrupWaktuMakan(
              waktuMakan: waktu,
              daftar: catatan.where((c) => c.waktuMakan == waktu).toList(),
              sisaKalori: target.kalori - total.kalori,
              onTambah: () => tambah(waktu),
              onUbah: ubah,
              onHapus: hapus,
              onBukaNutriPlate: widget.onBukaNutriPlate,
              onBukaScan: bukaCalorieScan,
            ),
          ],
        ],
      ),
    );
  }

  // "Hari ini, 30 Nov 2026" / "Kemarin, 29 Nov 2026" / "Sabtu, 28 Nov 2026"
  String _labelTanggal() {
    final panjang = formatTanggalPanjang(tanggal); // "Sabtu 28 Nov 2026"
    final tanpaHari = panjang.substring(panjang.indexOf(' ') + 1);
    final selisih = hariIni.difference(tanggal).inDays;
    if (selisih == 0) return 'Hari ini, $tanpaHari';
    if (selisih == 1) return 'Kemarin, $tanpaHari';
    return '${namaHari(tanggal)}, $tanpaHari';
  }
}

// ------------------------------------------------------------------ widgets

class _PemilihTanggal extends StatelessWidget {
  final String label;
  final bool bisaMaju;
  final VoidCallback onMundur;
  final VoidCallback onMaju;
  final VoidCallback onPilih;

  const _PemilihTanggal({
    required this.label,
    required this.bisaMaju,
    required this.onMundur,
    required this.onMaju,
    required this.onPilih,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(NutriCareSpacing.xs),
      decoration: BoxDecoration(
        color: NutriCareColors.surface,
        borderRadius: BorderRadius.circular(NutriCareRadius.full),
      ),
      child: Row(
        children: [
          IconButton(
            key: const ValueKey('tanggal-mundur'),
            tooltip: 'Hari sebelumnya',
            onPressed: onMundur,
            icon: const Icon(Icons.chevron_left_rounded),
            color: NutriCareColors.textSecondary,
          ),
          Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(NutriCareRadius.full),
              onTap: onPilih,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: NutriCareSpacing.xs,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.calendar_today_outlined,
                      size: 18,
                      color: NutriCareColors.forest,
                    ),
                    const SizedBox(width: NutriCareSpacing.xxs),
                    Flexible(
                      child: Text(
                        label,
                        key: const ValueKey('label-tanggal'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: NutriCareText.title,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          IconButton(
            key: const ValueKey('tanggal-maju'),
            tooltip: 'Hari berikutnya',
            onPressed: bisaMaju ? onMaju : null,
            icon: const Icon(Icons.chevron_right_rounded),
            color: NutriCareColors.textSecondary,
          ),
        ],
      ),
    );
  }
}

class _KartuKalori extends StatelessWidget {
  final TotalGizi total;
  final TargetGizi target;
  final int streak;

  const _KartuKalori({
    required this.total,
    required this.target,
    required this.streak,
  });

  @override
  Widget build(BuildContext context) {
    final sisa = target.kalori - total.kalori;
    final rasio = target.kalori <= 0 ? 0.0 : total.kalori / target.kalori;

    return Container(
      padding: const EdgeInsets.all(NutriCareSpacing.md),
      decoration: BoxDecoration(
        color: NutriCareColors.leaf.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(NutriCareRadius.card),
      ),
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
                    Text(
                      'ASUPAN KALORI HARIAN',
                      style: NutriCareText.overline.copyWith(
                        color: NutriCareColors.progress,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.end,
                      spacing: NutriCareSpacing.xxs,
                      children: [
                        Text(
                          formatRibuan(total.kalori),
                          key: const ValueKey('total-kalori'),
                          style: NutriCareText.display.copyWith(
                            color: NutriCareColors.forest,
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Text(
                            '/ ${formatRibuan(target.kalori)} kkal',
                            style: NutriCareText.title.copyWith(
                              color: NutriCareColors.textSecondary,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (streak > 0) ...[
                const SizedBox(width: NutriCareSpacing.xs),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: NutriCareSpacing.sm,
                    vertical: NutriCareSpacing.xs,
                  ),
                  decoration: BoxDecoration(
                    color: NutriCareColors.wheat,
                    borderRadius: BorderRadius.circular(NutriCareRadius.full),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.local_fire_department_outlined,
                        size: 18,
                        color: NutriCareColors.textPrimary,
                      ),
                      const SizedBox(width: NutriCareSpacing.xxs),
                      Text(
                        '$streak hari streak',
                        style: NutriCareText.caption.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: NutriCareSpacing.xs),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.info_outline_rounded,
                size: 18,
                color: NutriCareColors.progress,
              ),
              const SizedBox(width: NutriCareSpacing.xs),
              Expanded(
                child: Text.rich(
                  sisa > 0
                      ? TextSpan(
                          children: [
                            const TextSpan(text: 'Butuh '),
                            TextSpan(
                              text: '${formatRibuan(sisa)} kkal',
                              style: const TextStyle(
                                color: NutriCareColors.textPrimary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const TextSpan(
                              text: ' lagi untuk memenuhi target harianmu.',
                            ),
                          ],
                        )
                      : const TextSpan(
                          text: 'Target kalori harianmu sudah terpenuhi.',
                        ),
                  style: NutriCareText.caption.copyWith(
                    color: NutriCareColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: NutriCareSpacing.md),
          _BarProgres(nilai: rasio, latar: NutriCareColors.appBg),
        ],
      ),
    );
  }
}

class _KartuMakro extends StatelessWidget {
  final TotalGizi total;
  final TargetGizi target;

  const _KartuMakro({required this.total, required this.target});

  @override
  Widget build(BuildContext context) {
    final persen = target.kalori <= 0
        ? 0
        : (total.kalori / target.kalori * 100).floor();

    return Container(
      padding: const EdgeInsets.all(NutriCareSpacing.md),
      decoration: BoxDecoration(
        color: NutriCareColors.surface,
        borderRadius: BorderRadius.circular(NutriCareRadius.card),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text('Target makronutrien', style: NutriCareText.title),
              ),
              Text(
                '$persen% terpenuhi',
                style: NutriCareText.caption.copyWith(
                  color: NutriCareColors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: NutriCareSpacing.md),
          _BarisMakro(
            label: 'Karbohidrat',
            warnaLabel: NutriCareColors.forest,
            denganTitik: true,
            nilai: total.karboG,
            target: target.karboG,
          ),
          const SizedBox(height: NutriCareSpacing.sm),
          _BarisMakro(
            label: 'Protein',
            warnaLabel: NutriCareColors.progress,
            nilai: total.proteinG,
            target: target.proteinG,
          ),
          const SizedBox(height: NutriCareSpacing.sm),
          _BarisMakro(
            label: 'Lemak',
            warnaLabel: NutriCareColors.textSecondary,
            nilai: total.lemakG,
            target: target.lemakG,
          ),
        ],
      ),
    );
  }
}

class _BarisMakro extends StatelessWidget {
  final String label;
  final Color warnaLabel;
  final bool denganTitik;
  final double nilai;
  final int target;

  const _BarisMakro({
    required this.label,
    required this.warnaLabel,
    this.denganTitik = false,
    required this.nilai,
    required this.target,
  });

  @override
  Widget build(BuildContext context) {
    final rasio = target <= 0 ? 0.0 : nilai / target;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            if (denganTitik) ...[
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: warnaLabel,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: NutriCareSpacing.xxs),
            ],
            Expanded(
              child: Text(
                label,
                style: NutriCareText.caption.copyWith(
                  color: warnaLabel,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: '${formatDesimal(nilai)} g '),
                  TextSpan(
                    text: '/ $target g',
                    style: const TextStyle(color: NutriCareColors.textTertiary),
                  ),
                  TextSpan(text: ' (${(rasio * 100).floor()}%)'),
                ],
              ),
              style: NutriCareText.caption.copyWith(
                color: NutriCareColors.textSecondary,
              ),
            ),
          ],
        ),
        const SizedBox(height: NutriCareSpacing.xxs),
        _BarProgres(nilai: rasio, latar: NutriCareColors.surfaceSubtle),
      ],
    );
  }
}

class _BarProgres extends StatelessWidget {
  final double nilai;
  final Color latar;

  const _BarProgres({required this.nilai, required this.latar});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(NutriCareRadius.full),
      child: LinearProgressIndicator(
        value: nilai.clamp(0.0, 1.0),
        minHeight: 12,
        backgroundColor: latar,
        color: NutriCareColors.progress,
      ),
    );
  }
}

class _GrupWaktuMakan extends StatelessWidget {
  final String waktuMakan;
  final List<CatatanMakan> daftar;
  final double sisaKalori;
  final VoidCallback onTambah;
  final ValueChanged<CatatanMakan> onUbah;
  final ValueChanged<CatatanMakan> onHapus;
  final VoidCallback? onBukaNutriPlate;
  final VoidCallback onBukaScan;

  const _GrupWaktuMakan({
    required this.waktuMakan,
    required this.daftar,
    required this.sisaKalori,
    required this.onTambah,
    required this.onUbah,
    required this.onHapus,
    required this.onBukaNutriPlate,
    required this.onBukaScan,
  });

  @override
  Widget build(BuildContext context) {
    final label = waktuMakanLabel[waktuMakan]!;
    final totalKalori = TotalGizi.dari(daftar).kalori;
    final (IconData ikon, Color warnaIkon) = switch (waktuMakan) {
      'sarapan' => (Icons.wb_twilight_rounded, NutriCareColors.forest),
      'makan_siang' => (Icons.wb_sunny_outlined, NutriCareColors.warning),
      _ => (Icons.nightlight_outlined, NutriCareColors.forest),
    };

    return Container(
      key: ValueKey('grup-$waktuMakan'),
      padding: const EdgeInsets.all(NutriCareSpacing.md),
      decoration: BoxDecoration(
        color: NutriCareColors.wheat,
        borderRadius: BorderRadius.circular(NutriCareRadius.card),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(ikon, size: 22, color: warnaIkon),
              const SizedBox(width: NutriCareSpacing.xs),
              Expanded(child: Text(label, style: NutriCareText.title)),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: NutriCareSpacing.sm,
                  vertical: NutriCareSpacing.xxs,
                ),
                decoration: BoxDecoration(
                  color: NutriCareColors.surface,
                  borderRadius: BorderRadius.circular(NutriCareRadius.full),
                ),
                child: Text(
                  '${formatRibuan(totalKalori)} kkal',
                  style: NutriCareText.caption.copyWith(
                    color: daftar.isEmpty
                        ? NutriCareColors.textSecondary
                        : NutriCareColors.forest,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: NutriCareSpacing.md),
          if (daftar.isEmpty)
            _KosongWaktuMakan(
              label: label,
              sisaKalori: sisaKalori,
              onBukaNutriPlate: onBukaNutriPlate,
              onBukaScan: onBukaScan,
              onInputManual: onTambah,
            )
          else ...[
            for (final item in daftar) ...[
              _KartuCatatan(
                item: item,
                onUbah: () => onUbah(item),
                onHapus: () => onHapus(item),
              ),
              const SizedBox(height: NutriCareSpacing.sm),
            ],
            const SizedBox(height: NutriCareSpacing.xxs),
            Material(
              color: NutriCareColors.surface,
              shape: const StadiumBorder(),
              child: InkWell(
                key: ValueKey('tambah-$waktuMakan'),
                customBorder: const StadiumBorder(),
                onTap: onTambah,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: NutriCareSpacing.sm,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.add_rounded,
                        size: 18,
                        color: NutriCareColors.forest,
                      ),
                      const SizedBox(width: NutriCareSpacing.xs),
                      Text(
                        'Tambah Makanan',
                        style: NutriCareText.caption.copyWith(
                          color: NutriCareColors.forest,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _KartuCatatan extends StatelessWidget {
  final CatatanMakan item;
  final VoidCallback onUbah;
  final VoidCallback onHapus;

  const _KartuCatatan({
    required this.item,
    required this.onUbah,
    required this.onHapus,
  });

  @override
  Widget build(BuildContext context) {
    final meta = NutriCareText.caption.copyWith(
      color: NutriCareColors.textSecondary,
    );

    return Container(
      key: ValueKey('catatan-${item.id}'),
      padding: const EdgeInsets.all(NutriCareSpacing.sm),
      decoration: BoxDecoration(
        color: NutriCareColors.surfaceSubtle,
        borderRadius: BorderRadius.circular(NutriCareRadius.input),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: NutriCareSpacing.xs,
                      runSpacing: NutriCareSpacing.xxs,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          item.namaMakanan,
                          style: NutriCareText.caption.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        _BadgeSumber(label: item.labelSumber),
                      ],
                    ),
                    if (item.keterangan.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(item.keterangan, style: meta),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: NutriCareSpacing.xs),
              Text(
                '${formatRibuan(item.kalori)} kkal',
                style: NutriCareText.caption.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: NutriCareSpacing.xs),
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: NutriCareSpacing.sm,
                  children: [
                    _NilaiMakro('P', item.proteinG),
                    _NilaiMakro('K', item.karboG),
                    _NilaiMakro('L', item.lemakG),
                  ],
                ),
              ),
              _TombolBulat(
                key: ValueKey('ubah-${item.id}'),
                ikon: Icons.edit_outlined,
                tooltip: 'Ubah porsi',
                onTap: onUbah,
              ),
              const SizedBox(width: NutriCareSpacing.xxs),
              _TombolBulat(
                key: ValueKey('hapus-${item.id}'),
                ikon: Icons.delete_outline_rounded,
                tooltip: 'Hapus makanan',
                warnaHover: NutriCareColors.error,
                onTap: onHapus,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BadgeSumber extends StatelessWidget {
  final String label;

  const _BadgeSumber({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: NutriCareSpacing.xs,
        vertical: 2,
      ),
      decoration: BoxDecoration(
        color: NutriCareColors.surface,
        borderRadius: BorderRadius.circular(NutriCareRadius.badge),
      ),
      child: Text(
        label,
        style: NutriCareText.caption.copyWith(
          color: label == 'Input manual'
              ? NutriCareColors.textSecondary
              : NutriCareColors.forest,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _NilaiMakro extends StatelessWidget {
  final String huruf;
  final double nilai;

  const _NilaiMakro(this.huruf, this.nilai);

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(text: '$huruf: '),
          TextSpan(
            text: '${formatDesimal(nilai)} g',
            style: const TextStyle(
              color: NutriCareColors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
      style: NutriCareText.caption.copyWith(
        color: NutriCareColors.textSecondary,
      ),
    );
  }
}

class _TombolBulat extends StatelessWidget {
  final IconData ikon;
  final String tooltip;
  final VoidCallback onTap;
  final Color warnaHover;

  const _TombolBulat({
    super.key,
    required this.ikon,
    required this.tooltip,
    required this.onTap,
    this.warnaHover = NutriCareColors.forest,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: NutriCareColors.surface,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          hoverColor: warnaHover.withValues(alpha: 0.08),
          onTap: onTap,
          child: SizedBox(
            width: 32,
            height: 32,
            child: Icon(ikon, size: 18, color: NutriCareColors.textSecondary),
          ),
        ),
      ),
    );
  }
}

class _KosongWaktuMakan extends StatelessWidget {
  final String label;
  final double sisaKalori;
  final VoidCallback? onBukaNutriPlate;
  final VoidCallback onBukaScan;
  final VoidCallback onInputManual;

  const _KosongWaktuMakan({
    required this.label,
    required this.sisaKalori,
    required this.onBukaNutriPlate,
    required this.onBukaScan,
    required this.onInputManual,
  });

  @override
  Widget build(BuildContext context) {
    final kecil = label.toLowerCase();
    return Container(
      padding: const EdgeInsets.all(NutriCareSpacing.md),
      decoration: BoxDecoration(
        color: NutriCareColors.surface,
        borderRadius: BorderRadius.circular(NutriCareRadius.input),
      ),
      child: Column(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: const BoxDecoration(
              color: NutriCareColors.surfaceSubtle,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.no_meals_outlined,
              color: NutriCareColors.forest,
            ),
          ),
          const SizedBox(height: NutriCareSpacing.xs),
          Text(
            'Belum ada catatan $kecil',
            textAlign: TextAlign.center,
            style: NutriCareText.caption.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 2),
          Text.rich(
            TextSpan(
              children: [
                if (sisaKalori > 0) ...[
                  const TextSpan(text: 'Target sisa hari ini: '),
                  TextSpan(
                    text: '${formatRibuan(sisaKalori)} kkal',
                    style: const TextStyle(
                      color: NutriCareColors.progress,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const TextSpan(text: '. '),
                ],
                TextSpan(text: 'Catat ${kecil}mu, yuk.'),
              ],
            ),
            textAlign: TextAlign.center,
            style: NutriCareText.caption.copyWith(
              color: NutriCareColors.textSecondary,
            ),
          ),
          const SizedBox(height: NutriCareSpacing.sm),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: NutriCareSpacing.xs,
            runSpacing: NutriCareSpacing.xs,
            children: [
              if (onBukaNutriPlate != null)
                _AksiCepat(
                  ikon: Icons.storefront_outlined,
                  label: 'NutriPlate',
                  onTap: onBukaNutriPlate!,
                ),
              _AksiCepat(
                ikon: Icons.photo_camera_outlined,
                label: 'Calorie Scan',
                onTap: onBukaScan,
              ),
              _AksiCepat(
                ikon: Icons.edit_note_rounded,
                label: 'Input manual',
                onTap: onInputManual,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AksiCepat extends StatelessWidget {
  final IconData ikon;
  final String label;
  final VoidCallback onTap;

  const _AksiCepat({
    required this.ikon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: NutriCareColors.surfaceSubtle,
      shape: const StadiumBorder(),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: NutriCareSpacing.sm,
            vertical: NutriCareSpacing.xs,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(ikon, size: 18, color: NutriCareColors.forest),
              const SizedBox(width: NutriCareSpacing.xs),
              Text(
                label,
                style: NutriCareText.caption.copyWith(
                  color: NutriCareColors.forest,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
