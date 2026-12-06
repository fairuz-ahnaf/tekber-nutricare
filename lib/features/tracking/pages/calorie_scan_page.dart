// Dibuat oleh Azizah Alhasna NRP 5026241186
import 'package:flutter/material.dart';

import '../../../core/app_config.dart';
import '../../../core/demo_session.dart';
import '../../../core/design_tokens.dart';
import '../../../core/format.dart';
import '../../../core/widgets/app_states.dart';
import '../../nutriplate/data/in_memory_nutriplate_repository.dart';
import '../../nutriplate/data/nutriplate_repository.dart';
import '../../nutriplate/data/supabase_nutriplate_repository.dart';
import '../../nutriplate/models/menu.dart';
import '../data/calorie_scan_engine.dart';
import '../data/in_memory_nutri_track_repository.dart';
import '../data/nutri_track_repository.dart';
import '../models/catatan_makan.dart';

// Halaman Calorie Scan (desain 14-calorie-scan + Permission).
// Create: hasil scan disimpan ke food_diary dengan sumber='scan'.
class CalorieScanPage extends StatefulWidget {
  final NutriPlateRepository? menuRepository; // sumber daftar menu kantin
  final NutriTrackRepository? diaryRepository; // tujuan simpan (food_diary)
  final CalorieScanEngine engine;
  final DemoSession session; // alergi pengguna
  final DateTime? sekarang; // untuk test

  const CalorieScanPage({
    super.key,
    this.menuRepository,
    this.diaryRepository,
    this.engine = const DemoCalorieScanEngine(),
    this.session = demoSession,
    this.sekarang,
  });

  @override
  State<CalorieScanPage> createState() => _CalorieScanPageState();
}

enum _Status { menungguIzin, memindai, selesai, gagal }

class _CalorieScanPageState extends State<CalorieScanPage> {
  late final NutriPlateRepository menuRepo =
      widget.menuRepository ??
      (AppConfig.useSupabase
          ? SupabaseNutriPlateRepository()
          : InMemoryNutriPlateRepository());
  late final NutriTrackRepository diaryRepo =
      widget.diaryRepository ?? buatNutriTrackRepository();

  DateTime get sekarang => widget.sekarang ?? DateTime.now();

  _Status status = _Status.menungguIzin;
  String? error;
  List<Menu> menus = [];
  TargetGizi target = TargetGizi.bawaan;
  HasilScan? hasil;
  late String waktuMakan = waktuMakanDariJam(sekarang);
  bool catatAlergi = false;
  bool menyimpan = false;

  // Tombol "Izinkan akses kamera" / "Pilih foto dari galeri" / shutter.
  Future<void> mulaiPindai() async {
    setState(() {
      status = _Status.memindai;
      error = null;
    });
    try {
      if (menus.isEmpty) {
        final data = await Future.wait([
          menuRepo.ambilMenus(),
          diaryRepo.ambilTarget(),
        ]);
        menus = data[0] as List<Menu>;
        target = data[1] as TargetGizi;
      }
      final h = await widget.engine.pindai(menus);
      if (!mounted) return;
      setState(() {
        hasil = h;
        catatAlergi = false;
        status = _Status.selesai;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        status = _Status.gagal;
        error = 'Makanan belum bisa dikenali. Coba ambil foto lagi.';
      });
    }
  }

  // Ikon pensil: pilih nama makanan yang benar dari daftar menu kantin.
  Future<void> koreksiNama() async {
    final pilihan = await showModalBottomSheet<Menu>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: NutriCareColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(NutriCareRadius.sheet),
        ),
      ),
      builder: (context) => _DaftarKoreksi(menus: menus),
    );
    if (pilihan == null || !mounted) return;
    setState(() {
      hasil = HasilScan(menu: pilihan, akurasi: null);
      catatAlergi = false;
    });
  }

  String _labelCatatanAlergi(List<MenuAlergen> cocok) =>
      'Bumbu dipisah / opsi bebas ${cocok.map((a) => a.nama.toLowerCase()).join(', ')}';

  // CREATE: INSERT food_diary (sumber='scan').
  Future<void> simpan() async {
    final h = hasil!;
    final menu = h.menu;
    final cocok = menu.alergenCocok(widget.session.alergi);
    final jam =
        '${sekarang.hour.toString().padLeft(2, '0')}:'
        '${sekarang.minute.toString().padLeft(2, '0')}';

    setState(() => menyimpan = true);
    try {
      await diaryRepo.tambahCatatan(
        CatatanMakan(
          tanggal: DateTime(sekarang.year, sekarang.month, sekarang.day),
          jam: jam,
          waktuMakan: waktuMakan,
          sumber: 'scan',
          menuId: menu.id,
          namaMakanan: menu.nama,
          keteranganPorsi: menu.porsi,
          kalori: menu.kalori,
          karboG: menu.karboG,
          proteinG: menu.proteinG,
          lemakG: menu.lemakG,
          catatan: catatAlergi && cocok.isNotEmpty
              ? _labelCatatanAlergi(cocok)
              : null,
          namaStan: menu.stan.nama,
          akurasiScan: h.akurasi,
        ),
      );
      if (!mounted) return;
      tampilkanSnackBar(
        context,
        '${menu.nama} disimpan ke ${waktuMakanLabel[waktuMakan]}',
      );
      final ditutup = await Navigator.maybePop(context, true);
      // Halaman pertama (tidak bisa ditutup): hentikan loading di tombol.
      if (!ditutup && mounted) setState(() => menyimpan = false);
    } catch (e) {
      if (!mounted) return;
      setState(() => menyimpan = false);
      tampilkanSnackBar(
        context,
        e is NutriTrackException ? e.pesan : 'Gagal menyimpan. Coba lagi.',
      );
    }
  }

  // ------------------------------------------------------------------ UI

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: NutriCareColors.textPrimary,
      body: Stack(
        children: [
          Column(
            children: [
              _buildHeader(),
              Expanded(
                child: SingleChildScrollView(
                  key: const ValueKey('scan-scroll'),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _Viewfinder(
                        status: status,
                        hasil: hasil,
                        onShutter: status == _Status.memindai
                            ? null
                            : mulaiPindai,
                      ),
                      Transform.translate(
                        offset: const Offset(0, -20),
                        child: _buildSheet(),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          if (status == _Status.menungguIzin)
            _DialogIzinKamera(onIzinkan: mulaiPindai, onGaleri: mulaiPindai),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      color: NutriCareColors.textPrimary,
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: 56,
          child: Row(
            children: [
              const SizedBox(width: NutriCareSpacing.xs),
              IconButton(
                tooltip: 'Kembali',
                onPressed: () => Navigator.maybePop(context),
                icon: const Icon(
                  Icons.arrow_back_rounded,
                  color: NutriCareColors.surface,
                ),
              ),
              const Expanded(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.center_focus_strong_outlined,
                      size: 18,
                      color: NutriCareColors.progress,
                    ),
                    SizedBox(width: NutriCareSpacing.xxs),
                    Text(
                      'Calorie Scan',
                      style: TextStyle(
                        fontFamily: NutriCareText.family,
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        color: NutriCareColors.surface,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 56),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSheet() {
    final Widget isi;
    switch (status) {
      case _Status.selesai:
        isi = _buildHasil(hasil!);
      case _Status.gagal:
        isi = Padding(
          padding: const EdgeInsets.symmetric(vertical: NutriCareSpacing.xl),
          child: ErrorState(pesan: error!, onRetry: mulaiPindai),
        );
      case _Status.memindai:
        isi = const Padding(
          padding: EdgeInsets.symmetric(vertical: NutriCareSpacing.xl),
          child: LoadingState(pesan: 'Menganalisis makanan...'),
        );
      case _Status.menungguIzin:
        isi = const SizedBox(height: 360);
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(
        NutriCareSpacing.screenMargin,
        NutriCareSpacing.sm,
        NutriCareSpacing.screenMargin,
        NutriCareSpacing.xxl,
      ),
      decoration: const BoxDecoration(
        color: NutriCareColors.surface,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(NutriCareRadius.sheet),
        ),
        boxShadow: NutriCareElevation.e2,
      ),
      child: isi,
    );
  }

  Widget _buildHasil(HasilScan h) {
    final menu = h.menu;
    final cocok = menu.alergenCocok(widget.session.alergi);
    final persenTarget = target.kalori <= 0
        ? 0
        : (menu.kalori / target.kalori * 100).round();
    final caption = NutriCareText.caption.copyWith(
      color: NutriCareColors.textSecondary,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Baris badge + tombol koreksi
        Row(
          children: [
            Expanded(
              child: Wrap(
                spacing: NutriCareSpacing.xs,
                runSpacing: NutriCareSpacing.xxs,
                children: [
                  _Pil(
                    ikon: h.akurasi == null
                        ? Icons.edit_outlined
                        : Icons.check_circle_outline_rounded,
                    teks: h.akurasi == null
                        ? 'DIKOREKSI MANUAL'
                        : 'AI DETEKSI BERHASIL',
                    warna: NutriCareColors.progress,
                  ),
                  _Pil(
                    teks: menu.sumberGizi == 'TKPI'
                        ? 'TKPI Kemenkes'
                        : menu.sumberGizi,
                  ),
                ],
              ),
            ),
            IconButton(
              key: const ValueKey('koreksi-nama'),
              tooltip: 'Koreksi nama makanan',
              onPressed: koreksiNama,
              style: IconButton.styleFrom(
                backgroundColor: NutriCareColors.surfaceSubtle,
              ),
              icon: const Icon(
                Icons.edit_outlined,
                size: 18,
                color: NutriCareColors.textSecondary,
              ),
            ),
          ],
        ),
        const SizedBox(height: NutriCareSpacing.sm),

        // Nama makanan & asal stan
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Text(
                menu.nama,
                key: const ValueKey('nama-hasil'),
                style: NutriCareText.heading2.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (h.akurasi != null) ...[
              const SizedBox(width: NutriCareSpacing.xs),
              Text(
                '${formatDesimal(h.akurasi!)}% cocok',
                style: NutriCareText.caption.copyWith(
                  color: NutriCareColors.progress,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 2),
        Row(
          children: [
            const Icon(
              Icons.storefront_outlined,
              size: 18,
              color: NutriCareColors.forest,
            ),
            const SizedBox(width: NutriCareSpacing.xs),
            Expanded(
              child: Text(
                [
                  menu.stan.lokasiKantin,
                  menu.stan.nama,
                ].where((t) => t.isNotEmpty).join(' • '),
                style: caption,
              ),
            ),
          ],
        ),
        const SizedBox(height: NutriCareSpacing.md),

        // Peringatan alergen (alergi profil pengguna)
        if (cocok.isNotEmpty) ...[
          _KartuAlergen(
            alergen: cocok,
            namaProfil: widget.session.namaDepan,
            labelCatatan: _labelCatatanAlergi(cocok),
            aktif: catatAlergi,
            onToggle: () => setState(() => catatAlergi = !catatAlergi),
          ),
          const SizedBox(height: NutriCareSpacing.md),
        ],

        // Ringkasan energi & makro
        _KartuEnergi(menu: menu, persenTarget: persenTarget),
        const SizedBox(height: NutriCareSpacing.md),

        // Pilih waktu makan
        const Text('Simpan ke jadwal makan', style: NutriCareText.label),
        const SizedBox(height: NutriCareSpacing.xs),
        Row(
          children: [
            for (final w in urutanWaktuMakan) ...[
              Expanded(
                child: _TombolWaktu(
                  key: ValueKey('slot-$w'),
                  label: waktuMakanLabel[w]!,
                  aktif: waktuMakan == w,
                  onTap: () => setState(() => waktuMakan = w),
                ),
              ),
              if (w != urutanWaktuMakan.last)
                const SizedBox(width: NutriCareSpacing.xs),
            ],
          ],
        ),
        const SizedBox(height: NutriCareSpacing.md),

        // Disclaimer
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(
              Icons.info_outline_rounded,
              size: 18,
              color: NutriCareColors.textSecondary,
            ),
            const SizedBox(width: NutriCareSpacing.xs),
            Expanded(
              child: Text(
                'Nilai gizi merupakan estimasi standar TKPI per porsi. '
                'Sesuaikan porsi di Nutri Track jika konsumsi tidak habis atau '
                'request khusus di stan kantin. Hasil ini saran gizi, bukan '
                'diagnosis medis.',
                style: NutriCareText.overline.copyWith(
                  color: NutriCareColors.textSecondary,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 0,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: NutriCareSpacing.lg),

        FilledButton.icon(
          key: const ValueKey('simpan-scan'),
          onPressed: menyimpan ? null : simpan,
          style: FilledButton.styleFrom(
            backgroundColor: NutriCareColors.forest,
            minimumSize: const Size.fromHeight(52),
            shape: const StadiumBorder(),
          ),
          icon: menyimpan
              ? const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: NutriCareColors.textOnBrand,
                  ),
                )
              : const Icon(Icons.post_add_rounded, size: 18),
          label: Text(
            'Simpan ke Nutri Track (${waktuMakanLabel[waktuMakan]})',
            style: NutriCareText.button.copyWith(
              color: NutriCareColors.textOnBrand,
            ),
          ),
        ),
      ],
    );
  }
}

// ------------------------------------------------------------------ widgets

class _Viewfinder extends StatelessWidget {
  final _Status status;
  final HasilScan? hasil;
  final VoidCallback? onShutter;

  const _Viewfinder({
    required this.status,
    required this.hasil,
    required this.onShutter,
  });

  @override
  Widget build(BuildContext context) {
    final menu = hasil?.menu;
    final (String atas, String bawah) = switch (status) {
      _Status.selesai => (
        hasil!.akurasi == null
            ? 'Nama dikoreksi manual'
            : 'Deteksi AI aktif • Akurasi ${formatDesimal(hasil!.akurasi!)}%',
        '${menu!.nama} (${menu.porsi})',
      ),
      _Status.memindai => ('Deteksi AI aktif', 'Memindai makanan...'),
      _Status.gagal => ('Deteksi gagal', 'Coba foto ulang'),
      _Status.menungguIzin => ('Kamera belum aktif', 'Izinkan akses kamera'),
    };

    return SizedBox(
      height: 400,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Kamera DEMO: foto contoh dari aset NutriSight.
          Image.asset(
            'assets/images/nutrisight/detail_hero.jpg',
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) =>
                const ColoredBox(color: NutriCareColors.textPrimary),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  NutriCareColors.textPrimary.withValues(alpha: 0.6),
                  Colors.transparent,
                  NutriCareColors.textPrimary.withValues(alpha: 0.8),
                ],
              ),
            ),
          ),
          // Bingkai sudut target
          const Positioned(
            left: 32,
            right: 32,
            top: 40,
            bottom: 96,
            child: _BingkaiSudut(),
          ),
          // HUD hasil deteksi
          Positioned(
            left: 48,
            right: 48,
            top: 120,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: NutriCareSpacing.md,
                  vertical: NutriCareSpacing.xs,
                ),
                decoration: BoxDecoration(
                  color: NutriCareColors.textPrimary.withValues(alpha: 0.85),
                  borderRadius: BorderRadius.circular(NutriCareRadius.full),
                  boxShadow: NutriCareElevation.e2,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.circle,
                      size: 12,
                      color: NutriCareColors.progress,
                    ),
                    const SizedBox(width: NutriCareSpacing.xs),
                    Flexible(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            atas,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: NutriCareText.caption.copyWith(
                              color: NutriCareColors.textOnBrandMuted,
                            ),
                          ),
                          Text(
                            bawah,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: NutriCareText.caption.copyWith(
                              color: NutriCareColors.surface,
                              fontWeight: FontWeight.w700,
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
          // Tips kamera
          Positioned(
            left: 32,
            right: 32,
            bottom: 104,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: NutriCareSpacing.sm,
                  vertical: NutriCareSpacing.xxs,
                ),
                decoration: BoxDecoration(
                  color: NutriCareColors.textPrimary.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(NutriCareRadius.full),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.lightbulb_outline_rounded,
                      size: 18,
                      color: NutriCareColors.surfaceSubtle,
                    ),
                    const SizedBox(width: NutriCareSpacing.xs),
                    Flexible(
                      child: Text(
                        'Pastikan seluruh piring terlihat jelas',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: NutriCareText.overline.copyWith(
                          color: NutriCareColors.surfaceSubtle,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          // Tombol shutter (foto ulang)
          Positioned(
            left: 0,
            right: 0,
            bottom: 28,
            child: Center(
              child: Tooltip(
                message: 'Ambil foto',
                child: Material(
                  color: NutriCareColors.forest,
                  shape: const CircleBorder(),
                  elevation: 6,
                  child: InkWell(
                    key: const ValueKey('shutter'),
                    customBorder: const CircleBorder(),
                    onTap: onShutter,
                    child: Container(
                      width: 64,
                      height: 64,
                      padding: const EdgeInsets.all(6),
                      child: Container(
                        decoration: BoxDecoration(
                          color: NutriCareColors.progress,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: NutriCareColors.surface,
                            width: 2,
                          ),
                        ),
                        child: const Icon(
                          Icons.photo_camera_outlined,
                          size: 20,
                          color: NutriCareColors.surface,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BingkaiSudut extends StatelessWidget {
  const _BingkaiSudut();

  @override
  Widget build(BuildContext context) {
    const sisi = BorderSide(color: NutriCareColors.progress, width: 3);
    Widget sudut(Alignment posisi, Border border) => Align(
      alignment: posisi,
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(border: border),
      ),
    );
    return Stack(
      children: [
        sudut(Alignment.topLeft, const Border(top: sisi, left: sisi)),
        sudut(Alignment.topRight, const Border(top: sisi, right: sisi)),
        sudut(Alignment.bottomLeft, const Border(bottom: sisi, left: sisi)),
        sudut(Alignment.bottomRight, const Border(bottom: sisi, right: sisi)),
      ],
    );
  }
}

class _DialogIzinKamera extends StatelessWidget {
  final VoidCallback onIzinkan;
  final VoidCallback onGaleri;

  const _DialogIzinKamera({required this.onIzinkan, required this.onGaleri});

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: ColoredBox(
        color: NutriCareColors.textPrimary.withValues(alpha: 0.45),
        child: Center(
          child: Container(
            key: const ValueKey('dialog-izin-kamera'),
            margin: const EdgeInsets.symmetric(
              horizontal: NutriCareSpacing.xl,
            ),
            constraints: const BoxConstraints(maxWidth: 360),
            padding: const EdgeInsets.all(NutriCareSpacing.md),
            decoration: BoxDecoration(
              color: NutriCareColors.surface,
              borderRadius: BorderRadius.circular(NutriCareRadius.card),
              boxShadow: NutriCareElevation.e2,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: NutriCareSpacing.xs),
                Center(
                  child: Container(
                    width: 56,
                    height: 56,
                    decoration: const BoxDecoration(
                      color: NutriCareColors.surfaceSubtle,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.photo_camera_outlined,
                      color: NutriCareColors.forest,
                    ),
                  ),
                ),
                const SizedBox(height: NutriCareSpacing.md),
                const Text(
                  'Izinkan akses kamera',
                  textAlign: TextAlign.center,
                  style: NutriCareText.title,
                ),
                const SizedBox(height: NutriCareSpacing.xxs),
                Text(
                  'NutriCare membutuhkan akses kamera untuk memindai '
                  'makananmu dan menghitung estimasi kalori serta '
                  'makronutrien secara otomatis.',
                  textAlign: TextAlign.center,
                  style: NutriCareText.caption.copyWith(
                    color: NutriCareColors.textSecondary,
                  ),
                ),
                const SizedBox(height: NutriCareSpacing.md),
                FilledButton.icon(
                  key: const ValueKey('izinkan-kamera'),
                  onPressed: onIzinkan,
                  style: FilledButton.styleFrom(
                    backgroundColor: NutriCareColors.forest,
                    minimumSize: const Size.fromHeight(44),
                    shape: const StadiumBorder(),
                  ),
                  icon: const Icon(Icons.videocam_outlined, size: 18),
                  label: const Text('Izinkan akses kamera'),
                ),
                const SizedBox(height: NutriCareSpacing.xs),
                TextButton.icon(
                  key: const ValueKey('pilih-galeri'),
                  onPressed: onGaleri,
                  style: TextButton.styleFrom(
                    backgroundColor: NutriCareColors.surfaceSubtle,
                    foregroundColor: NutriCareColors.textPrimary,
                    minimumSize: const Size.fromHeight(44),
                    shape: const StadiumBorder(),
                  ),
                  icon: const Icon(Icons.photo_library_outlined, size: 18),
                  label: const Text('Pilih foto dari galeri'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Pil extends StatelessWidget {
  final IconData? ikon;
  final String teks;
  final Color warna;

  const _Pil({
    this.ikon,
    required this.teks,
    this.warna = NutriCareColors.textSecondary,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: NutriCareSpacing.sm,
        vertical: NutriCareSpacing.xxs,
      ),
      decoration: BoxDecoration(
        color: NutriCareColors.appBg,
        borderRadius: BorderRadius.circular(NutriCareRadius.full),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (ikon != null) ...[
            Icon(ikon, size: 14, color: warna),
            const SizedBox(width: NutriCareSpacing.xxs),
          ],
          Text(teks, style: NutriCareText.overline.copyWith(color: warna)),
        ],
      ),
    );
  }
}

class _KartuAlergen extends StatelessWidget {
  final List<MenuAlergen> alergen;
  final String namaProfil;
  final String labelCatatan;
  final bool aktif;
  final VoidCallback onToggle;

  const _KartuAlergen({
    required this.alergen,
    required this.namaProfil,
    required this.labelCatatan,
    required this.aktif,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    final nama = alergen.map((a) => a.nama).join(', ');
    final keterangan = alergen
        .where((a) => a.keterangan.isNotEmpty)
        .map((a) => '${a.nama} ${a.keterangan}')
        .join('; ');

    return Container(
      key: const ValueKey('kartu-alergen'),
      padding: const EdgeInsets.all(NutriCareSpacing.sm),
      decoration: BoxDecoration(
        color: NutriCareColors.warningBg,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: NutriCareColors.warning.withValues(alpha: 0.2),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.warning_amber_rounded,
              size: 20,
              color: NutriCareColors.warning,
            ),
          ),
          const SizedBox(width: NutriCareSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        'Peringatan Alergen: $nama',
                        style: NutriCareText.caption.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: NutriCareSpacing.xs),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: NutriCareColors.wheat,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        'Profil $namaProfil',
                        style: NutriCareText.overline.copyWith(
                          fontSize: 10,
                          letterSpacing: 0,
                          color: const Color(0xFF574325),
                        ),
                      ),
                    ),
                  ],
                ),
                if (keterangan.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    'Mengandung $keterangan.',
                    style: NutriCareText.caption.copyWith(
                      color: NutriCareColors.textSecondary,
                    ),
                  ),
                ],
                const SizedBox(height: NutriCareSpacing.xs),
                Material(
                  color: aktif
                      ? NutriCareColors.forest
                      : NutriCareColors.surface,
                  shape: const StadiumBorder(),
                  child: InkWell(
                    key: const ValueKey('catat-alergi'),
                    customBorder: const StadiumBorder(),
                    onTap: onToggle,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: NutriCareSpacing.sm,
                        vertical: NutriCareSpacing.xxs,
                      ),
                      child: Text(
                        '${aktif ? '✓' : '+'} Catat: $labelCatatan',
                        style: NutriCareText.overline.copyWith(
                          letterSpacing: 0.5,
                          fontWeight: FontWeight.w600,
                          color: aktif
                              ? NutriCareColors.textOnBrand
                              : NutriCareColors.forest,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _KartuEnergi extends StatelessWidget {
  final Menu menu;
  final int persenTarget;

  const _KartuEnergi({required this.menu, required this.persenTarget});

  @override
  Widget build(BuildContext context) {
    // Energi tiap makro: karbo & protein 4 kkal/g, lemak 9 kkal/g.
    final kKarbo = menu.karboG * 4;
    final kProtein = menu.proteinG * 4;
    final kLemak = menu.lemakG * 9;
    final totalMakro = kKarbo + kProtein + kLemak;
    int persen(double k) => totalMakro <= 0 ? 0 : (k / totalMakro * 100).round();

    final makro = [
      ('Karbo', menu.karboG, kKarbo, NutriCareColors.progress),
      ('Protein', menu.proteinG, kProtein, NutriCareColors.forest),
      ('Lemak', menu.lemakG, kLemak, NutriCareColors.wheat),
    ];

    return Container(
      padding: const EdgeInsets.all(NutriCareSpacing.md),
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
                    Text(
                      'ESTIMASI TOTAL ENERGI',
                      style: NutriCareText.overline.copyWith(
                        color: NutriCareColors.textSecondary,
                      ),
                    ),
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.end,
                      spacing: NutriCareSpacing.xxs,
                      children: [
                        Text(
                          formatRibuan(menu.kalori),
                          key: const ValueKey('kalori-scan'),
                          style: NutriCareText.display.copyWith(
                            color: NutriCareColors.forest,
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Text(
                            'kkal',
                            style: NutriCareText.title.copyWith(
                              color: NutriCareColors.forest,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: NutriCareSpacing.sm,
                        vertical: NutriCareSpacing.xxs,
                      ),
                      decoration: BoxDecoration(
                        color: NutriCareColors.surface,
                        borderRadius: BorderRadius.circular(
                          NutriCareRadius.full,
                        ),
                      ),
                      child: Text(
                        '$persenTarget% target harian',
                        style: NutriCareText.caption.copyWith(
                          color: NutriCareColors.progress,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(height: NutriCareSpacing.xxs),
                    Text(
                      'Standar menu mahasiswa ITS',
                      textAlign: TextAlign.right,
                      style: NutriCareText.overline.copyWith(
                        color: NutriCareColors.textSecondary,
                        letterSpacing: 0,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: NutriCareSpacing.md),
          ClipRRect(
            borderRadius: BorderRadius.circular(NutriCareRadius.full),
            child: SizedBox(
              height: 12,
              child: Row(
                children: [
                  for (final (_, _, kkal, warna) in makro)
                    if (kkal > 0)
                      Expanded(
                        flex: (kkal * 10).round(),
                        child: ColoredBox(color: warna),
                      ),
                ],
              ),
            ),
          ),
          const SizedBox(height: NutriCareSpacing.sm),
          Row(
            children: [
              for (final (label, gram, kkal, warna) in makro) ...[
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(NutriCareSpacing.sm),
                    decoration: BoxDecoration(
                      color: NutriCareColors.surface.withValues(alpha: 0.7),
                      borderRadius: BorderRadius.circular(
                        NutriCareRadius.input,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: warna,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: NutriCareSpacing.xxs),
                            Flexible(
                              child: Text(
                                label,
                                overflow: TextOverflow.ellipsis,
                                style: NutriCareText.overline.copyWith(
                                  color: NutriCareColors.textSecondary,
                                  letterSpacing: 0,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${formatDesimal(gram)} g',
                          style: NutriCareText.title.copyWith(
                            fontWeight: FontWeight.w700,
                            color: label == 'Protein'
                                ? NutriCareColors.forest
                                : NutriCareColors.textPrimary,
                          ),
                        ),
                        Text(
                          '${formatRibuan(kkal)} kkal (${persen(kkal)}%)',
                          style: NutriCareText.overline.copyWith(
                            color: NutriCareColors.textSecondary,
                            fontWeight: FontWeight.w500,
                            letterSpacing: 0,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (label != 'Lemak') const SizedBox(width: NutriCareSpacing.xs),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _TombolWaktu extends StatelessWidget {
  final String label;
  final bool aktif;
  final VoidCallback onTap;

  const _TombolWaktu({
    super.key,
    required this.label,
    required this.aktif,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: aktif ? NutriCareColors.forest : NutriCareColors.surfaceSubtle,
      shape: const StadiumBorder(),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: NutriCareSpacing.xs),
          child: Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: NutriCareText.caption.copyWith(
              fontWeight: aktif ? FontWeight.w700 : FontWeight.w500,
              color: aktif
                  ? NutriCareColors.textOnBrand
                  : NutriCareColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

class _DaftarKoreksi extends StatelessWidget {
  final List<Menu> menus;

  const _DaftarKoreksi({required this.menus});

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.6,
      maxChildSize: 0.9,
      builder: (context, scroll) => ListView(
        controller: scroll,
        padding: const EdgeInsets.all(NutriCareSpacing.screenMargin),
        children: [
          const Text('Koreksi nama makanan', style: NutriCareText.heading2),
          const SizedBox(height: NutriCareSpacing.xxs),
          Text(
            'Pilih menu kantin yang sesuai dengan fotomu.',
            style: NutriCareText.caption.copyWith(
              color: NutriCareColors.textSecondary,
            ),
          ),
          const SizedBox(height: NutriCareSpacing.sm),
          for (final m in menus)
            ListTile(
              key: ValueKey('pilih-menu-${m.id}'),
              contentPadding: EdgeInsets.zero,
              title: Text(m.nama, style: NutriCareText.label),
              subtitle: Text(
                '${m.stan.nama} • ${formatRibuan(m.kalori)} kkal',
                style: NutriCareText.caption.copyWith(
                  color: NutriCareColors.textSecondary,
                ),
              ),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => Navigator.pop(context, m),
            ),
        ],
      ),
    );
  }
}
