// Dibuat oleh M Erfan Zidni NRP 5026241177
//
// Atur Ulang Kata Sandi (Mahasiswa) - desain 08-buat-kata-sandi-baru.html,
// CRUD: Update. Menyimpan kata sandi baru setelah kode OTP terverifikasi,
// keluar dari sesi, lalu kembali ke halaman Masuk.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/app_routes.dart';
import '../providers/auth_provider.dart';
import '../theme/auth_theme.dart';
import '../utils/auth_validators.dart';
import '../widgets/auth_text_field.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/loading_button.dart';
import '../widgets/password_strength_meter.dart';

class NewPasswordScreen extends StatefulWidget {
  const NewPasswordScreen({super.key, this.expert = false});

  /// true = alur Ahli Gizi: setelah disimpan kembali ke Masuk Ahli Gizi.
  final bool expert;

  @override
  State<NewPasswordScreen> createState() => _NewPasswordScreenState();
}

class _NewPasswordScreenState extends State<NewPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  late AuthProvider _auth;
  bool _saved = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _auth = context.read<AuthProvider>();
  }

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    final error = await _auth.saveNewPassword(_passwordController.text);
    if (!mounted) return;
    if (error != null) {
      showAuthMessage(context, error);
      return;
    }
    _saved = true;
    final messenger = ScaffoldMessenger.of(context);
    Navigator.popUntil(
      context,
      (route) =>
          route.isFirst ||
          (widget.expert && route.settings.name == AppRoutes.loginAhliGizi),
    );
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('Kata sandi berhasil diubah. Silakan masuk dengan kata sandi baru.'),
        ),
      );
  }

  @override
  Widget build(BuildContext context) => AuthTheme(builder: _buildScreen);

  Widget _buildScreen(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    final isLoading = context.watch<AuthProvider>().isLoading;
    final labelStyle = textTheme.bodyLarge;

    return PopScope(
      // Verifikasi OTP membuka sesi sementara; batal di sini berarti keluar.
      onPopInvokedWithResult: (didPop, _) {
        if (didPop && !_saved) _auth.logout();
      },
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: colors.surfaceContainerLowest,
          title: const Text('Atur ulang kata sandi'),
        ),
        body: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
            children: [
              Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: colors.tertiary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.check_circle_outline, size: 18, color: colors.tertiary),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          'Kode OTP terverifikasi',
                          style: textTheme.bodySmall?.copyWith(
                            color: colors.tertiary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Center(
                child: Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(color: colors.surfaceContainerLow, shape: BoxShape.circle),
                  child: Icon(Icons.key_outlined, size: 22, color: colors.primary),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Buat kata sandi baru',
                textAlign: TextAlign.center,
                style: textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              Text(
                'Pastikan kata sandi baru mudah kamu ingat, tapi tetap aman.',
                textAlign: TextAlign.center,
                style: textTheme.bodyLarge?.copyWith(color: colors.onSurfaceVariant),
              ),
              const SizedBox(height: 24),
              AuthCard(
                children: [
                  AuthTextField(
                    label: 'Kata sandi baru',
                    controller: _passwordController,
                    fieldStyle: AuthFieldStyle.outlined,
                    labelStyle: labelStyle,
                    hintText: 'Masukkan kata sandi baru',
                    isPassword: true,
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.newPassword],
                    validator: AuthValidators.newPassword,
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 20),
                  PasswordStrengthMeter(password: _passwordController.text),
                  const SizedBox(height: 20),
                  AuthTextField(
                    label: 'Konfirmasi kata sandi baru',
                    controller: _confirmController,
                    fieldStyle: AuthFieldStyle.outlined,
                    labelStyle: labelStyle,
                    hintText: 'Ulangi kata sandi baru',
                    isPassword: true,
                    textInputAction: TextInputAction.done,
                    validator: (value) =>
                        AuthValidators.confirmPassword(value, _passwordController.text),
                    onFieldSubmitted: (_) => _submit(),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              LoadingButton(label: 'Simpan kata sandi', isLoading: isLoading, onPressed: _submit),
              const SizedBox(height: 12),
              Text(
                'Setelah disimpan, kamu akan diarahkan ke halaman Masuk.',
                textAlign: TextAlign.center,
                style: textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                  fontWeight: FontWeight.w400,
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