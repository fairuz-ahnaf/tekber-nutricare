// Dibuat oleh M Erfan Zidni NRP 5026241177
//
// Login Akun (Mahasiswa) - desain 03-masuk.html, CRUD: Read.
// Masuk dengan email + kata sandi lewat Supabase Auth, lalu ke Pilih Peran Akun.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/app_routes.dart';
import '../../../core/design_tokens.dart';
import '../providers/auth_provider.dart';
import '../theme/auth_theme.dart';
import '../utils/auth_validators.dart';
import '../widgets/auth_text_field.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/loading_button.dart';
import 'forgot_password_screen.dart';
import 'register_screen.dart';
import 'role_selection_screen.dart';
import '../../../core/app_config.dart';
import '../../../core/supabase_config.dart';
import '../../consultation/data/supabase_expert_repository.dart';
import '../../consultation/pages/expert_home_page.dart';
import '../widgets/expert_auth_widgets.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, this.expert = false});
  final bool expert;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    final error = await context.read<AuthProvider>().login(
      email: _emailController.text,
      password: _passwordController.text,
    );
    if (!mounted) return;
    if (error != null) {
      showAuthMessage(context, error);
      return;
    }
    _passwordController.clear();
    if (widget.expert) {
      try {
        if (AppConfig.useSupabase) {
          await SupabaseExpertRepository(supabase).requireExpert();
        }
        if (!mounted) return;
        Navigator.pushReplacement(
          context,
          MaterialPageRoute<void>(
            settings: const RouteSettings(name: '/ahli-gizi/home'),
            builder: (_) => const ExpertHomePage(),
          ),
        );
      } catch (_) {
        if (!mounted) return;
        await context.read<AuthProvider>().logout();
        if (mounted) {
          showAuthMessage(
            context,
            'Akun ini belum terdaftar sebagai ahli gizi aktif.',
          );
        }
      }
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => const RoleSelectionScreen()),
    );
  }

  void _openForgotPassword() {
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) =>
            ForgotPasswordScreen(
              initialEmail: _emailController.text.trim(),
              expert: widget.expert,
            ),
      ),
    );
  }

  void _openRegister() {
    Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => const RegisterScreen()),
    );
  }

  void _openAhliGiziLogin() =>
      Navigator.pushNamed(context, AppRoutes.loginAhliGizi);

  @override
  Widget build(BuildContext context) => AuthTheme(builder: _buildScreen);

  Widget _buildScreen(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    final isLoading = context.watch<AuthProvider>().isLoading;

    return Scaffold(
      appBar: AppBar(title: Text(widget.expert ? 'Masuk Ahli Gizi' : 'Masuk')),
      body: Form(
        key: _formKey,
        child: AutofillGroup(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            children: [
              if (!widget.expert)
                const Align(
                  alignment: Alignment.centerLeft,
                  child: _StudentChip(),
                ),
              const SizedBox(height: 8),
              Text(
                widget.expert ? 'Masuk sebagai Ahli Gizi' : 'Selamat datang kembali',
                style: textTheme.headlineSmall,
              ),
              const SizedBox(height: 4),
              Text(
                widget.expert
                    ? 'Akses jadwal konsultasi, Food Diary pasien, dan terbitkan resume diet mahasiswa ITS.'
                    : 'Masuk dengan email myITS atau username untuk melanjutkan pemantauan gizimu.',
                style: textTheme.bodyLarge?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 24),
              AuthCard(
                children: [
                  AuthTextField(
                    label: widget.expert ? 'Email profesional' : 'Email / Username',
                    trailingHint: widget.expert ? 'Akun ahli gizi' : 'NRP / Akun kampus',
                    controller: _emailController,
                    prefixIcon: Icons.alternate_email,
                    hintText: 'contoh: raka.21@student.its.ac.id',
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.email],
                    validator: AuthValidators.loginEmail,
                  ),
                  const SizedBox(height: 16),
                  AuthTextField(
                    label: 'Kata sandi',
                    controller: _passwordController,
                    prefixIcon: Icons.lock_outline,
                    hintText: 'Minimal 8 karakter',
                    isPassword: true,
                    textInputAction: TextInputAction.done,
                    autofillHints: const [AutofillHints.password],
                    validator: AuthValidators.loginPassword,
                    onFieldSubmitted: (_) => _submit(),
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: _openForgotPassword,
                      child: const Text('Lupa kata sandi?'),
                    ),
                  ),
                  LoadingButton(
                    label: 'Masuk',
                    icon: Icons.arrow_forward,
                    isLoading: isLoading,
                    onPressed: _submit,
                  ),
                  const SizedBox(height: 20),
                  if (!widget.expert)
                    const OrDivider(label: 'atau masuk lebih cepat'),
                  const SizedBox(height: 20),
                  if (!widget.expert)
                    _SsoButton(
                      onPressed: () => showAuthMessage(
                        context,
                        'Masuk dengan myITS SSO belum tersedia. Gunakan email dan kata sandi.',
                      ),
                    ),
                  const SizedBox(height: 16),
                  widget.expert ? const ExpertAdminNote() : const TipsCard(),
                ],
              ),
              const SizedBox(height: 8),
              if (!widget.expert)
                Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      'Bukan mahasiswa?',
                      style: textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    TextButton(
                      onPressed: _openAhliGiziLogin,
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(child: Text('Masuk sebagai Ahli Gizi')),
                          SizedBox(width: 2),
                          Icon(Icons.north_east, size: 14),
                        ],
                      ),
                    ),
                  ],
                ),
              if (!widget.expert)
                TextLinkRow(
                  text: 'Belum punya akun NutriCare?',
                  linkLabel: 'Daftar akun baru',
                  onTap: _openRegister,
                ),
              const SizedBox(height: 16),
              const PrivacyNote(),
            ],
          ),
        ),
      ),
    );
  }
}

class _StudentChip extends StatelessWidget {
  const _StudentChip();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.school_outlined, size: 18, color: colors.primary),
          const SizedBox(width: 4),
          Text(
            'Mahasiswa ITS',
            style: textTheme.bodySmall?.copyWith(
              color: colors.onSurfaceVariant,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _SsoButton extends StatelessWidget {
  const _SsoButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;

    return SizedBox(
      height: 48,
      child: Material(
        color: colors.surfaceContainerLow,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 24,
                height: 24,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: NutriCareColors.info,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  'ITS',
                  style: textTheme.labelSmall?.copyWith(
                    color: Colors.white,
                    fontSize: 8,
                    letterSpacing: 0,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Flexible(
                child: Text(
                  'Masuk dengan akun myITS SSO',
                  style: textTheme.labelLarge,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
// -----------------------------------------------------------------------------