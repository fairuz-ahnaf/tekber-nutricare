import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../core/design_tokens.dart';
import '../../auth/theme/auth_theme.dart';
import '../data/expert_repository.dart';
import '../data/in_memory_expert_repository.dart';
import '../models/expert_models.dart';

const forest = NutriCareColors.forest,
    muted = NutriCareColors.textSecondary,
    ink = NutriCareColors.textPrimary;
const subtle = NutriCareColors.surfaceSubtle, leaf = NutriCareColors.leaf;
const mint = Color(0xFFC6EAE0),
    mintLight = Color(0xFFE6F7F2),
    teal = Color(0xFF2C655A);
const bodyText = TextStyle(
  letterSpacing: 0,
  fontWeight: FontWeight.w400,
  fontFamily: 'Manrope',
  fontSize: 15,
  height: 22 / 15,
  color: ink,
);
const captionText = TextStyle(
  letterSpacing: 0,
  fontFamily: 'Manrope',
  fontSize: 13,
  height: 18 / 13,
  fontWeight: FontWeight.w500,
  color: muted,
);
const titleText = TextStyle(
  fontFamily: 'Manrope',
  fontSize: 17,
  height: 24 / 17,
  fontWeight: FontWeight.w600,
  letterSpacing: 0,
  color: ink,
);
const dividerColor = Color(0x99CED4D3);
bool isPreview(ExpertRepository repository) =>
    repository is MemoryExpertRepository;
Widget designIcon(String name) =>
    SvgPicture.asset('assets/images/expert/$name');
String grouped(num n) => n.round().toString().replaceAllMapped(
  RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
  (m) => '${m[1]}.',
);
String displayDate(Object? value, {bool year = true}) {
  final d = DateTime.tryParse('$value');
  if (d == null) return '-';
  const m = [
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
  return '${d.day} ${m[d.month - 1]}${year ? ' ${d.year}' : ''}';
}

void message(BuildContext context, String text) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
String friendlyError(Object error) => error is StateError
    ? error.message
    : 'Data belum dapat diproses. Periksa koneksi dan izin akun, lalu coba lagi.';

class ExpertScaffold extends StatelessWidget {
  const ExpertScaffold({
    super.key,
    required this.title,
    required this.child,
    this.subtitle,
    this.trailing,
    this.greenHeader = false,
    this.headerHeight = 56,
  });
  final String title;
  final Widget child;
  final String? subtitle;
  final Widget? trailing;
  final bool greenHeader;
  final double headerHeight;
  @override
  Widget build(BuildContext context) => AuthTheme(
    builder: (context) => Scaffold(
      appBar: PreferredSize(
        preferredSize: Size.fromHeight(headerHeight),
        child: Material(
          color: Colors.white,
          child: SafeArea(
            bottom: false,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 672),
                child: SizedBox(
                  height: headerHeight,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 40,
                          height: 48,
                          child: Transform.translate(
                            offset: const Offset(-8, 0),
                            child: IconButton(
                              tooltip: 'Kembali',
                              onPressed: () => Navigator.maybePop(context),
                              icon: designIcon(
                                greenHeader ? '622f5.svg' : 'f30ba.svg',
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                title,
                                style: titleText.copyWith(
                                  fontSize: greenHeader ? 20 : 17,
                                  height: greenHeader ? 28 / 20 : 24 / 17,
                                  color: greenHeader ? teal : ink,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              if (subtitle != null)
                                Text(
                                  subtitle!,
                                  style: captionText,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                            ],
                          ),
                        ),
                        ?trailing,
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 672),
          child: child,
        ),
      ),
    ),
  );
}

class DesignCard extends StatelessWidget {
  const DesignCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.border = false,
    this.shadow = false,
  });
  final Widget child;
  final EdgeInsets padding;
  final bool border, shadow;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: padding,
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(24),
      border: border ? Border.all(color: dividerColor) : null,
      boxShadow: shadow
          ? const [
              BoxShadow(
                color: Color(0x0A1C2B28),
                offset: Offset(0, 4),
                blurRadius: 16,
                spreadRadius: -2,
              ),
            ]
          : null,
    ),
    child: child,
  );
}

class DesignButton extends StatelessWidget {
  const DesignButton({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.outlined = false,
    this.color = forest,
    this.textColor,
    this.height = 52,
  });
  final String label;
  final VoidCallback? onTap;
  final Widget? icon;
  final bool outlined;
  final Color color;
  final Color? textColor;
  final double height;
  @override
  Widget build(BuildContext context) => Material(
    color: onTap == null
        ? NutriCareColors.disabledBg
        : outlined
        ? (color == NutriCareColors.error
              ? NutriCareColors.appBg
              : Colors.white)
        : color,
    shape: StadiumBorder(
      side: outlined
          ? BorderSide(color: color == forest ? NutriCareColors.border : color)
          : BorderSide.none,
    ),
    child: InkWell(
      onTap: onTap,
      customBorder: const StadiumBorder(),
      child: Container(
        constraints: BoxConstraints(minHeight: height),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) ...[icon!, const SizedBox(width: 8)],
            Flexible(
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontSize: 15,
                  height: 20 / 15,
                  fontWeight: FontWeight.w700,
                  color: onTap == null
                      ? NutriCareColors.disabledText
                      : textColor ?? (outlined ? ink : Colors.white),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

Widget designPill(
  String text, {
  Color background = subtle,
  Color color = forest,
  Widget? icon,
  EdgeInsets padding = const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
}) => Container(
  padding: padding,
  decoration: BoxDecoration(
    color: background,
    borderRadius: BorderRadius.circular(999),
  ),
  child: Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      if (icon != null) ...[icon, const SizedBox(width: 4)],
      Flexible(
        child: Text(
          text,
          style: captionText.copyWith(
            color: color,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    ],
  ),
);
Widget rule() => const Divider(height: 1, thickness: 1, color: dividerColor);
Widget profilePhoto(
  ExpertRow p, {
  required double size,
  String? fallbackAsset,
  double radius = 999,
}) {
  final url = p['foto_url'] as String?;
  final asset = p['foto_asset'] as String? ?? fallbackAsset;
  return ClipRRect(
    borderRadius: BorderRadius.circular(radius),
    child: SizedBox(
      width: size,
      height: size,
      child: url != null && url.isNotEmpty
          ? Image.network(
              url,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => const Icon(Icons.person_outline),
            )
          : asset != null
          ? Image.asset('assets/images/expert/$asset', fit: BoxFit.cover)
          : const ColoredBox(color: subtle, child: Icon(Icons.person_outline)),
    ),
  );
}

class ExpertLoad<T> extends StatefulWidget {
  const ExpertLoad({super.key, required this.load, required this.builder});
  final Future<T> Function() load;
  final Widget Function(T, VoidCallback) builder;
  @override
  State<ExpertLoad<T>> createState() => _ExpertLoadState<T>();
}

class _ExpertLoadState<T> extends State<ExpertLoad<T>> {
  late Future<T> future = widget.load();
  void reload() {
    if (mounted) {
      setState(() {
        future = widget.load();
      });
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<T>(
    future: future,
    builder: (context, s) {
      if (s.hasError) {
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(friendlyError(s.error!)),
                TextButton(onPressed: reload, child: const Text('Coba lagi')),
              ],
            ),
          ),
        );
      }
      if (!s.hasData) return const Center(child: CircularProgressIndicator());
      return widget.builder(s.data as T, reload);
    },
  );
}
