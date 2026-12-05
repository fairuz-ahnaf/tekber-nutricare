import 'package:flutter/material.dart';

import 'core/app_config.dart';
import 'features/consultation/data/consultation_repository.dart';
import 'features/consultation/data/in_memory_consultation_repository.dart';
import 'features/consultation/data/supabase_consultation_repository.dart';
import 'features/consultation/pages/consultation_record_page.dart';
import 'features/consultation/pages/dokter_page.dart';
import 'features/nutriplate/data/in_memory_nutriplate_repository.dart';
import 'features/nutriplate/data/nutriplate_repository.dart';
import 'features/nutriplate/data/supabase_nutriplate_repository.dart';
import 'features/nutriplate/pages/nutriplate_page.dart';
import 'features/tracking/pages/food_diary_page.dart';

// Shell navigasi SEMENTARA (NavigationBar) sampai shell resmi dibuat.
// Halaman Food Diary lama tetap dipakai apa adanya.
class AppShell extends StatefulWidget {
  final NutriPlateRepository? nutriPlateRepository;
  final ConsultationRepository? consultationRepository;

  const AppShell({
    super.key,
    this.nutriPlateRepository,
    this.consultationRepository,
  });

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _index = 0;

  late final NutriPlateRepository _nutriPlateRepo =
      widget.nutriPlateRepository ??
      (AppConfig.useSupabase
          ? SupabaseNutriPlateRepository()
          : InMemoryNutriPlateRepository());

  late final ConsultationRepository _consultationRepo =
      widget.consultationRepository ??
      (AppConfig.useSupabase
          ? SupabaseConsultationRepository()
          : InMemoryConsultationRepository());

  @override
  Widget build(BuildContext context) {
    final pages = [
      const FoodDiaryPage(),
      NutriPlatePage(repository: _nutriPlateRepo),
      DokterPage(repository: _consultationRepo),
      ConsultationRecordPage(repository: _consultationRepo),
    ];

    return Scaffold(
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.book_outlined),
            selectedIcon: Icon(Icons.book_rounded),
            label: 'Food Diary',
          ),
          NavigationDestination(
            icon: Icon(Icons.restaurant_outlined),
            selectedIcon: Icon(Icons.restaurant_rounded),
            label: 'NutriPlate',
          ),
          NavigationDestination(
            icon: Icon(Icons.medical_services_outlined),
            selectedIcon: Icon(Icons.medical_services_rounded),
            label: 'Dokter',
          ),
          NavigationDestination(
            icon: Icon(Icons.event_note_outlined),
            selectedIcon: Icon(Icons.event_note_rounded),
            label: 'Record',
          ),
        ],
      ),
    );
  }
}
