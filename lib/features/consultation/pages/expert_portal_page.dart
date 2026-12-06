import 'package:flutter/material.dart';

import '../../../core/app_config.dart';
import '../../../core/supabase_config.dart';
import '../../auth/theme/auth_theme.dart';
import '../data/expert_repository.dart';
import '../data/in_memory_expert_repository.dart';
import '../data/supabase_expert_repository.dart';
import '../widgets/patient_directory.dart';
import 'patient_detail_page.dart';
import 'resume_view_page.dart';
import 'expert_profile_page.dart';

export '../widgets/expert_ui.dart' show ExpertScaffold;
export 'patient_detail_page.dart';
export 'resume_editor_page.dart';
export 'resume_view_page.dart';
export 'expert_profile_page.dart';
export 'consultation_room_page.dart';

class ExpertPortal extends StatefulWidget {
  const ExpertPortal({super.key, this.repository, this.initialTab = 2});
  final ExpertRepository? repository;
  final int initialTab;
  @override
  State<ExpertPortal> createState() => _ExpertPortalState();
}

class _ExpertPortalState extends State<ExpertPortal> {
  late final ExpertRepository repo =
      widget.repository ??
      (AppConfig.useSupabase
          ? SupabaseExpertRepository(supabase)
          : MemoryExpertRepository());
  late int tab = widget.initialTab;
  @override
  Widget build(BuildContext context) => AuthTheme(
    builder: (context) => Scaffold(
      appBar: ExpertDirectoryHeader(
        repository: repo,
        title: tab == 2 ? 'Daftar pasien' : 'Profile',
        showProfile: tab == 2,
        onProfile: () => setState(() => tab = 3),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: tab == 2 ? 672 : 448),
          child: tab == 2
              ? PatientsPage(repository: repo)
              : ExpertProfilePage(repository: repo),
        ),
      ),
      bottomNavigationBar: ExpertDirectoryNavigation(
        selected: tab,
        onSelected: (i) {
          if (i < 2) {
            Navigator.pushNamed(
              context,
              i == 0 ? '/ahli-gizi/home' : '/ahli-gizi/jadwal',
            );
          } else {
            setState(() => tab = i);
          }
        },
      ),
    ),
  );
}

class PatientsPage extends StatelessWidget {
  const PatientsPage({super.key, required this.repository});
  final ExpertRepository repository;
  @override
  Widget build(BuildContext context) => PatientDirectory(
    repository: repository,
    onOpen: (p) async {
      await Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) => p.published && !p.needsResume
              ? ResumeViewPage(
                  repository: repository,
                  patient: p,
                  session: p.latest,
                )
              : PatientDetailPage(repository: repository, patient: p),
        ),
      );
    },
  );
}
