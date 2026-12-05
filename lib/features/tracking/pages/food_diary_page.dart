import 'package:flutter/material.dart';

import '../../../core/app_config.dart';
import '../../../core/demo_session.dart';
import '../../../core/supabase_config.dart';
import '../../../core/theme.dart';
import '../models/food_diary_entry.dart';
import '../services/food_diary_service.dart';

class FoodDiaryPage extends StatefulWidget {
  final FoodDiaryService? service;

  const FoodDiaryPage({super.key, this.service});

  @override
  State<FoodDiaryPage> createState() => _FoodDiaryPageState();
}

class _FoodDiaryPageState extends State<FoodDiaryPage> {
  late final FoodDiaryService service = widget.service ?? FoodDiaryService();

  List<FoodDiaryEntry> entries = [];
  bool isLoading = true;
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    loadEntries();
  }

  Future<void> loadEntries() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    // Mode memory tidak punya Supabase; halaman lama ini cukup kosong.
    if (widget.service == null && !AppConfig.useSupabase) {
      setState(() {
        entries = [];
        isLoading = false;
      });
      return;
    }

    try {
      final mahasiswaId = AppConfig.useSupabase
          ? (supabase.auth.currentUser?.id ?? demoSession.userId)
          : demoSession.userId;
      final result = await service.getEntries(mahasiswaId, DateTime.now());
      setState(() {
        entries = result;
        isLoading = false;
      });
    } catch (e) {
      setState(() {
        errorMessage = 'Gagal memuat data: $e';
        isLoading = false;
      });
    }
  }

  // Target harian. Nanti diambil dari profiles.target_kalori.
  final double targetKalori = 2300;
  final double targetKarbo = 250;
  final double targetProtein = 120;
  final double targetLemak = 100;

  // Nilai kolom `waktu_makan` (DB skema 2.0) -> label tampilan.
  final Map<String, String> waktuMakanList = {
    'sarapan': 'Sarapan',
    'makan_siang': 'Makan Siang',
    'makan_malam': 'Makan Malam',
  };

  double get totalKalori => entries.fold(0, (sum, e) => sum + e.kalori);
  double get totalKarbo => entries.fold(0, (sum, e) => sum + e.karboG);
  double get totalProtein => entries.fold(0, (sum, e) => sum + e.proteinG);
  double get totalLemak => entries.fold(0, (sum, e) => sum + e.lemakG);

  double kaloriPerWaktu(String waktu) {
    return entries
        .where((e) => e.waktuMakan == waktu)
        .fold(0, (sum, e) => sum + e.kalori);
  }

  // 1280 -> "1,280"
  String formatAngka(double value) {
    final text = value.round().toString();
    final buffer = StringBuffer();
    for (int i = 0; i < text.length; i++) {
      if (i > 0 && (text.length - i) % 3 == 0) buffer.write(',');
      buffer.write(text[i]);
    }
    return buffer.toString();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(onRefresh: loadEntries, child: _buildBody()),
      ),
    );
  }

  Widget _buildBody() {
    if (isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }

    if (errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(errorMessage!, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: loadEntries,
                child: const Text('Coba Lagi'),
              ),
            ],
          ),
        ),
      );
    }

    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(),
          const SizedBox(height: 16),
          Center(child: _buildCalorieRing()),
          const SizedBox(height: 16),
          _buildSectionTitle('Food Diary'),
          const SizedBox(height: 12),
          for (final waktu in waktuMakanList.entries)
            _buildMealCard(waktu.value, kaloriPerWaktu(waktu.key)),
          const SizedBox(height: 8),
          _buildSectionTitle('Nutrition'),
          const SizedBox(height: 12),
          _buildNutritionBar('Karbohidrat', totalKarbo, targetKarbo),
          _buildNutritionBar('Protein', totalProtein, targetProtein),
          _buildNutritionBar('Lemak', totalLemak, targetLemak),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        Image.asset(
          'assets/images/logo_nutricare.png',
          width: 55,
          height: 44,
          fit: BoxFit.fill,
        ),
        const Text(
          'NUTRICARE',
          style: TextStyle(
            color: AppColors.primary,
            fontSize: 13,
            fontWeight: FontWeight.bold,
          ),
        ),
        const Spacer(),
        IconButton(
          onPressed: () {},
          icon: const Icon(Icons.menu_rounded, color: AppColors.primary),
        ),
      ],
    );
  }

  Widget _buildCalorieRing() {
    final progress = (totalKalori / targetKalori).clamp(0.0, 1.0);

    return SizedBox(
      width: 237,
      height: 237,
      child: Stack(
        fit: StackFit.expand,
        children: [
          CircularProgressIndicator(
            value: progress,
            strokeWidth: 12,
            strokeCap: StrokeCap.round,
            color: AppColors.primary,
            backgroundColor: AppColors.primaryLight,
          ),
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                formatAngka(totalKalori),
                style: const TextStyle(
                  fontSize: 48,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Text(
                'Calories',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              Text(
                'of ${formatAngka(targetKalori)} Kcal',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 6),
      child: Text(
        title,
        style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w500),
      ),
    );
  }

  Widget _buildMealCard(String waktu, double kalori) {
    const textStyle = TextStyle(color: AppColors.cream, fontSize: 20);

    return Container(
      height: 36,
      margin: const EdgeInsets.only(bottom: 24),
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Text(waktu, style: textStyle),
          const Spacer(),
          Text('${formatAngka(kalori)} Kcal', style: textStyle),
        ],
      ),
    );
  }

  Widget _buildNutritionBar(String label, double value, double target) {
    const textStyle = TextStyle(fontSize: 16);

    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 0, 3, 24),
      child: Column(
        children: [
          Row(
            children: [
              Text(label, style: textStyle),
              const Spacer(),
              Text('${value.round()} g', style: textStyle),
            ],
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value: (value / target).clamp(0.0, 1.0),
            minHeight: 12,
            borderRadius: BorderRadius.circular(15),
            color: AppColors.primary,
            backgroundColor: AppColors.track,
          ),
        ],
      ),
    );
  }
}
