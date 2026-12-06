import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../core/design_tokens.dart';
import '../data/expert_repository.dart';
import '../data/in_memory_expert_repository.dart';
import '../models/expert_models.dart';

const _asset = 'assets/images/expert/';
const _muted = NutriCareColors.textSecondary;
const _ink = NutriCareColors.textPrimary;
const _forest = NutriCareColors.forest;
const _small = TextStyle(
  fontFamily: 'Manrope',
  fontSize: 13,
  height: 18 / 13,
  fontWeight: FontWeight.w500,
  color: _muted,
);

/// Original exported SVGs keep their intrinsic Figma dimensions.
Widget _svg(String file) => SvgPicture.asset('$_asset$file');

class ExpertDirectoryHeader extends StatefulWidget
    implements PreferredSizeWidget {
  const ExpertDirectoryHeader({
    super.key,
    required this.repository,
    required this.title,
    required this.onProfile,
    this.showProfile = true,
  });
  final ExpertRepository repository;
  final String title;
  final VoidCallback onProfile;
  final bool showProfile;
  @override
  Size get preferredSize => const Size.fromHeight(56);
  @override
  State<ExpertDirectoryHeader> createState() => _ExpertDirectoryHeaderState();
}

class _ExpertDirectoryHeaderState extends State<ExpertDirectoryHeader> {
  late final Future<ExpertRow> profile = widget.repository.profile();
  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    child: SafeArea(
      bottom: false,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 672),
          child: SizedBox(
            height: 56,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: _forest,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    alignment: Alignment.center,
                    child: _svg('c6617.svg'),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'AHLI GIZI',
                          style: TextStyle(
                            fontFamily: 'Manrope',
                            fontSize: 11,
                            height: 1,
                            fontWeight: FontWeight.w700,
                            letterSpacing: .88,
                            color: _muted,
                          ),
                        ),
                        Text(
                          widget.title,
                          style: NutriCareText.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  SizedBox(
                    width: 48,
                    height: 48,
                    child: IconButton(
                      tooltip: 'Notifikasi',
                      onPressed: () =>
                          Navigator.pushNamed(context, '/ahli-gizi/notifikasi'),
                      icon: _svg('7ec19.svg'),
                    ),
                  ),
                  if (widget.showProfile) const SizedBox(width: 4),
                  if (widget.showProfile)
                    SizedBox(
                      width: 48,
                      height: 48,
                      child: IconButton(
                        tooltip: 'Profil ahli gizi',
                        onPressed: widget.onProfile,
                        icon: FutureBuilder<ExpertRow>(
                          future: profile,
                          builder: (context, snapshot) {
                            final photo = snapshot.data?['foto_url'] as String?;
                            return Container(
                              width: 32,
                              height: 32,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: NutriCareColors.mist.withValues(
                                      alpha: .6,
                                    ),
                                    spreadRadius: 2,
                                  ),
                                ],
                              ),
                              child: ClipOval(
                                child: photo != null && photo.isNotEmpty
                                    ? Image.network(
                                        photo,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, _, _) =>
                                            const Icon(Icons.person_outline),
                                      )
                                    : widget.repository
                                          is MemoryExpertRepository
                                    ? Image.asset(
                                        '${_asset}96e3a.png',
                                        fit: BoxFit.cover,
                                      )
                                    : const ColoredBox(
                                        color: NutriCareColors.surfaceSubtle,
                                        child: Icon(Icons.person_outline),
                                      ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class ExpertDirectoryNavigation extends StatelessWidget {
  const ExpertDirectoryNavigation({
    super.key,
    required this.selected,
    required this.onSelected,
  });
  final int selected;
  final ValueChanged<int> onSelected;
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      boxShadow: [
        BoxShadow(
          color: Color(0x141C2B28),
          offset: Offset(0, -2),
          blurRadius: 18,
        ),
      ],
    ),
    child: SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: SizedBox(
          height: 64,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 448),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Row(
                  children: [
                    for (var i = 0; i < 4; i++)
                      Expanded(
                        child: Semantics(
                          selected: selected == i,
                          button: true,
                          child: InkWell(
                            onTap: () => onSelected(i),
                            borderRadius: BorderRadius.circular(16),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                _svg(
                                  [
                                    'c3823.svg',
                                    '757b4.svg',
                                    selected == 3 ? '4d5e5.svg' : 'ff6fc.svg',
                                    selected == 3 ? '1d886.svg' : '102dd.svg',
                                  ][i],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  ['Home', 'Jadwal', 'Pasien', 'Profile'][i],
                                  style: TextStyle(
                                    fontFamily: 'Manrope',
                                    fontSize: 11,
                                    height: 16 / 11,
                                    fontWeight: FontWeight.w700,
                                    color: selected == i ? _forest : _muted,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Container(
                                  width: 4,
                                  height: 4,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: selected == i
                                        ? _forest
                                        : Colors.transparent,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class PatientDirectory extends StatefulWidget {
  const PatientDirectory({
    super.key,
    required this.repository,
    required this.onOpen,
  });
  final ExpertRepository repository;
  final Future<void> Function(ExpertPatient) onOpen;
  @override
  State<PatientDirectory> createState() => _PatientDirectoryState();
}

class _PatientDirectoryState extends State<PatientDirectory> {
  late Future<List<ExpertPatient>> future = widget.repository.patients();
  String query = '';
  int filter = 0;
  Future<void> refresh() async {
    final next = widget.repository.patients();
    setState(() {
      future = next;
    });
    await next;
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<List<ExpertPatient>>(
    future: future,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Daftar pasien belum dapat dimuat.'),
              TextButton(onPressed: refresh, child: const Text('Coba lagi')),
            ],
          ),
        );
      }
      if (!snapshot.hasData) {
        return const Center(child: CircularProgressIndicator());
      }
      final patients = snapshot.data!;
      final visible = patients
          .where(
            (p) =>
                (p.name.toLowerCase().contains(query.toLowerCase()) ||
                    p.nrp.contains(query)) &&
                (filter == 0 || (filter == 1 ? p.needsResume : p.published)),
          )
          .toList();
      final pending = patients
          .expand((p) => p.sessions)
          .where(
            (s) =>
                s['status'] == 'selesai' &&
                (s['resume'] as ExpertRow?)?['status'] != 'terbit',
          )
          .length;
      return RefreshIndicator(
        onRefresh: refresh,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 36),
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            Row(
              children: [
                Expanded(
                  child: _summary(
                    '${patients.length}',
                    'Mahasiswa terdaftar',
                    false,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _summary('$pending', 'Sesi perlu resume', true),
                ),
              ],
            ),
            const SizedBox(height: 24),
            SizedBox(
              height: 48,
              child: TextField(
                style: const TextStyle(
                  fontFamily: 'Manrope',
                  fontSize: 15,
                  color: _ink,
                ),
                decoration: InputDecoration(
                  hintText: 'Cari nama atau NRP',
                  hintStyle: const TextStyle(
                    fontFamily: 'Manrope',
                    fontSize: 15,
                    fontWeight: FontWeight.w400,
                    color: _muted,
                  ),
                  filled: true,
                  fillColor: NutriCareColors.surfaceSubtle,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 13,
                  ),
                  prefixIcon: Padding(
                    padding: const EdgeInsets.only(left: 16, right: 10),
                    child: _svg('f5630.svg'),
                  ),
                  prefixIconConstraints: const BoxConstraints(
                    minWidth: 44,
                    maxWidth: 44,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(999),
                    borderSide: BorderSide.none,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(999),
                    borderSide: BorderSide.none,
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(999),
                    borderSide: const BorderSide(color: NutriCareColors.sage),
                  ),
                ),
                onChanged: (v) => setState(() => query = v),
              ),
            ),
            const SizedBox(height: 12),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  children: [
                    for (var i = 0; i < 3; i++)
                      Padding(
                        padding: EdgeInsets.only(right: i == 2 ? 0 : 8),
                        child: Semantics(
                          selected: filter == i,
                          button: true,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(999),
                            onTap: () => setState(() => filter = i),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: filter == i ? _forest : Colors.white,
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: filter == i
                                      ? _forest
                                      : NutriCareColors.border,
                                ),
                              ),
                              child: Text(
                                i == 1 && filter == 1
                                    ? 'Perlu Resume'
                                    : ['Semua', 'Perlu resume', 'Selesai'][i],
                                style: _small.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: filter == i ? Colors.white : _muted,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            if (visible.isEmpty)
              const Padding(
                padding: EdgeInsets.all(16),
                child: Text('Belum ada pasien yang sesuai.', style: _small),
              ),
            for (var i = 0; i < visible.length; i++)
              Padding(
                padding: EdgeInsets.only(
                  bottom: i == visible.length - 1 ? 0 : 16,
                ),
                child: _PatientCard(
                  patient: visible[i],
                  onOpen: () async {
                    await widget.onOpen(visible[i]);
                    if (mounted) await refresh();
                  },
                ),
              ),
          ],
        ),
      );
    },
  );
}

Widget _summary(String value, String label, bool warning) => Container(
  height: 82,
  padding: const EdgeInsets.all(16),
  decoration: BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(24),
  ),
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      Text(
        value,
        style: NutriCareText.heading1.copyWith(
          color: warning ? NutriCareColors.warning : _ink,
        ),
      ),
      Text(label, style: _small, maxLines: 1, overflow: TextOverflow.ellipsis),
    ],
  ),
);

class _PatientCard extends StatelessWidget {
  const _PatientCard({required this.patient, required this.onOpen});
  final ExpertPatient patient;
  final VoidCallback onOpen;
  @override
  Widget build(BuildContext context) {
    final needs = patient.needsResume;
    final published = patient.published && !needs;
    final tone = needs
        ? NutriCareColors.warning
        : published
        ? NutriCareColors.leaf
        : _forest;
    final label = needs
        ? 'Perlu resume'
        : published
        ? 'Resume terbit'
        : 'Terkonfirmasi';
    final date = DateTime.parse(
      (patient.latest['schedule'] as ExpertRow)['tanggal'] as String,
    );
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    final dateText =
        'Sesi terakhir: ${date.day} ${months[date.month - 1]}${published ? '\n' : ' '}${date.year}';
    final avatar = patient.profile['foto_url'] as String?;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: needs
                    ? NutriCareColors.wheat
                    : NutriCareColors.surfaceSubtle,
                backgroundImage: avatar != null ? NetworkImage(avatar) : null,
                child: avatar == null
                    ? Text(
                        patient.name
                            .split(' ')
                            .take(2)
                            .map((w) => w.isEmpty ? '' : w[0])
                            .join(),
                        style: NutriCareText.title.copyWith(
                          color: published ? _forest : _ink,
                        ),
                      )
                    : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        patient.name,
                        style: NutriCareText.title,
                        maxLines: 2,
                      ),
                      Text(
                        'NRP ${patient.nrp}',
                        style: _small,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 4),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: tone.withValues(alpha: .15),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: tone,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      label,
                      style: _small.copyWith(
                        fontWeight: FontWeight.w600,
                        color: tone,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(height: 1, thickness: 1, color: Color(0x99CED4D3)),
          const SizedBox(height: 16),
          Row(
            children: [
              _svg('0eedc.svg'),
              const SizedBox(width: 8),
              Expanded(child: Text(dateText, style: _small)),
              const SizedBox(width: 12),
              Material(
                color: published ? Colors.white : _forest,
                shape: StadiumBorder(
                  side: published
                      ? const BorderSide(color: NutriCareColors.border)
                      : BorderSide.none,
                ),
                child: InkWell(
                  onTap: onOpen,
                  customBorder: const StadiumBorder(),
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: published ? 17 : 16,
                      vertical: published ? 9 : 8,
                    ),
                    child: Text(
                      published ? 'Lihat resume' : 'Buka detail',
                      style: TextStyle(
                        fontFamily: 'Manrope',
                        fontSize: 15,
                        height: 20 / 15,
                        fontWeight: FontWeight.w700,
                        color: published ? _ink : Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
