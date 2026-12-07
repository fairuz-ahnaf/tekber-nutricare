// Dibuat oleh Muhammad Fairuz Ahnaf (NRP 5026241169)
//
// Kelola Jadwal Konsultasi Ahli Gizi - desain 09-kelola-jadwal.html.
// CRUD: Create (tambah sesi), Read (slot per hari), Update (aktif/nonaktif,
// platform), Delete (hapus sesi yang belum dipesan).
import 'package:flutter/material.dart';

import '../../../core/app_config.dart';
import '../../../core/design_tokens.dart';
import '../../../core/supabase_config.dart';
import '../../auth/theme/auth_theme.dart';
import '../data/expert_repository.dart';
import '../data/expert_schedule_providers.dart';
import '../data/expert_schedule_repository.dart';
import '../data/in_memory_expert_repository.dart';
import '../data/supabase_expert_repository.dart';
import '../models/expert_schedule_models.dart';
import '../widgets/expert_tab_navigation.dart';
import '../widgets/expert_ui.dart';
import '../widgets/patient_directory.dart';

class ExpertSchedulePage extends StatefulWidget {
  const ExpertSchedulePage({
    super.key,
    this.repository,
    this.scheduleRepository,
    this.sekarang,
  });

  final ExpertRepository? repository;
  final ExpertScheduleRepository? scheduleRepository;
  final DateTime? sekarang;

  @override
  State<ExpertSchedulePage> createState() => _ExpertSchedulePageState();
}

class _ExpertSchedulePageState extends State<ExpertSchedulePage> {
  late final ExpertRepository _expert =
      widget.repository ??
      (AppConfig.useSupabase
          ? SupabaseExpertRepository(supabase)
          : MemoryExpertRepository());
  late final ExpertScheduleRepository _repo =
      widget.scheduleRepository ?? buatExpertScheduleRepository();
  late final DateTime _hariIni = hanyaTanggal(widget.sekarang ?? DateTime.now());
  late DateTime _tanggal = _hariIni;

  List<ExpertSlot> _slots = [];
  bool _loading = true;
  bool _sibuk = false;
  String? _error;

  /// 7 hari ke depan mulai hari ini.
  List<DateTime> get _hari => [
    for (var i = 0; i < 7; i++) _hariIni.add(Duration(days: i)),
  ];

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final hasil = await _repo.slotHari(_tanggal);
      if (!mounted) return;
      setState(() {
        _slots = hasil;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = friendlyError(e);
        _loading = false;
      });
    }
  }

  Future<void> _jalankan(Future<void> Function() aksi, String berhasil) async {
    if (_sibuk) return;
    setState(() => _sibuk = true);
    try {
      await aksi();
      if (!mounted) return;
      message(context, berhasil);
      await _muat();
    } catch (e) {
      if (mounted) message(context, friendlyError(e));
    } finally {
      if (mounted) setState(() => _sibuk = false);
    }
  }

  void _pilihHari(DateTime hari) {
    setState(() => _tanggal = hari);
    _muat();
  }

  Future<void> _tambah() async {
    final kosong = sesiKosongBerikutnya(_slots);
    if (_slots.length >= maksSesiPerHari || kosong == null) {
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Batas Maksimal Tercapai'),
          content: Text(
            'Maksimal $maksSesiPerHari sesi konsultasi per hari untuk menjaga '
            'kualitas layanan gizi mahasiswa. Nonaktifkan atau hapus salah '
            'satu sesi jika ingin menyesuaikan jadwal.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Mengerti'),
            ),
          ],
        ),
      );
      return;
    }
    final pilihan = await showModalBottomSheet<(int, String)>(
      context: context,
      isScrollControlled: true,
      builder: (context) => _FormSesi(slots: _slots),
    );
    if (pilihan == null) return;
    await _jalankan(
      () => _repo.tambahSlot(
        tanggal: _tanggal,
        sesi: pilihan.$1,
        platform: pilihan.$2,
      ),
      'Sesi ${pilihan.$1} ditambahkan.',
    );
  }

  Future<void> _ubahPlatform(ExpertSlot slot) async {
    final platform = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text('Platform Sesi ${slot.sesi}'),
        children: [
          for (final e in platformJadwal.entries)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, e.key),
              child: Text(
                e.value,
                style: bodyText.copyWith(
                  fontWeight: e.key == slot.platform ? FontWeight.w700 : null,
                ),
              ),
            ),
        ],
      ),
    );
    if (platform == null || platform == slot.platform) return;
    await _jalankan(
      () => _repo.ubahSlot(slot.id, platform: platform),
      'Platform Sesi ${slot.sesi} diubah.',
    );
  }

  Future<void> _hapus(ExpertSlot slot) async {
    final yakin = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Hapus Sesi ${slot.sesi}?'),
        content: const Text('Sesi ini tidak akan tampil lagi bagi mahasiswa.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Ya, hapus'),
          ),
        ],
      ),
    );
    if (yakin != true) return;
    await _jalankan(() => _repo.hapusSlot(slot.id), 'Sesi ${slot.sesi} dihapus.');
  }

  @override
  Widget build(BuildContext context) => AuthTheme(
    builder: (context) => Scaffold(
      appBar: ExpertDirectoryHeader(
        repository: _expert,
        title: 'Kelola jadwal',
        onProfile: () => bukaTabAhliGizi(context, 3, dari: 1),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 672),
          child: _isi(),
        ),
      ),
      bottomNavigationBar: ExpertDirectoryNavigation(
        selected: 1,
        onSelected: (i) => bukaTabAhliGizi(context, i, dari: 1),
      ),
    ),
  );

  Widget _isi() => ListView(
    padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
    children: [
      Text('Pilih hari', style: titleText),
      const SizedBox(height: 12),
      SizedBox(
        height: 72,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: _hari.length,
          separatorBuilder: (_, _) => const SizedBox(width: 8),
          itemBuilder: (_, i) => _ChipHari(
            hari: _hari[i],
            dipilih: _hari[i] == _tanggal,
            onTap: () => _pilihHari(_hari[i]),
          ),
        ),
      ),
      const SizedBox(height: 12),
      designPill(
        'Maksimal $maksSesiPerHari sesi per hari · Durasi 45 menit/sesi',
        background: mintLight,
        color: teal,
      ),
      const SizedBox(height: 20),
      Row(
        children: [
          Expanded(child: Text('Slot sesi hari ini', style: titleText)),
          Text('${_slots.length}/$maksSesiPerHari slot', style: captionText),
        ],
      ),
      const SizedBox(height: 12),
      if (_loading)
        const Padding(
          padding: EdgeInsets.all(32),
          child: Center(child: CircularProgressIndicator()),
        )
      else if (_error != null)
        Column(
          children: [
            Text(_error!, style: captionText, textAlign: TextAlign.center),
            TextButton(onPressed: _muat, child: const Text('Coba lagi')),
          ],
        )
      else ...[
        if (_slots.isEmpty)
          DesignCard(
            border: true,
            child: Text(
              'Belum ada sesi di hari ini. Tambahkan sesi agar mahasiswa bisa reservasi.',
              style: captionText,
              textAlign: TextAlign.center,
            ),
          ),
        for (final s in _slots)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _KartuSlot(
              slot: s,
              sibuk: _sibuk,
              onAktif: (v) => _jalankan(
                () => _repo.ubahSlot(s.id, aktif: v),
                v ? 'Sesi ${s.sesi} diaktifkan.' : 'Sesi ${s.sesi} dinonaktifkan.',
              ),
              onPlatform: () => _ubahPlatform(s),
              onHapus: () => _hapus(s),
            ),
          ),
        const SizedBox(height: 4),
        DesignButton(
          label: _slots.length >= maksSesiPerHari ? 'Batas maksimal 3 sesi tercapai' : 'Tambah sesi',
          icon: const Icon(Icons.add_rounded, color: Colors.white, size: 20),
          onTap: _sibuk || _tanggal.isBefore(_hariIni) ? null : _tambah,
        ),
      ],
    ],
  );
}

class _ChipHari extends StatelessWidget {
  const _ChipHari({required this.hari, required this.dipilih, required this.onTap});
  final DateTime hari;
  final bool dipilih;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    const nama = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
    return Semantics(
      button: true,
      selected: dipilih,
      child: Material(
        color: dipilih ? forest : Colors.white,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Container(
            width: 64,
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: dipilih ? forest : dividerColor),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  nama[hari.weekday - 1],
                  style: captionText.copyWith(color: dipilih ? Colors.white : muted),
                ),
                Text(
                  '${hari.day}',
                  style: titleText.copyWith(color: dipilih ? Colors.white : ink),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _KartuSlot extends StatelessWidget {
  const _KartuSlot({
    required this.slot,
    required this.sibuk,
    required this.onAktif,
    required this.onPlatform,
    required this.onHapus,
  });
  final ExpertSlot slot;
  final bool sibuk;
  final ValueChanged<bool> onAktif;
  final VoidCallback onPlatform, onHapus;

  @override
  Widget build(BuildContext context) {
    final label = switch (slot.status) {
      'terisi' => 'Terisi (${slot.pemesan!.namaSingkat})',
      'nonaktif' => 'Nonaktif',
      _ => 'Tersedia',
    };
    return DesignCard(
      border: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text('Sesi ${slot.sesi}', style: titleText)),
              designPill(
                label,
                background: slot.status == 'tersedia' ? mintLight : subtle,
                color: slot.status == 'tersedia' ? teal : forest,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(rentangJam(slot.jamMulai, slot.jamSelesai), style: bodyText),
          Text('Platform: ${labelPlatform(slot.platform)}', style: captionText),
          const SizedBox(height: 10),
          if (slot.terkunci)
            Row(
              children: [
                const Icon(Icons.lock_outline_rounded, size: 18, color: muted),
                const SizedBox(width: 6),
                Text('Terkunci', style: captionText),
              ],
            )
          else
            Row(
              children: [
                Switch(
                  value: slot.aktif,
                  onChanged: sibuk ? null : onAktif,
                ),
                Text(slot.aktif ? 'Aktif' : 'Nonaktif', style: captionText),
                const Spacer(),
                IconButton(
                  tooltip: 'Ubah platform Sesi ${slot.sesi}',
                  onPressed: sibuk ? null : onPlatform,
                  icon: const Icon(Icons.videocam_outlined, color: forest),
                ),
                IconButton(
                  tooltip: 'Hapus Sesi ${slot.sesi}',
                  onPressed: sibuk ? null : onHapus,
                  icon: const Icon(Icons.delete_outline_rounded, color: NutriCareColors.error),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

/// Bottom sheet tambah sesi: pilih nomor sesi yang masih kosong + platform.
class _FormSesi extends StatefulWidget {
  const _FormSesi({required this.slots});
  final List<ExpertSlot> slots;
  @override
  State<_FormSesi> createState() => _FormSesiState();
}

class _FormSesiState extends State<_FormSesi> {
  late int _sesi = sesiKosongBerikutnya(widget.slots) ?? 1;
  String _platform = 'zoom';

  @override
  Widget build(BuildContext context) {
    final dipakai = widget.slots.map((s) => s.sesi).toSet();
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        20,
        20,
        20 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Tambah sesi', style: titleText),
          const SizedBox(height: 16),
          Text('Sesi', style: captionText),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              for (final e in jamSesiStandar.entries)
                ChoiceChip(
                  label: Text('Sesi ${e.key} · ${jamPendek(e.value.$1)}'),
                  selected: _sesi == e.key,
                  onSelected: dipakai.contains(e.key)
                      ? null
                      : (_) => setState(() => _sesi = e.key),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Text('Platform', style: captionText),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              for (final e in platformJadwal.entries)
                ChoiceChip(
                  label: Text(e.value),
                  selected: _platform == e.key,
                  onSelected: (_) => setState(() => _platform = e.key),
                ),
            ],
          ),
          const SizedBox(height: 20),
          DesignButton(
            label: 'Simpan sesi',
            onTap: () => Navigator.pop(context, (_sesi, _platform)),
          ),
        ],
      ),
    );
  }
}