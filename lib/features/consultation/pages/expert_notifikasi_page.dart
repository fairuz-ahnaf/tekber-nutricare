// Dibuat oleh Muhammad Fairuz Ahnaf (NRP 5026241169)
//
// Notifikasi Ahli Gizi - desain 08-notifikasi.html. CRUD: Read (daftar, filter
// Semua / Reservasi / Pengingat), Update (tandai dibaca / tandai semua dibaca).
// Memakai NotifikasiRepository milik fitur Notifikasi (RLS: user_id = auth.uid()).
import 'package:flutter/material.dart';

import '../../notifikasi/data/notifikasi_repository.dart';
import '../../notifikasi/models/notifikasi.dart';
import '../data/expert_schedule_providers.dart';
import '../widgets/expert_ui.dart';

class ExpertNotifikasiPage extends StatefulWidget {
  const ExpertNotifikasiPage({super.key, this.repository, this.sekarang});

  final NotifikasiRepository? repository;
  final DateTime? sekarang;

  @override
  State<ExpertNotifikasiPage> createState() => _ExpertNotifikasiPageState();
}

class _ExpertNotifikasiPageState extends State<ExpertNotifikasiPage> {
  late final NotifikasiRepository _repo =
      widget.repository ?? buatNotifikasiAhliRepository();
  List<Notifikasi> _data = [];
  KategoriNotifikasi _filter = KategoriNotifikasi.semua;
  bool _loading = true;
  String? _error;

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
      final hasil = await _repo.ambilNotifikasi();
      if (!mounted) return;
      setState(() {
        _data = hasil;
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

  Future<void> _baca(Notifikasi n) async {
    if (n.isRead) return;
    try {
      await _repo.tandaiDibaca(n.id);
      if (!mounted) return;
      setState(() {
        final i = _data.indexWhere((x) => x.id == n.id);
        if (i >= 0) _data[i] = n.tandaiDibaca();
      });
    } catch (e) {
      if (mounted) message(context, friendlyError(e));
    }
  }

  Future<void> _bacaSemua() async {
    try {
      await _repo.tandaiSemuaDibaca();
      if (!mounted) return;
      setState(() => _data = [for (final n in _data) n.tandaiDibaca()]);
      message(context, 'Semua notifikasi ditandai dibaca.');
    } catch (e) {
      if (mounted) message(context, friendlyError(e));
    }
  }

  IconData _ikon(String jenis) => switch (jenis) {
    'reservasi_baru' => Icons.event_available_outlined,
    'pengingat_sesi' => Icons.alarm_rounded,
    'reschedule' => Icons.event_repeat_rounded,
    'resume_terbit' => Icons.description_outlined,
    _ => Icons.notifications_none_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final tampil = [for (final n in _data) if (n.cocokDengan(_filter)) n];
    final belumDibaca = _data.any((n) => !n.isRead);
    return ExpertScaffold(
      title: 'Notifikasi',
      trailing: TextButton(
        onPressed: belumDibaca ? _bacaSemua : null,
        child: const Text('Tandai semua dibaca'),
      ),
      child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            Wrap(
              spacing: 8,
              children: [
                for (final (k, label) in const [
                  (KategoriNotifikasi.semua, 'Semua'),
                  (KategoriNotifikasi.konsultasi, 'Reservasi'),
                  (KategoriNotifikasi.pengingat, 'Pengingat'),
                ])
                  ChoiceChip(
                    label: Text(label),
                    selected: _filter == k,
                    onSelected: (_) => setState(() => _filter = k),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            if (_loading)
              const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_error != null)
              Column(
                children: [
                  Text(_error!, style: captionText),
                  TextButton(onPressed: _muat, child: const Text('Coba lagi')),
                ],
              )
            else if (tampil.isEmpty)
              DesignCard(
                border: true,
                child: Text(
                  'Belum ada notifikasi.',
                  style: captionText,
                  textAlign: TextAlign.center,
                ),
              )
            else
              for (final n in tampil)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(24),
                    onTap: () => _baca(n),
                    child: DesignCard(
                      border: true,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(_ikon(n.jenis), color: forest),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(child: Text(n.judul, style: titleText)),
                                    if (!n.isRead)
                                      Container(
                                        key: const ValueKey('titik-belum-dibaca'),
                                        width: 8,
                                        height: 8,
                                        decoration: const BoxDecoration(
                                          color: forest,
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(n.pesan, style: bodyText),
                                const SizedBox(height: 6),
                                Text(
                                  formatWaktuNotifikasi(n.createdAt, sekarang: widget.sekarang),
                                  style: captionText,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
          ],
        ),
    );
  }
}