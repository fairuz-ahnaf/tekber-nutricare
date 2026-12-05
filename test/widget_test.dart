import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutricare/core/theme.dart';
import 'package:nutricare/features/tracking/models/food_diary_entry.dart';
import 'package:nutricare/features/tracking/pages/food_diary_page.dart';
import 'package:nutricare/features/tracking/services/food_diary_service.dart';

// Service palsu supaya test tidak menghubungi Supabase sungguhan.
class FakeFoodDiaryService extends FoodDiaryService {
  @override
  Future<List<FoodDiaryEntry>> getEntries(
    String mahasiswaId,
    DateTime tanggal,
  ) async {
    return [
      FoodDiaryEntry(
        namaMakanan: 'Sereal Gandum',
        waktuMakan: 'sarapan',
        tanggal: tanggal,
        kalori: 440,
        karboG: 60,
        proteinG: 20,
        lemakG: 14,
      ),
      FoodDiaryEntry(
        namaMakanan: 'Nasi Pecel Madiun',
        waktuMakan: 'makan_siang',
        tanggal: tanggal,
        kalori: 600,
        karboG: 95,
        proteinG: 35,
        lemakG: 25,
      ),
      FoodDiaryEntry(
        namaMakanan: 'Sup Sayur',
        waktuMakan: 'makan_malam',
        tanggal: tanggal,
        kalori: 240,
        karboG: 45,
        proteinG: 25,
        lemakG: 16,
      ),
    ];
  }
}

void main() {
  testWidgets('FoodDiaryPage menampilkan ringkasan kalori', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: FoodDiaryPage(service: FakeFoodDiaryService()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('1,280'), findsOneWidget);
    expect(find.text('of 2,300 Kcal'), findsOneWidget);
    expect(find.text('440 Kcal'), findsOneWidget);
    expect(find.text('600 Kcal'), findsOneWidget);
    expect(find.text('200 g'), findsOneWidget);
  });
}
