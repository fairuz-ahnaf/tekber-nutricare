// Dibuat oleh Azizah Alhasna NRP 5026241186
import 'package:flutter/material.dart';

import '../../../core/design_tokens.dart';
import '../../../core/format.dart';
import '../models/catatan_makan.dart';

// Bottom sheet "Tambah Makanan" (Create) dan "Ubah porsi" (Update).
// Mengembalikan CatatanMakan baru/terubah, atau null kalau dibatalkan.
Future<CatatanMakan?> tampilkanFormCatatanMakan(
  BuildContext context, {
  required DateTime tanggal,
  String waktuMakan = 'sarapan',
  CatatanMakan? awal,
}) {
  return showModalBottomSheet<CatatanMakan>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: NutriCareColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(NutriCareRadius.sheet),
      ),
    ),
    builder: (_) => _FormCatatanMakan(
      tanggal: tanggal,
      waktuMakan: awal?.waktuMakan ?? waktuMakan,
      awal: awal,
    ),
  );
}

class _FormCatatanMakan extends StatefulWidget {
  final DateTime tanggal;
  final String waktuMakan;
  final CatatanMakan? awal;

  const _FormCatatanMakan({
    required this.tanggal,
    required this.waktuMakan,
    this.awal,
  });

  @override
  State<_FormCatatanMakan> createState() => _FormCatatanMakanState();
}

class _FormCatatanMakanState extends State<_FormCatatanMakan> {
  final _formKey = GlobalKey<FormState>();

  late final nama = TextEditingController(text: widget.awal?.namaMakanan);
  late final porsi = TextEditingController(
    text: formatDesimal(widget.awal?.porsi ?? 1, digit: 2),
  );
  late final keterangan = TextEditingController(
    text: widget.awal?.keteranganPorsi,
  );
  late final kalori = TextEditingController(text: _isi(widget.awal?.kalori));
  late final karbo = TextEditingController(text: _isi(widget.awal?.karboG));
  late final protein = TextEditingController(text: _isi(widget.awal?.proteinG));
  late final lemak = TextEditingController(text: _isi(widget.awal?.lemakG));

  late String waktuMakan = widget.waktuMakan;
  late TimeOfDay? jam = _jamAwal();

  bool get modeUbah => widget.awal != null;

  // Bukan input manual: nama & nutrisi dari NutriPlate/Scan, cukup ubah porsi.
  bool get dariSumberLain => modeUbah && widget.awal!.sumber != 'manual';

  static String _isi(double? nilai) =>
      nilai == null ? '' : formatDesimal(nilai);

  TimeOfDay? _jamAwal() {
    final teks = widget.awal?.jam;
    if (teks != null) {
      final bagian = teks.split(':');
      return TimeOfDay(
        hour: int.parse(bagian[0]),
        minute: int.parse(bagian[1]),
      );
    }
    return modeUbah ? null : TimeOfDay.now();
  }

  @override
  void initState() {
    super.initState();
    // Mode ubah: nutrisi ikut berubah sesuai porsi (nilai per 1 porsi x porsi).
    if (modeUbah) porsi.addListener(_hitungUlangPorsi);
  }

  void _hitungUlangPorsi() {
    final awal = widget.awal!;
    final baru = _angka(porsi.text);
    if (baru == null || baru <= 0 || awal.porsi <= 0) return;
    final faktor = baru / awal.porsi;
    kalori.text = formatDesimal(awal.kalori * faktor);
    karbo.text = formatDesimal(awal.karboG * faktor);
    protein.text = formatDesimal(awal.proteinG * faktor);
    lemak.text = formatDesimal(awal.lemakG * faktor);
  }

  @override
  void dispose() {
    for (final c in [nama, porsi, keterangan, kalori, karbo, protein, lemak]) {
      c.dispose();
    }
    super.dispose();
  }

  // "12,5" atau "12.5" -> 12.5
  static double? _angka(String teks) =>
      double.tryParse(teks.trim().replaceAll(',', '.'));

  String? _wajibAngka(String? teks, {bool bolehKosong = false}) {
    if ((teks ?? '').trim().isEmpty) return bolehKosong ? null : 'Wajib diisi';
    final nilai = _angka(teks!);
    if (nilai == null) return 'Masukkan angka';
    if (nilai < 0) return 'Tidak boleh negatif';
    return null;
  }

  Future<void> _pilihJam() async {
    final hasil = await showTimePicker(
      context: context,
      initialTime: jam ?? TimeOfDay.now(),
    );
    if (hasil != null) setState(() => jam = hasil);
  }

  void _simpan() {
    if (!_formKey.currentState!.validate()) return;
    final jamTeks = jam == null
        ? null
        : '${jam!.hour.toString().padLeft(2, '0')}:'
              '${jam!.minute.toString().padLeft(2, '0')}';
    final ket = keterangan.text.trim();

    final hasil = CatatanMakan(
      id: widget.awal?.id,
      tanggal: widget.awal?.tanggal ?? widget.tanggal,
      jam: jamTeks,
      waktuMakan: waktuMakan,
      sumber: widget.awal?.sumber ?? 'manual',
      menuId: widget.awal?.menuId,
      namaMakanan: nama.text.trim(),
      porsi: _angka(porsi.text)!,
      keteranganPorsi: ket.isEmpty ? null : ket,
      kalori: _angka(kalori.text)!,
      karboG: _angka(karbo.text) ?? 0,
      proteinG: _angka(protein.text) ?? 0,
      lemakG: _angka(lemak.text) ?? 0,
      catatan: widget.awal?.catatan,
      namaStan: widget.awal?.namaStan,
      akurasiScan: widget.awal?.akurasiScan,
    );
    Navigator.pop(context, hasil);
  }

  @override
  Widget build(BuildContext context) {
    final bawah = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bawah),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          NutriCareSpacing.screenMargin,
          NutriCareSpacing.sm,
          NutriCareSpacing.screenMargin,
          NutriCareSpacing.xl,
        ),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: NutriCareColors.border,
                    borderRadius: BorderRadius.circular(NutriCareRadius.full),
                  ),
                ),
              ),
              const SizedBox(height: NutriCareSpacing.md),
              Text(
                modeUbah ? 'Ubah catatan makan' : 'Tambah makanan',
                style: NutriCareText.heading2,
              ),
              const SizedBox(height: NutriCareSpacing.md),
              TextFormField(
                key: const ValueKey('field-nama'),
                controller: nama,
                readOnly: dariSumberLain,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Nama makanan'),
                validator: (v) =>
                    (v ?? '').trim().isEmpty ? 'Nama makanan wajib diisi' : null,
              ),
              const SizedBox(height: NutriCareSpacing.md),
              const Text('Waktu makan', style: NutriCareText.label),
              const SizedBox(height: NutriCareSpacing.xs),
              Wrap(
                spacing: NutriCareSpacing.xs,
                runSpacing: NutriCareSpacing.xs,
                children: [
                  for (final w in urutanWaktuMakan)
                    ChoiceChip(
                      key: ValueKey('waktu-$w'),
                      label: Text(waktuMakanLabel[w]!),
                      selected: waktuMakan == w,
                      showCheckmark: false,
                      selectedColor: NutriCareColors.forest,
                      labelStyle: NutriCareText.caption.copyWith(
                        color: waktuMakan == w
                            ? NutriCareColors.textOnBrand
                            : NutriCareColors.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                      onSelected: (_) => setState(() => waktuMakan = w),
                    ),
                ],
              ),
              const SizedBox(height: NutriCareSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      key: const ValueKey('field-porsi'),
                      controller: porsi,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(labelText: 'Porsi'),
                      validator: (v) {
                        final pesan = _wajibAngka(v);
                        if (pesan != null) return pesan;
                        return _angka(v!)! <= 0 ? 'Harus lebih dari 0' : null;
                      },
                    ),
                  ),
                  const SizedBox(width: NutriCareSpacing.sm),
                  Expanded(
                    child: OutlinedButton.icon(
                      key: const ValueKey('field-jam'),
                      onPressed: _pilihJam,
                      icon: const Icon(Icons.schedule_rounded, size: 18),
                      label: Text(
                        jam == null
                            ? 'Pilih jam'
                            : '${jam!.hour.toString().padLeft(2, '0')}.'
                                  '${jam!.minute.toString().padLeft(2, '0')}',
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: NutriCareSpacing.md),
              TextFormField(
                controller: keterangan,
                decoration: const InputDecoration(
                  labelText: 'Keterangan porsi (opsional)',
                  hintText: 'contoh: 1 mangkuk, 1 gelas (250 ml)',
                ),
              ),
              const SizedBox(height: NutriCareSpacing.md),
              TextFormField(
                key: const ValueKey('field-kalori'),
                controller: kalori,
                readOnly: dariSumberLain,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Kalori',
                  suffixText: 'kkal',
                ),
                validator: _wajibAngka,
              ),
              const SizedBox(height: NutriCareSpacing.md),
              Row(
                children: [
                  for (final (label, ctrl) in [
                    ('Karbo', karbo),
                    ('Protein', protein),
                    ('Lemak', lemak),
                  ]) ...[
                    Expanded(
                      child: TextFormField(
                        controller: ctrl,
                        readOnly: dariSumberLain,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: InputDecoration(
                          labelText: label,
                          suffixText: 'g',
                        ),
                        validator: (v) => _wajibAngka(v, bolehKosong: true),
                      ),
                    ),
                    if (label != 'Lemak')
                      const SizedBox(width: NutriCareSpacing.xs),
                  ],
                ],
              ),
              if (dariSumberLain) ...[
                const SizedBox(height: NutriCareSpacing.xs),
                Text(
                  'Nilai gizi dari ${widget.awal!.labelSumber} ikut berubah '
                  'sesuai porsi.',
                  style: NutriCareText.caption.copyWith(
                    color: NutriCareColors.textSecondary,
                  ),
                ),
              ],
              const SizedBox(height: NutriCareSpacing.xl),
              FilledButton(
                key: const ValueKey('simpan-catatan'),
                onPressed: _simpan,
                style: FilledButton.styleFrom(
                  backgroundColor: NutriCareColors.forest,
                  minimumSize: const Size.fromHeight(52),
                  shape: const StadiumBorder(),
                ),
                child: Text(
                  modeUbah ? 'Simpan perubahan' : 'Simpan ke Nutri Track',
                  style: NutriCareText.button.copyWith(
                    color: NutriCareColors.textOnBrand,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
