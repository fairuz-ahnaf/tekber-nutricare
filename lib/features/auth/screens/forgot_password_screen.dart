// Dibuat oleh M Erfan Zidni NRP 5026241177
//
// Lupa Password (Mahasiswa) - desain 06-lupa-password.html, CRUD: Create, Read.
// Meminta Supabase Auth mengirim kode OTP ke email, lalu ke halaman Kode OTP.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../theme/auth_theme.dart';
import '../utils/auth_validators.dart';
import '../widgets/auth_text_field.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/loading_button.dart';
import '../widgets/expert_auth_widgets.dart';
import 'otp_screen.dart';
import 'register_screen.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({
    super.key,
    this.initialEmail = '',
    this.expert = false,
  });

  /// true = alur Ahli Gizi (teks profesional, tanpa tautan daftar akun).
  final bool expert;

  /// Email yang sudah diketik di halaman Masuk, supaya tidak perlu diketik ulang.
  final String initialEmail;

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _emailController = TextEditingController(text: widget.initialEmail);

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    final error = await context.read<AuthProvider>().sendResetCode(_emailController.text);
    if (!mounted) return;
    if (error != null) {
      showAuthMessage(context, error);
      return;
    }
    Navigator.push(context, MaterialPageRoute<void>(builder: (_) => OtpScreen(expert: widget.expert)));
  }

  @override
  Widget build(BuildContext context) => AuthTheme(builder: _buildScreen);

  Widget _buildScreen(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    final isLoading = context.watch<AuthProvider>().isLoading;

    return Scaffold(
      appBar: AppBar(title: const Text('Lupa Password')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            Text(
              widget.expert
                  ? 'Masukkan email profesionalmu. Kami kirim kode OTP untuk kembali mengakses jadwal dan data pasien.'
                  : 'Masukkan email atau username kampusmu. Kami kirim kode OTP untuk melanjutkan '
                        'pemantauan gizimu.',
              style: textTheme.bodyLarge?.copyWith(color: colors.onSurfaceVariant),
            ),
            const SizedBox(height: 24),
            AuthCard(
              children: [
                AuthTextField(
                  label: 'Email / Username',
                  trailingHint: 'Email anda',
                  controller: _emailController,
                  prefixIcon: Icons.alternate_email,
                  hintText: 'contoh: raka.21@student.its.ac.id',
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.done,
                  autofillHints: const [AutofillHints.email],
                  validator: AuthValidators.loginEmail,
                  onFieldSubmitted: (_) => _submit(),
                ),
                const SizedBox(height: 16),
                LoadingButton(
                  label: 'Continue',
                  icon: Icons.arrow_forward,
                  isLoading: isLoading,
                  onPressed: _submit,
                ),
                const SizedBox(height: 20),
                const OrDivider(),
                const SizedBox(height: 20),
                widget.expert ? const ExpertHelpCard() : const TipsCard(),
              ],
            ),
            const SizedBox(height: 32),
            if (!widget.expert)
            TextLinkRow(
              text: 'Belum punya akun NutriCare?',
              linkLabel: 'Daftar akun baru',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute<void>(builder: (_) => const RegisterScreen()),
              ),
            ),
            const SizedBox(height: 16),
            const PrivacyNote(),
          ],
        ),
      ),
    );
  }
}
// -----------------------------------------------------------------------------