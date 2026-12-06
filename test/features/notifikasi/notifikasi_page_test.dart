// Dibuat oleh Azizah Alhasna NRP 5026241186
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutricare/core/theme.dart';
import 'package:nutricare/features/notifikasi/data/in_memory_notifikasi_repository.dart';
import 'package:nutricare/features/notifikasi/models/notifikasi.dart';
import 'package:nutricare/features/notifikasi/pages/notifikasi_page.dart';

Widget app(InMemoryNotifikasiRepository repository) => MaterialApp(
  theme: buildAppTheme(),
  home: NotifikasiPage(repository: repository),
);

void main() {
  testWidgets('Menampilkan daftar dan bisa difilter', (tester) async {
    tester.view.physicalSize = const Size(390, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(app(InMemoryNotifikasiRepository()));
    await tester.pumpAndSettle();

    expect(find.text('Pengingat makan'), findsOneWidget);
    expect(find.text('Terkonfirmasi'), findsOneWidget);
    expect(find.text('Menampilkan 6 notifikasi terbaru'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('filter-pengingat')));
    await tester.pumpAndSettle();
    expect(find.text('Menampilkan 2 notifikasi terbaru'), findsOneWidget);
    expect(find.text('Status konsultasi'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('filter-konsultasi')));
    await tester.pumpAndSettle();
    expect(find.text('Menampilkan 3 notifikasi terbaru'), findsOneWidget);
    expect(find.text('Pengingat makan'), findsNothing);
  });

  testWidgets('Ketuk kartu dan tandai semua dibaca', (tester) async {
    tester.view.physicalSize = const Size(390, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final repo = InMemoryNotifikasiRepository();
    await tester.pumpWidget(app(repo));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('dot-1')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('notifikasi-1')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('dot-1')), findsNothing);

    await tester.tap(find.byKey(const ValueKey('tandai-semua')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('dot-2')), findsNothing);
    expect(find.byKey(const ValueKey('dot-3')), findsNothing);

    // Perubahan tersimpan di repository.
    final data = await repo.ambilNotifikasi();
    expect(data.every((n) => n.isRead), isTrue);
  });

  test('Format waktu notifikasi', () {
    final sekarang = DateTime(2026, 12, 6, 15);
    expect(
      formatWaktuNotifikasi(DateTime(2026, 12, 6, 14), sekarang: sekarang),
      '14.00 WIB',
    );
    expect(
      formatWaktuNotifikasi(DateTime(2026, 12, 5, 20), sekarang: sekarang),
      'Kemarin',
    );
  });
}
