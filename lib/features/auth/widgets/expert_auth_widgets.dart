// Dibuat oleh Muhammad Fairuz Ahnaf (NRP 5026241169)
//
// Teks & kartu khusus alur autentikasi Ahli Gizi (desain 03-masuk s.d.
// 06-buat-kata-sandi-baru). Dipakai bersama layar Masuk / Lupa Password /
// Kode OTP milik Mahasiswa lewat parameter `expert`.
import 'package:flutter/material.dart';

/// Catatan di layar Masuk: akun ahli gizi dibuat oleh admin.
class ExpertAdminNote extends StatelessWidget {
  const ExpertAdminNote({super.key});

  @override
  Widget build(BuildContext context) => _KartuInfo(
    ikon: Icons.verified_user_outlined,
    judul: 'Akun dibuat oleh admin kampus. ',
    isi: 'Hubungi DPKK / Admin NutriCare ITS jika membutuhkan akses atau aktivasi akun.',
  );
}

/// Pengganti TipsCard di layar Lupa Password & Kode OTP ahli gizi.
class ExpertHelpCard extends StatelessWidget {
  const ExpertHelpCard({super.key});

  @override
  Widget build(BuildContext context) => _KartuInfo(
    ikon: Icons.eco_outlined,
    judul: 'Tips NutriCare: ',
    isi:
        'Kode OTP berlaku 5 menit. Pastikan email profesionalmu aktif sebelum '
        'sesi konsultasi. Butuh bantuan akses? Hubungi Admin NutriCare ITS.',
  );
}

class _KartuInfo extends StatelessWidget {
  const _KartuInfo({required this.ikon, required this.judul, required this.isi});
  final IconData ikon;
  final String judul;
  final String isi;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(ikon, size: 18, color: colors.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: judul,
                    style: TextStyle(color: colors.primary, fontWeight: FontWeight.w600),
                  ),
                  TextSpan(text: isi),
                ],
              ),
              style: textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
                fontWeight: FontWeight.w400,
                height: 1.6,
              ),
            ),
          ),
        ],
      ),
    );
  }
}