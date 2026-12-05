import 'package:flutter/material.dart';

import '../../../core/design_tokens.dart';
import '../../../core/format.dart';
import '../../../core/widgets/app_states.dart';
import '../data/consultation_repository.dart';
import '../models/consultation_models.dart';

// Pemilih tanggal + sesi. Dipakai panel booking Dokter dan sheet reschedule
// (K7: memakai pemilih slot yang sama).
class SlotPicker extends StatefulWidget {
  final ConsultationRepository repository;
  final AhliGizi ahliGizi;
  final ValueChanged<JadwalSlot?> onSlotDipilih;
  final int? jadwalIdDikecualikan; // slot lama saat reschedule

  const SlotPicker({
    super.key,
    required this.repository,
    required this.ahliGizi,
    required this.onSlotDipilih,
    this.jadwalIdDikecualikan,
  });

  @override
  State<SlotPicker> createState() => _SlotPickerState();
}

class _SlotPickerState extends State<SlotPicker> {
  late DateTime _tanggal;
  late final List<DateTime> _tanggalPilihan;
  List<JadwalSlot> _slots = [];
  bool _loading = true;
  String? _error;
  int? _terpilihId;

  @override
  void initState() {
    super.initState();
    final hariIni = DateTime.now();
    _tanggalPilihan = List.generate(
      3,
      (i) => DateTime(hariIni.year, hariIni.month, hariIni.day + i),
    );
    _tanggal = _tanggalPilihan.first;
    _muat();
  }

  Future<void> _muat() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final hasil = await widget.repository.ambilJadwal(
        widget.ahliGizi.id,
        _tanggal,
      );
      setState(() {
        _slots = hasil;
        _loading = false;
      });
      // Slot yang dipilih bisa berubah status setelah muat ulang.
      final terpilih = _slots.where((s) => s.id == _terpilihId).firstOrNull;
      if (terpilih == null || !terpilih.bisaDipesan) {
        _terpilihId = null;
        widget.onSlotDipilih(null);
      }
    } catch (e) {
      setState(() {
        _error = 'Gagal memuat jadwal: $e';
        _loading = false;
      });
    }
  }

  Future<void> muatUlang() => _muat();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Tanggal konsultasi:', style: NutriCareText.caption),
        const SizedBox(height: NutriCareSpacing.xs),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final tanggal in _tanggalPilihan)
                Padding(
                  padding: const EdgeInsets.only(right: NutriCareSpacing.xs),
                  child: ChoiceChip(
                    label: Text(formatTanggalSingkat(tanggal)),
                    selected: _tanggal == tanggal,
                    onSelected: (_) => setState(() {
                      _tanggal = tanggal;
                      _terpilihId = null;
                      widget.onSlotDipilih(null);
                      _muat();
                    }),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: NutriCareSpacing.md),
        Text(
          'Pilihan Sesi (Maksimal 3 Sesi/Hari):',
          style: NutriCareText.caption.copyWith(
            color: NutriCareColors.textSecondary,
          ),
        ),
        const SizedBox(height: NutriCareSpacing.xs),
        if (_loading)
          const LoadingState(pesan: 'Memuat jadwal...')
        else if (_error != null)
          ErrorState(pesan: _error!, onRetry: _muat)
        else if (_slots.isEmpty)
          const EmptyState(
            ikon: Icons.event_busy_rounded,
            judul: 'Tidak ada slot di tanggal ini',
            pesan: 'Coba pilih tanggal lain.',
          )
        else
          for (final slot in _slots)
            _BarisSesi(
              slot: slot,
              terpilih: _terpilihId == slot.id,
              dinonaktifkan: slot.id == widget.jadwalIdDikecualikan,
              onTap: slot.bisaDipesan && slot.id != widget.jadwalIdDikecualikan
                  ? () {
                      setState(() => _terpilihId = slot.id);
                      widget.onSlotDipilih(slot);
                    }
                  : null,
            ),
      ],
    );
  }
}

class _BarisSesi extends StatelessWidget {
  final JadwalSlot slot;
  final bool terpilih;
  final bool dinonaktifkan;
  final VoidCallback? onTap;

  const _BarisSesi({
    required this.slot,
    required this.terpilih,
    required this.dinonaktifkan,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final aktif = onTap != null;
    final statusLabel = switch (slot.status) {
      StatusSlot.terisi => 'Penuh',
      StatusSlot.lewat => 'Lewat',
      StatusSlot.nonaktif => 'Nonaktif',
      StatusSlot.tersedia => terpilih ? 'Aktif' : 'Tersedia',
    };
    final subtitle = switch (slot.status) {
      StatusSlot.terisi => 'Penuh / Terisi oleh mahasiswa lain',
      StatusSlot.lewat => 'Waktu sesi sudah lewat',
      StatusSlot.nonaktif => 'Slot dinonaktifkan ahli gizi',
      StatusSlot.tersedia => slot.sesi == 1
          ? 'Tersedia untuk Mahasiswa ITS'
          : slot.labelPlatform,
    };

    return Padding(
      padding: const EdgeInsets.only(bottom: NutriCareSpacing.xs),
      child: Semantics(
        button: true,
        enabled: aktif,
        label: '${slot.labelSesi}, $statusLabel',
        child: Material(
          color: terpilih
              ? NutriCareColors.successBg
              : NutriCareColors.surfaceSubtle,
          borderRadius: BorderRadius.circular(NutriCareRadius.input),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(NutriCareRadius.input),
            child: Opacity(
              opacity: aktif || terpilih ? 1 : 0.6,
              child: Padding(
                padding: const EdgeInsets.all(NutriCareSpacing.sm),
                child: Row(
                  children: [
                    Icon(
                      terpilih
                          ? Icons.check_circle_outline_rounded
                          : Icons.radio_button_unchecked_rounded,
                      color: aktif || terpilih
                          ? NutriCareColors.forest
                          : NutriCareColors.disabledText,
                    ),
                    const SizedBox(width: NutriCareSpacing.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            slot.labelSesi,
                            style: NutriCareText.button.copyWith(
                              color: aktif || terpilih
                                  ? NutriCareColors.textPrimary
                                  : NutriCareColors.textTertiary,
                            ),
                          ),
                          Text(
                            subtitle,
                            style: NutriCareText.caption.copyWith(
                              color: slot.status == StatusSlot.terisi
                                  ? NutriCareColors.error
                                  : NutriCareColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: NutriCareSpacing.sm,
                        vertical: NutriCareSpacing.xxs,
                      ),
                      decoration: BoxDecoration(
                        color: terpilih
                            ? NutriCareColors.leaf
                            : NutriCareColors.disabledBg,
                        borderRadius: BorderRadius.circular(
                          NutriCareRadius.full,
                        ),
                      ),
                      child: Text(
                        statusLabel,
                        style: NutriCareText.caption.copyWith(
                          color: terpilih
                              ? NutriCareColors.textOnBrand
                              : NutriCareColors.textSecondary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
