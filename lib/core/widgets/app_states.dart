import 'package:flutter/material.dart';

import '../design_tokens.dart';

// Widget bersama untuk state loading / error / kosong (gap G-32).
class LoadingState extends StatelessWidget {
  final String pesan;
  const LoadingState({super.key, this.pesan = 'Memuat data...'});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(NutriCareSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(color: NutriCareColors.forest),
            const SizedBox(height: NutriCareSpacing.md),
            Text(pesan, style: NutriCareText.caption),
          ],
        ),
      ),
    );
  }
}

class ErrorState extends StatelessWidget {
  final String pesan;
  final VoidCallback onRetry;

  const ErrorState({super.key, required this.pesan, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(NutriCareSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_off_rounded,
              size: 40,
              color: NutriCareColors.error,
            ),
            const SizedBox(height: NutriCareSpacing.sm),
            Text(
              pesan,
              textAlign: TextAlign.center,
              style: NutriCareText.body,
            ),
            const SizedBox(height: NutriCareSpacing.md),
            ElevatedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Coba Lagi'),
            ),
          ],
        ),
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  final IconData ikon;
  final String judul;
  final String pesan;
  final String? labelAksi;
  final VoidCallback? onAksi;

  const EmptyState({
    super.key,
    required this.ikon,
    required this.judul,
    required this.pesan,
    this.labelAksi,
    this.onAksi,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(NutriCareSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(ikon, size: 40, color: NutriCareColors.sage),
            const SizedBox(height: NutriCareSpacing.sm),
            Text(
              judul,
              textAlign: TextAlign.center,
              style: NutriCareText.title,
            ),
            const SizedBox(height: NutriCareSpacing.xs),
            Text(
              pesan,
              textAlign: TextAlign.center,
              style: NutriCareText.caption.copyWith(
                color: NutriCareColors.textSecondary,
              ),
            ),
            if (labelAksi != null && onAksi != null) ...[
              const SizedBox(height: NutriCareSpacing.md),
              ElevatedButton(onPressed: onAksi, child: Text(labelAksi!)),
            ],
          ],
        ),
      ),
    );
  }
}

void tampilkanSnackBar(BuildContext context, String pesan) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(pesan)));
}
