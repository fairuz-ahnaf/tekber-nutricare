// Dibuat oleh Muhammad Fairuz Ahnaf (NRP 5026241169)
import 'package:flutter/material.dart';

import '../pages/expert_portal_page.dart';

/// Pindah tab bawah portal ahli gizi: 0 Home, 1 Jadwal, 2 Pasien, 3 Profile.
/// Halaman saat ini diganti (bukan ditumpuk) supaya tombol kembali tidak
/// menumpuk riwayat tab.
void bukaTabAhliGizi(BuildContext context, int tab, {required int dari}) {
  if (tab == dari) return;
  switch (tab) {
    case 0:
      Navigator.pushReplacementNamed(context, '/ahli-gizi/home');
    case 1:
      Navigator.pushReplacementNamed(context, '/ahli-gizi/jadwal');
    case 2:
      Navigator.pushReplacementNamed(context, '/ahli-gizi/pasien');
    default:
      Navigator.pushReplacement(
        context,
        MaterialPageRoute<void>(builder: (_) => const ExpertPortal(initialTab: 3)),
      );
  }
}