import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:nutricare/features/consultation/data/in_memory_expert_repository.dart';
import 'package:nutricare/features/consultation/pages/expert_portal_page.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await (FontLoader('Manrope')
          ..addFont(rootBundle.load('assets/fonts/Manrope-Regular.ttf'))
          ..addFont(rootBundle.load('assets/fonts/Manrope-Medium.ttf'))
          ..addFont(rootBundle.load('assets/fonts/Manrope-SemiBold.ttf'))
          ..addFont(rootBundle.load('assets/fonts/Manrope-Bold.ttf')))
        .load();
  });
  testWidgets('Directory filters match the three Figma reference states', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.runAsync(() async {
      await (FontLoader('Manrope')
            ..addFont(rootBundle.load('assets/fonts/Manrope-Regular.ttf'))
            ..addFont(rootBundle.load('assets/fonts/Manrope-Medium.ttf'))
            ..addFont(rootBundle.load('assets/fonts/Manrope-SemiBold.ttf'))
            ..addFont(rootBundle.load('assets/fonts/Manrope-Bold.ttf')))
          .load();
    });
    for (final sample in [
      ('all', 1064.0, 'Semua'),
      ('pending', 563.0, 'Perlu resume'),
      ('completed', 899.0, 'Selesai'),
    ]) {
      tester.view.physicalSize = Size(390, sample.$2);
      final key = GlobalKey();
      await tester.pumpWidget(
        RepaintBoundary(
          key: key,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            home: ExpertPortal(repository: MemoryExpertRepository()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(sample.$3).first);
      await tester.pumpAndSettle();
      expect(find.text('Pratinjau lokal • data contoh'), findsNothing);
      expect(find.text('1'), findsOneWidget);
      if (sample.$1 == 'pending') {
        expect(find.text('Raka Adiputra'), findsOneWidget);
        expect(find.text('Nadia Putri'), findsNothing);
      } else if (sample.$1 == 'completed') {
        expect(find.text('Raka Adiputra'), findsNothing);
        expect(find.text('Nadia Putri'), findsOneWidget);
      }
      expect(tester.takeException(), isNull);
      await tester.runAsync(
        () => precacheImage(
          const AssetImage('assets/images/expert/96e3a.png'),
          key.currentContext!,
        ),
      );
      await tester.pumpAndSettle();
      final boundary =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      await tester.runAsync(() async {
        final image = await boundary.toImage(pixelRatio: 1);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        await Directory('build/expert-review').create(recursive: true);
        await File('build/expert-review/patients-${sample.$1}.png')
            .writeAsBytes(bytes!.buffer.asUint8List());
        image.dispose();
      });
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    }
  });

  testWidgets('Draft and publish remain functional after the Figma revision', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final repo = MemoryExpertRepository();
    await tester.pumpWidget(MaterialApp(home: ExpertPortal(repository: repo)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Buka detail'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Tulis resume'), 400);
    await tester.tap(find.text('Tulis resume'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('7 hari'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('7 hari'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Simpan draf'),
      350,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Simpan draf'));
    await tester.pumpAndSettle();
    expect((await repo.patients()).first.resume!['evaluasi_lanjutan_hari'], 7);
    await tester.tap(find.text('Terbitkan resume'));
    await tester.pumpAndSettle();
    expect(find.text('Resume Diet Pasien'), findsOneWidget);
    expect((await repo.patients()).first.published, true);
    await tester.scrollUntilVisible(find.text('Kembali ke Daftar Pasien'), 450);
    await tester.tap(find.text('Kembali ke Daftar Pasien'));
    await tester.pumpAndSettle();
    expect(find.text('Daftar pasien'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  for (final width in [360.0, 390.0, 430.0]) {
    testWidgets(
      'Patient filters and detail render at $width without overflow',
      (tester) async {
        tester.view.physicalSize = Size(width, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final repo = MemoryExpertRepository();
        await tester.pumpWidget(
          MaterialApp(home: ExpertPortal(repository: repo)),
        );
        await tester.pumpAndSettle();
        expect(find.text('Raka Adiputra'), findsOneWidget);
        await tester.enterText(find.byType(TextField), 'Raka');
        await tester.pumpAndSettle();
        expect(find.text('Nadia Putri'), findsNothing);
        await tester.tap(find.text('Buka detail'));
        await tester.pumpAndSettle();
        expect(find.text('Detail pasien'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.scrollUntilVisible(find.text('Tulis resume'), 400);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );
  }
  testWidgets('All expert screens render and produce review screenshots', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.runAsync(() async {
      await (FontLoader('Manrope')
            ..addFont(rootBundle.load('assets/fonts/Manrope-Regular.ttf'))
            ..addFont(rootBundle.load('assets/fonts/Manrope-Medium.ttf'))
            ..addFont(rootBundle.load('assets/fonts/Manrope-SemiBold.ttf'))
            ..addFont(rootBundle.load('assets/fonts/Manrope-Bold.ttf')))
          .load();
      await (FontLoader(
        'MaterialIcons',
      )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
    });
    final repo = MemoryExpertRepository();
    final patients = await repo.patients();
    final patient = patients.first;
    final detail = await repo.detail(patient, DateTime.now());
    final screens = <String, Widget>{
      'patients': ExpertPortal(repository: repo),
      'detail': PatientDetailPage(repository: repo, patient: patient),
      'room': ConsultationRoomPage(
        repository: repo,
        detail: detail,
        session: patient.latest,
      ),
      'editor': ResumeEditorPage(
        repository: repo,
        patient: patient,
        session: patient.latest,
      ),
      'resume': ResumeViewPage(
        repository: repo,
        patient: patients[1],
        session: patients[1].latest,
      ),
      'profile': ExpertPortal(repository: repo, initialTab: 3),
    };
    for (final screen in screens.entries) {
      tester.view.physicalSize = Size(
        390,
        {
          'patients': 1064.0,
          'detail': 1210.0,
          'room': 884.0,
          'editor': 930.0,
          'resume': 1352.0,
          'profile': 1061.0,
        }[screen.key]!,
      );
      final key = GlobalKey();
      await tester.pumpWidget(
        RepaintBoundary(
          key: key,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            home: screen.value,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.runAsync(() async {
        for (final asset in [
          '96e3a.png',
          'f4994.png',
          '31965.png',
          '0eb59.png',
          'bd397.png',
          '34f8e.png',
        ]) {
          await precacheImage(
            AssetImage('assets/images/expert/$asset'),
            key.currentContext!,
          );
        }
      });
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: screen.key);
      final boundary =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      await tester.runAsync(() async {
        final image = await boundary.toImage(pixelRatio: 1);
        final png = await image.toByteData(format: ui.ImageByteFormat.png);
        await Directory('build/expert-review').create(recursive: true);
        await File('build/expert-review/${screen.key}.png')
            .writeAsBytes(png!.buffer.asUint8List());
        image.dispose();
      });
      for (final width in [360.0, 430.0]) {
        tester.view.physicalSize = Size(width, 844);
        await tester.pumpAndSettle();
        expect(
          tester.takeException(),
          isNull,
          reason: '${screen.key} at $width',
        );
      }
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    }
  });
}
