// Dibuat oleh Muhammad Fairuz Ahnaf (NRP 5026241169)
//
// Halaman Kelola Menu NutriPlate: daftar menu + tambah / ubah / hapus.
// Hanya untuk peran admin / ahli_gizi (dijaga RLS tabel menus).
import 'package:flutter/material.dart';

import '../../../core/design_tokens.dart';
import '../../../core/format.dart';
import '../../../core/widgets/app_states.dart';
import '../../../core/widgets/confirm_dialog.dart';
import '../../../core/widgets/nutricare_ui.dart';
import '../data/menu_validators.dart';
import '../data/nutriplate_repository.dart';
import '../models/menu.dart';
import 'form_menu_page.dart';

class KelolaMenuPage extends StatefulWidget {
  final NutriPlateRepository repository;

  const KelolaMenuPage({super.key, required this.repository});

  @override
  State<KelolaMenuPage> createState() => _KelolaMenuPageState();
}

class _KelolaMenuPageState extends State<KelolaMenuPage> {
  List<Menu> _menus = [];
  bool _loading = true;
  String? _error;
  final _pencarian = TextEditingController();

  NutriPlateRepository get _repo => widget.repository;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  @override
  void dispose() {
    _pencarian.dispose();
    super.dispose();
  }

  Future<void> _muat() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final hasil = await _repo.ambilMenus();
      if (!mounted) return;
      setState(() {
        _menus = hasil;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Gagal memuat menu: $e';
        _loading = false;
      });
    }
  }

  Future<void> _bukaForm([Menu? menu]) async {
    final tersimpan = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => FormMenuPage(repository: _repo, menu: menu),
      ),
    );
    if (tersimpan == true && mounted) {
      tampilkanSnackBar(
        context,
        menu == null ? 'Menu baru ditambahkan.' : 'Perubahan menu disimpan.',
      );
      _muat();
    }
  }

  Future<void> _hapus(Menu menu) async {
    final yakin = await tampilkanDialogKonfirmasi(
      context,
      judul: 'Hapus menu?',
      pesan:
          '"${menu.nama}" tidak akan tampil lagi di NutriPlate. '
          'Ulasan yang sudah ada tetap tersimpan.',
      labelKonfirmasi: 'Ya, hapus',
      destruktif: true,
    );
    if (!yakin || !mounted) return;
    try {
      await _repo.hapusMenu(menu.id);
      if (!mounted) return;
      tampilkanSnackBar(context, '${menu.nama} dihapus.');
      _muat();
    } catch (e) {
      if (mounted) tampilkanSnackBar(context, 'Gagal menghapus: $e');
    }
  }

  List<Menu> get _tersaring {
    final q = _pencarian.text.trim().toLowerCase();
    if (q.isEmpty) return _menus;
    return _menus
        .where(
          (m) =>
              m.nama.toLowerCase().contains(q) ||
              m.stan.nama.toLowerCase().contains(q),
        )
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const NutriCareAppBar(title: 'Kelola Menu'),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _bukaForm(),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Tambah menu'),
      ),
      body: RefreshIndicator(onRefresh: _muat, child: _buildBody()),
    );
  }

  Widget _buildBody() {
    if (_loading) return const LoadingState(pesan: 'Memuat menu...');
    if (_error != null) return ErrorState(pesan: _error!, onRetry: _muat);
    if (_menus.isEmpty) {
      return EmptyState(
        ikon: Icons.restaurant_menu_rounded,
        judul: 'Belum ada menu',
        pesan: 'Tambahkan menu pertama untuk Kantin Pusat.',
        labelAksi: 'Tambah menu',
        onAksi: () => _bukaForm(),
      );
    }
    final daftar = _tersaring;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        NutriCareSpacing.screenMargin,
        0,
        NutriCareSpacing.screenMargin,
        96, // ruang agar FAB tidak menutup kartu terakhir
      ),
      children: [
        Text('Kelola Menu', style: NutriCareText.heading2),
        Text(
          '${_menus.length} menu aktif di katalog kantin',
          style: NutriCareText.caption.copyWith(
            color: NutriCareColors.textSecondary,
          ),
        ),
        const SizedBox(height: NutriCareSpacing.md),
        TextField(
          controller: _pencarian,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            hintText: 'Cari nama menu atau stan...',
            prefixIcon: const Icon(Icons.search_rounded),
            filled: true,
            fillColor: NutriCareColors.surface,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(NutriCareRadius.full),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        const SizedBox(height: NutriCareSpacing.md),
        if (daftar.isEmpty)
          const EmptyState(
            ikon: Icons.search_off_rounded,
            judul: 'Tidak ada menu yang cocok',
            pesan: 'Coba kata kunci lain.',
          )
        else
          for (final menu in daftar)
            Padding(
              padding: const EdgeInsets.only(bottom: NutriCareSpacing.sm),
              child: _KartuKelolaMenu(
                menu: menu,
                onUbah: () => _bukaForm(menu),
                onHapus: () => _hapus(menu),
              ),
            ),
      ],
    );
  }
}

class _KartuKelolaMenu extends StatelessWidget {
  final Menu menu;
  final VoidCallback onUbah;
  final VoidCallback onHapus;

  const _KartuKelolaMenu({
    required this.menu,
    required this.onUbah,
    required this.onHapus,
  });

  @override
  Widget build(BuildContext context) {
    return NutriCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(menu.nama, style: NutriCareText.title),
                const SizedBox(height: NutriCareSpacing.xxs),
                Text(
                  '${menu.stan.nama} · ${kategoriMenu[menu.kategori] ?? menu.kategori}',
                  style: NutriCareText.caption.copyWith(
                    color: NutriCareColors.textSecondary,
                  ),
                ),
                const SizedBox(height: NutriCareSpacing.xs),
                Text(
                  '${formatRupiah(menu.harga)} · '
                  '${formatRibuan(menu.kalori)} kkal · '
                  'P ${formatDesimal(menu.proteinG)} g',
                  style: NutriCareText.caption,
                ),
                if (menu.alergen.isNotEmpty) ...[
                  const SizedBox(height: NutriCareSpacing.xxs),
                  Text(
                    'Alergen: ${menu.alergen.map((a) => a.nama).join(', ')}',
                    style: NutriCareText.caption.copyWith(
                      color: NutriCareColors.warning,
                    ),
                  ),
                ],
              ],
            ),
          ),
          IconButton(
            tooltip: 'Ubah ${menu.nama}',
            onPressed: onUbah,
            icon: const Icon(Icons.edit_rounded, color: NutriCareColors.forest),
          ),
          IconButton(
            tooltip: 'Hapus ${menu.nama}',
            onPressed: onHapus,
            icon: const Icon(
              Icons.delete_outline_rounded,
              color: NutriCareColors.error,
            ),
          ),
        ],
      ),
    );
  }
}