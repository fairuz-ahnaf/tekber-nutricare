// Dibuat oleh Muhammad Fairuz Ahnaf (NRP 5026241169)
//
// Homepage Ahli Gizi - desain 07-home.html. CRUD: Read (sesi hari ini &
// permintaan reservasi), Update (terima / tolak / reschedule permintaan).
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
import '../models/expert_models.dart';
import '../models/expert_schedule_models.dart';
import '../widgets/expert_tab_navigation.dart';
import '../widgets/expert_ui.dart';
import '../widgets/patient_directory.dart';
import 'consultation_room_page.dart';
import 'patient_detail_page.dart';

class ExpertHomePage extends StatefulWidget {
  const ExpertHomePage({
    super.key,
    this.repository,
    this.scheduleRepository,
    this.sekarang,
  });

  /// Repository pasien (untuk "Lihat detail" / "Masuk ruang sesi").
  final ExpertRepository? repository;
  final ExpertScheduleRepository? scheduleRepository;

  /// Waktu "sekarang" (diisi tes supaya hasil tetap).
  final DateTime? sekarang;

  @override
  State<ExpertHomePage> createState() => _ExpertHomePageState();
}

class _ExpertHomePageState extends State<ExpertHomePage> {
  late final ExpertRepository _expert =
      widget.repository ??
      (AppConfig.useSupabase
          ? SupabaseExpertRepository(supabase)
          : MemoryExpertRepository());
  late final ExpertScheduleRepository _jadwal =
      widget.scheduleRepository ?? buatExpertScheduleRepository();
  bool _sibuk = false;

  DateTime get _now => widget.sekarang ?? DateTime.now();

  Future<void> _proses(
    Future<void> Function() aksi,
    String pesanBerhasil,
    VoidCallback reload,
  ) async {
    if (_sibuk) return;
    setState(() => _sibuk = true);
    try {
      await aksi();
      if (!mounted) return;
      message(context, pesanBerhasil);
      reload();
    } catch (e) {
      if (mounted) message(context, friendlyError(e));
    } finally {
      if (mounted) setState(() => _sibuk = false);
    }
  }

  /// Dialog alasan (opsional). Mengembalikan null bila dibatalkan.
  Future<String?> _tanyaAlasan(String judul, String tombol) {
    final controller = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(judul),
        content: TextField(
          controller: controller,
          maxLines: 3,
          decoration: const InputDecoration(
            hintText: 'Alasan untuk mahasiswa (opsional)',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: Text(tombol),
          ),
        ],
      ),
    );
  }

  Future<void> _terima(ExpertSessionItem i, VoidCallback reload) => _proses(
    () => _jadwal.terima(i.reservasiId),
    'Reservasi ${i.nama} diterima.',
    reload,
  );

  Future<void> _tolak(ExpertSessionItem i, VoidCallback reload) async {
    final alasan = await _tanyaAlasan('Tolak reservasi ${i.nama}?', 'Tolak');
    if (alasan == null || !mounted) return;
    await _proses(
      () => _jadwal.tolak(i.reservasiId, alasan: alasan),
      'Reservasi ${i.nama} ditolak.',
      reload,
    );
  }

  Future<void> _reschedule(ExpertSessionItem i, VoidCallback reload) async {
    final alasan = await _tanyaAlasan(
      'Minta ${i.nama} memilih jadwal baru?',
      'Kirim',
    );
    if (alasan == null || !mounted) return;
    await _proses(
      () => _jadwal.mintaReschedule(i.reservasiId, alasan: alasan),
      'Permintaan reschedule dikirim ke ${i.nama}.',
      reload,
    );
  }

  Future<ExpertPatient?> _cariPasien(ExpertSessionItem i) async {
    final semua = await _expert.patients();
    for (final p in semua) {
      if (p.id == i.studentId) return p;
    }
    return null;
  }

  Future<void> _lihatDetail(ExpertSessionItem i) async {
    try {
      final pasien = await _cariPasien(i);
      if (!mounted) return;
      if (pasien == null) {
        message(context, 'Data pasien belum tersedia.');
        return;
      }
      await Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) => PatientDetailPage(repository: _expert, patient: pasien),
        ),
      );
    } catch (e) {
      if (mounted) message(context, friendlyError(e));
    }
  }

  Future<void> _masukRuang(ExpertSessionItem i) async {
    try {
      final pasien = await _cariPasien(i);
      if (pasien == null) {
        if (mounted) message(context, 'Data pasien belum tersedia.');
        return;
      }
      final detail = await _expert.detail(pasien, _now);
      if (!mounted) return;
      final sesi = pasien.sessions.firstWhere(
        (s) => s['id'] == i.reservasiId,
        orElse: () => pasien.latest,
      );
      await Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) => ConsultationRoomPage(
            repository: _expert,
            detail: detail,
            session: sesi,
          ),
        ),
      );
    } catch (e) {
      if (mounted) message(context, friendlyError(e));
    }
  }

  @override
  Widget build(BuildContext context) => AuthTheme(
    builder: (context) => Scaffold(
      appBar: ExpertDirectoryHeader(
        repository: _expert,
        title: 'Home',
        onProfile: () => bukaTabAhliGizi(context, 3, dari: 0),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 672),
          child: ExpertLoad<ExpertHomeData>(
            load: () => _jadwal.home(_now),
            builder: _isi,
          ),
        ),
      ),
      bottomNavigationBar: ExpertDirectoryNavigation(
        selected: 0,
        onSelected: (i) => bukaTabAhliGizi(context, i, dari: 0),
      ),
    ),
  );

  Widget _isi(ExpertHomeData data, VoidCallback reload) => RefreshIndicator(
    onRefresh: () async => reload(),
    child: ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      children: [
        Text(
          '${sapaanWaktu(_now)}, ${namaSapaan(data.namaLengkap)}',
          style: titleText.copyWith(fontSize: 22, height: 30 / 22),
        ),
        if (data.subJudul.isNotEmpty) ...[
          const SizedBox(height: 2),
          Text(data.subJudul, style: captionText),
        ],
        const SizedBox(height: 20),
        Text('Ringkasan hari ini', style: titleText),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: _Statistik(angka: data.hariIni.length, label: 'Sesi hari ini')),
            const SizedBox(width: 12),
            Expanded(child: _Statistik(angka: data.permintaan.length, label: 'Permintaan baru')),
          ],
        ),
        const SizedBox(height: 24),
        Row(
          children: [
            Expanded(child: Text('Jadwal konsultasi hari ini', style: titleText)),
            Text(displayDate(kunciTanggal(_now), year: false), style: captionText),
          ],
        ),
        const SizedBox(height: 12),
        if (data.hariIni.isEmpty)
          const _Kosong(pesan: 'Belum ada sesi konsultasi hari ini.')
        else
          for (final i in data.hariIni)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _KartuSesi(
                item: i,
                onMasuk: () => _masukRuang(i),
                onDetail: () => _lihatDetail(i),
              ),
            ),
        const SizedBox(height: 12),
        Text('Permintaan reservasi masuk', style: titleText),
        const SizedBox(height: 12),
        if (data.permintaan.isEmpty)
          const _Kosong(pesan: 'Tidak ada permintaan reservasi baru.')
        else
          for (final i in data.permintaan)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _KartuPermintaan(
                item: i,
                sekarang: _now,
                sibuk: _sibuk,
                onTerima: () => _terima(i, reload),
                onReschedule: () => _reschedule(i, reload),
                onTolak: () => _tolak(i, reload),
              ),
            ),
      ],
    ),
  );
}

class _Statistik extends StatelessWidget {
  const _Statistik({required this.angka, required this.label});
  final int angka;
  final String label;
  @override
  Widget build(BuildContext context) => DesignCard(
    border: true,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('$angka', style: titleText.copyWith(fontSize: 28, height: 36 / 28, color: forest)),
        Text(label, style: captionText),
      ],
    ),
  );
}

class _Kosong extends StatelessWidget {
  const _Kosong({required this.pesan});
  final String pesan;
  @override
  Widget build(BuildContext context) => DesignCard(
    border: true,
    child: Text(pesan, style: captionText, textAlign: TextAlign.center),
  );
}

class _KartuSesi extends StatelessWidget {
  const _KartuSesi({required this.item, required this.onMasuk, required this.onDetail});
  final ExpertSessionItem item;
  final VoidCallback onMasuk, onDetail;
  @override
  Widget build(BuildContext context) {
    final bisaMasuk = item.status == 'terkonfirmasi';
    return DesignCard(
      border: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.schedule_rounded, size: 18, color: forest),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  rentangJam(item.jamMulai, item.jamSelesai),
                  style: captionText.copyWith(color: forest, fontWeight: FontWeight.w700),
                ),
              ),
              designPill(item.status == 'selesai' ? 'Selesai' : 'Terkonfirmasi'),
            ],
          ),
          const SizedBox(height: 10),
          Text(item.nama, style: titleText),
          if (item.prodi.isNotEmpty) Text(item.prodi, style: captionText),
          if (item.topik != null && item.topik!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: designPill(item.topik!, background: mintLight, color: teal),
            ),
          ],
          const SizedBox(height: 14),
          DesignButton(
            label: bisaMasuk ? 'Masuk ruang sesi' : 'Lihat detail',
            outlined: !bisaMasuk,
            height: 44,
            onTap: bisaMasuk ? onMasuk : onDetail,
          ),
        ],
      ),
    );
  }
}

class _KartuPermintaan extends StatelessWidget {
  const _KartuPermintaan({
    required this.item,
    required this.sekarang,
    required this.sibuk,
    required this.onTerima,
    required this.onReschedule,
    required this.onTolak,
  });
  final ExpertSessionItem item;
  final DateTime sekarang;
  final bool sibuk;
  final VoidCallback onTerima, onReschedule, onTolak;
  @override
  Widget build(BuildContext context) => DesignCard(
    border: true,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(item.nama, style: titleText),
        if (item.prodi.isNotEmpty) Text(item.prodi, style: captionText),
        const SizedBox(height: 6),
        Text(
          labelHariSesi(item.tanggal, item.sesi, item.jamMulai, sekarang),
          style: captionText.copyWith(color: forest, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: DesignButton(label: 'Terima', height: 44, onTap: sibuk ? null : onTerima),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: DesignButton(
                label: 'Reschedule',
                outlined: true,
                height: 44,
                onTap: sibuk ? null : onReschedule,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: DesignButton(
                label: 'Tolak',
                outlined: true,
                height: 44,
                color: NutriCareColors.error,
                textColor: NutriCareColors.error,
                onTap: sibuk ? null : onTolak,
              ),
            ),
          ],
        ),
      ],
    ),
  );
}