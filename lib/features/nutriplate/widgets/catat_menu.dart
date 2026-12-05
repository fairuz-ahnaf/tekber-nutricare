import 'package:flutter/material.dart';

import '../../../core/demo_session.dart';
import '../../../core/format.dart';
import '../../../core/widgets/app_states.dart';
import '../../../core/widgets/confirm_dialog.dart';
import '../data/nutriplate_repository.dart';
import '../models/menu.dart';

// Mencatat menu ke Nutri Track. Menu yang mengandung alergen pengguna
// wajib lewat dialog konfirmasi dulu (H-08/K1).
Future<bool> catatMenuKeDiary(
  BuildContext context, {
  required NutriPlateRepository repository,
  required Menu menu,
  required double porsi,
  required String waktuMakan,
  String? catatan,
  DemoSession session = demoSession,
}) async {
  final alergenCocok = menu.alergenCocok(session.alergi);
  if (alergenCocok.isNotEmpty) {
    final setuju = await tampilkanDialogKonfirmasi(
      context,
      judul: 'Menu mengandung alergenmu',
      pesan:
          '${menu.nama} mengandung ${alergenCocok.map((a) => a.nama).join(', ')}. '
          'Tetap catat ke Nutri Track?',
      labelKonfirmasi: 'Tetap catat',
    );
    if (!setuju || !context.mounted) return false;
  }

  try {
    await repository.catatKeDiary(
      menu: menu,
      porsi: porsi,
      waktuMakan: waktuMakan,
      catatan: catatan,
    );
  } catch (e) {
    if (context.mounted) {
      tampilkanSnackBar(context, 'Gagal mencatat: $e');
    }
    return false;
  }
  if (context.mounted) {
    tampilkanSnackBar(
      context,
      '${menu.nama} ($porsi porsi) dicatat ke ${waktuMakanLabel[waktuMakan]} '
      'di Nutri Track.',
    );
  }
  return true;
}
