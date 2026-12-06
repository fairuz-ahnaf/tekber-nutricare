// Dibuat oleh Muhammad Fairuz Ahnaf (NRP 5026241169)
//
// Formulir tambah / ubah menu NutriPlate. Dipakai KelolaMenuPage.
// Mengembalikan true lewat Navigator.pop bila data berhasil disimpan.
import 'package:flutter/material.dart';

import '../../../core/design_tokens.dart';
import '../../../core/widgets/app_states.dart';
import '../../../core/widgets/nutricare_ui.dart';
import '../data/menu_validators.dart';
import '../data/nutriplate_repository.dart';
import '../models/menu.dart';
import '../models/menu_form.dart';

class FormMenuPage extends StatefulWidget {
  final NutriPlateRepository repository;

  /// null = mode tambah, terisi = mode ubah.
  final Menu? menu;

  const FormMenuPage({super.key, required this.repository, this.menu});

  @override
  State<FormMenuPage> createState() => _FormMenuPageState();
}

class _FormMenuPageState extends State<FormMenuPage> {
  final _kunci = GlobalKey<FormState>();

  final _nama = TextEditingController();
  final _deskripsi = TextEditingController();
  final _harga = TextEditingController();
  final _porsi = TextEditingController();
  final _kalori = TextEditingController();
  final _karbo = TextEditingController();
  final _protein = TextEditingController();
  final _lemak = TextEditingController();
  final _serat = TextEditingController();
  final _komposisi = TextEditingController();
  final _sumberGizi = TextEditingController();

  // alergenId -> controller keterangan (hanya alergen yang dicentang).
  final Map<int, TextEditingController> _alergenTerpilih = {};
  final List<TextEditingController> _opsiPesan = [];

  List<Stan> _daftarStan = [];
  List<AlergenOption> _daftarAlergen = [];
  int? _stanId;
  String _kategori = 'semua';

  bool _loading = true;
  bool _menyimpan = false;
  String? _error;
  String? _errorStan; // pesan validasi pilihan stan

  bool get _modeUbah => widget.menu != null;
  NutriPlateRepository get _repo => widget.repository;

  @override
  void initState() {
    super.initState();
    _isiAwal();
    _muatPilihan();
  }

  @override
  void dispose() {
    for (final c in [
      _nama,
      _deskripsi,
      _harga,
      _porsi,
      _kalori,
      _karbo,
      _protein,
      _lemak,
      _serat,
      _komposisi,
      _sumberGizi,
      ..._alergenTerpilih.values,
      ..._opsiPesan,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  String _angka(num? n) {
    if (n == null) return '';
    return n == n.roundToDouble()
        ? n.round().toString()
        : n.toString().replaceAll('.', ',');
  }

  void _isiAwal() {
    final menu = widget.menu;
    if (menu == null) {
      _porsi.text = 'Porsi normal';
      _sumberGizi.text = 'TKPI';
      return;
    }
    final form = MenuForm.dariMenu(menu);
    _stanId = form.stanId;
    _kategori = form.kategori;
    _nama.text = form.nama;
    _deskripsi.text = form.deskripsi;
    _harga.text = form.harga.toString();
    _porsi.text = form.porsi;
    _kalori.text = _angka(form.kalori);
    _karbo.text = _angka(form.karboG);
    _protein.text = _angka(form.proteinG);
    _lemak.text = _angka(form.lemakG);
    _serat.text = _angka(form.seratG);
    _komposisi.text = form.komposisi.join('\n');
    _sumberGizi.text = form.sumberGizi;
    for (final a in form.alergen) {
      _alergenTerpilih[a.alergenId] = TextEditingController(
        text: a.keterangan,
      );
    }
    for (final label in form.opsiPesan) {
      _opsiPesan.add(TextEditingController(text: label));
    }
  }

  Future<void> _muatPilihan() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final hasil = await Future.wait([_repo.ambilStan(), _repo.ambilAlergen()]);
      if (!mounted) return;
      setState(() {
        _daftarStan = hasil[0] as List<Stan>;
        _daftarAlergen = hasil[1] as List<AlergenOption>;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Gagal memuat pilihan stan & alergen: $e';
        _loading = false;
      });
    }
  }

  MenuForm _susunForm() => MenuForm(
    stanId: _stanId!,
    nama: _nama.text.trim(),
    deskripsi: _deskripsi.text.trim(),
    kategori: _kategori,
    harga: int.parse(_harga.text.trim()),
    porsi: _porsi.text.trim(),
    kalori: parseAngka(_kalori.text)!,
    karboG: parseAngka(_karbo.text) ?? 0,
    proteinG: parseAngka(_protein.text) ?? 0,
    lemakG: parseAngka(_lemak.text) ?? 0,
    seratG: parseAngka(_serat.text),
    komposisi: pecahKomposisi(_komposisi.text),
    sumberGizi: _sumberGizi.text.trim(),
    alergen: [
      for (final e in _alergenTerpilih.entries)
        MenuAlergenForm(alergenId: e.key, keterangan: e.value.text.trim()),
    ],
    opsiPesan: [
      for (final c in _opsiPesan)
        if (c.text.trim().isNotEmpty) c.text.trim(),
    ],
  );

  Future<void> _simpan() async {
    setState(() => _errorStan = _stanId == null ? 'Pilih stan penjual' : null);
    final valid = _kunci.currentState!.validate();
    if (!valid || _stanId == null) return;

    setState(() => _menyimpan = true);
    try {
      final form = _susunForm();
      if (_modeUbah) {
        await _repo.ubahMenu(widget.menu!.id, form);
      } else {
        await _repo.buatMenu(form);
      }
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _menyimpan = false);
      tampilkanSnackBar(context, 'Gagal menyimpan menu: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: NutriCareAppBar(title: _modeUbah ? 'Ubah Menu' : 'Tambah Menu'),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_loading) return const LoadingState(pesan: 'Menyiapkan formulir...');
    if (_error != null) return ErrorState(pesan: _error!, onRetry: _muatPilihan);

    return Form(
      key: _kunci,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          NutriCareSpacing.screenMargin,
          0,
          NutriCareSpacing.screenMargin,
          NutriCareSpacing.xxl,
        ),
        children: [
          _judulBagian('Informasi menu'),
          _bagianStan(),
          _kolom(
            _nama,
            'Nama menu',
            validator: validasiNamaMenu,
            maxLength: 100,
          ),
          _kolom(_deskripsi, 'Deskripsi (opsional)', baris: 3),
          _bagianKategori(),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _kolom(
                  _harga,
                  'Harga (Rp)',
                  angka: true,
                  validator: validasiHarga,
                ),
              ),
              const SizedBox(width: NutriCareSpacing.sm),
              Expanded(child: _kolom(_porsi, 'Porsi')),
            ],
          ),
          _judulBagian('Nilai gizi per porsi'),
          _kolom(
            _kalori,
            'Kalori (kkal)',
            angka: true,
            validator: validasiKalori,
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _kolom(
                  _karbo,
                  'Karbo (g)',
                  angka: true,
                  validator: (v) => validasiMakro(v, 'Karbo'),
                ),
              ),
              const SizedBox(width: NutriCareSpacing.sm),
              Expanded(
                child: _kolom(
                  _protein,
                  'Protein (g)',
                  angka: true,
                  validator: (v) => validasiMakro(v, 'Protein'),
                ),
              ),
            ],
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _kolom(
                  _lemak,
                  'Lemak (g)',
                  angka: true,
                  validator: (v) => validasiMakro(v, 'Lemak'),
                ),
              ),
              const SizedBox(width: NutriCareSpacing.sm),
              Expanded(
                child: _kolom(
                  _serat,
                  'Serat (g, opsional)',
                  angka: true,
                  validator: (v) => validasiMakro(v, 'Serat', wajib: false),
                ),
              ),
            ],
          ),
          _kolom(_sumberGizi, 'Sumber data gizi'),
          _kolom(
            _komposisi,
            'Komposisi (satu bahan per baris)',
            baris: 4,
          ),
          _judulBagian('Kandungan alergen'),
          _bagianAlergen(),
          _judulBagian('Opsi pesan'),
          _bagianOpsiPesan(),
          const SizedBox(height: NutriCareSpacing.lg),
          FilledButton(
            onPressed: _menyimpan ? null : _simpan,
            child: _menyimpan
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(_modeUbah ? 'Simpan perubahan' : 'Simpan menu'),
          ),
        ],
      ),
    );
  }

  Widget _judulBagian(String teks) => Padding(
    padding: const EdgeInsets.only(
      top: NutriCareSpacing.md,
      bottom: NutriCareSpacing.sm,
    ),
    child: Text(teks, style: NutriCareText.title),
  );

  Widget _kolom(
    TextEditingController controller,
    String label, {
    String? Function(String?)? validator,
    bool angka = false,
    int baris = 1,
    int? maxLength,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: NutriCareSpacing.sm),
      child: TextFormField(
        controller: controller,
        validator: validator,
        maxLength: maxLength,
        minLines: baris,
        maxLines: baris,
        keyboardType: angka
            ? const TextInputType.numberWithOptions(decimal: true)
            : (baris > 1 ? TextInputType.multiline : TextInputType.text),
        decoration: InputDecoration(
          labelText: label,
          filled: true,
          fillColor: NutriCareColors.surface,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(NutriCareRadius.input),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }

  Widget _bagianStan() {
    return Padding(
      padding: const EdgeInsets.only(bottom: NutriCareSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Stan penjual', style: NutriCareText.label),
          const SizedBox(height: NutriCareSpacing.xs),
          Wrap(
            spacing: NutriCareSpacing.xs,
            children: [
              for (final stan in _daftarStan)
                ChoiceChip(
                  label: Text(stan.nama),
                  selected: _stanId == stan.id,
                  onSelected: (_) => setState(() {
                    _stanId = stan.id;
                    _errorStan = null;
                  }),
                ),
            ],
          ),
          if (_errorStan != null)
            Padding(
              padding: const EdgeInsets.only(top: NutriCareSpacing.xxs),
              child: Text(
                _errorStan!,
                style: NutriCareText.caption.copyWith(
                  color: NutriCareColors.error,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _bagianKategori() {
    return Padding(
      padding: const EdgeInsets.only(bottom: NutriCareSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Waktu makan', style: NutriCareText.label),
          const SizedBox(height: NutriCareSpacing.xs),
          Wrap(
            spacing: NutriCareSpacing.xs,
            children: [
              for (final e in kategoriMenu.entries)
                ChoiceChip(
                  label: Text(e.value),
                  selected: _kategori == e.key,
                  onSelected: (_) => setState(() => _kategori = e.key),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _bagianAlergen() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: NutriCareSpacing.xs,
          children: [
            for (final a in _daftarAlergen)
              FilterChip(
                label: Text(a.nama),
                selected: _alergenTerpilih.containsKey(a.id),
                onSelected: (pilih) => setState(() {
                  if (pilih) {
                    _alergenTerpilih[a.id] = TextEditingController();
                  } else {
                    _alergenTerpilih.remove(a.id)?.dispose();
                  }
                }),
              ),
          ],
        ),
        for (final e in _alergenTerpilih.entries)
          Padding(
            padding: const EdgeInsets.only(top: NutriCareSpacing.sm),
            child: _kolom(
              e.value,
              'Keterangan ${_namaAlergen(e.key)} (mis. pada saus)',
            ),
          ),
      ],
    );
  }

  String _namaAlergen(int id) => _daftarAlergen
      .firstWhere(
        (a) => a.id == id,
        orElse: () => AlergenOption(id: id, nama: 'alergen'),
      )
      .nama;

  Widget _bagianOpsiPesan() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < _opsiPesan.length; i++)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: _kolom(_opsiPesan[i], 'Opsi ${i + 1}')),
              IconButton(
                tooltip: 'Hapus opsi ${i + 1}',
                onPressed: () => setState(() {
                  _opsiPesan.removeAt(i).dispose();
                }),
                icon: const Icon(
                  Icons.remove_circle_outline_rounded,
                  color: NutriCareColors.error,
                ),
              ),
            ],
          ),
        TextButton.icon(
          onPressed: () =>
              setState(() => _opsiPesan.add(TextEditingController())),
          icon: const Icon(Icons.add_rounded),
          label: const Text('Tambah opsi pesan'),
        ),
      ],
    );
  }
}