import '../../../../data/providers/repository_providers.dart';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/eldermed_button.dart';
import '../../../../core/widgets/eldermed_header.dart';
import '../../../../core/widgets/eldermed_logo.dart';
import '../../../../core/widgets/eldermed_text_field.dart';
import '../../../../domain/enums/user_role.dart';
import '../providers/auth_controller.dart';
import '../widgets/demo_login_section.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _identifierController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;

  @override
  void dispose() {
    _identifierController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submitLogin() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    await ref
        .read(authControllerProvider.notifier)
        .login(
          identifier: _identifierController.text,
          password: _passwordController.text,
        );
  }

  Future<void> _handleDemoLogin(UserRole role) async {
    FocusScope.of(context).unfocus();
    await ref.read(authControllerProvider.notifier).demoLogin(role);
  }

  void _openForgotPasswordSheet() {
    final resetController = TextEditingController(
      text: _identifierController.text.trim(),
    );
    final resetFormKey = GlobalKey<FormState>();

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppSpacing.radiusXl),
        ),
      ),
      builder: (sheetContext) {
        bool isSubmitting = false;
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.lg,
                AppSpacing.lg,
                MediaQuery.of(context).viewInsets.bottom + AppSpacing.xl,
              ),
              child: Form(
                key: resetFormKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 44,
                        height: 5,
                        decoration: BoxDecoration(
                          color: AppColors.border,
                          borderRadius: BorderRadius.circular(99),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Text(
                      'Atur Ulang Kata Sandi',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Masukkan email akun untuk menerima tautan pengaturan ulang kata sandi.',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    ElderMedTextField(
                      label: 'Email akun',
                      controller: resetController,
                      hintText: 'contoh: sari.wijaya@eldermed.id',
                      prefixIcon: Icons.mark_email_read_outlined,
                      keyboardType: TextInputType.emailAddress,
                      validator: AppValidators.emailOrPhone,
                      isRequired: true,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    ElderMedButton(
                      label: 'Kirim Instruksi Reset',
                      icon: Icons.send_rounded,
                      isLoading: isSubmitting,
                      onPressed: () async {
                        if (!resetFormKey.currentState!.validate()) return;
                        setSheetState(() => isSubmitting = true);
                        try {
                          final msg = await ref
                              .read(authControllerProvider.notifier)
                              .requestPasswordReset(
                                resetController.text.trim(),
                              );
                          if (context.mounted) {
                            Navigator.of(context).pop();
                          }
                          if (mounted) {
                            ScaffoldMessenger.of(this.context).showSnackBar(
                              SnackBar(
                                backgroundColor: AppColors.safeAccent,
                                content: Text(msg),
                              ),
                            );
                          }
                        } catch (e) {
                          if (context.mounted) {
                            setSheetState(() => isSubmitting = false);
                          }
                          if (mounted) {
                            ScaffoldMessenger.of(this.context).showSnackBar(
                              SnackBar(content: Text(e.toString())),
                            );
                          }
                        }
                      },
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    ).whenComplete(resetController.dispose);
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authControllerProvider);

    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      body: SingleChildScrollView(
        child: Column(
          children: [
            ElderMedHeader(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.lg,
                AppSpacing.lg,
                AppSpacing.xl,
              ),
              child: Column(
                children: [
                  const ElderMedLogo(size: 84, onDarkHeader: true),
                  const SizedBox(height: AppSpacing.md),
                  const Text(
                    'ElderMed',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Pendamping Jadwal & Informasi Obat Lansia',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      color: Colors.white.withValues(alpha: 0.92),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    alignment: WrapAlignment.center,
                    children: const [
                      _HeaderFeatureChip(
                        icon: Icons.document_scanner_outlined,
                        label: 'Scan 1 Kemasan',
                      ),
                      _HeaderFeatureChip(
                        icon: Icons.volume_up_outlined,
                        label: 'Suara TTS',
                      ),
                      _HeaderFeatureChip(
                        icon: Icons.notifications_active_outlined,
                        label: 'Pengingat 15 Menit',
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.lg,
                AppSpacing.lg,
                AppSpacing.xxl,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Login Card
                  Container(
                    padding: AppSpacing.cardPadding,
                    decoration: BoxDecoration(
                      color: AppColors.cardBg,
                      borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Masuk ke Akun',
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Gunakan email atau nomor HP yang sudah terdaftar.',
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          if (authState.errorMessage != null) ...[
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: AppColors.dangerBg,
                                borderRadius: BorderRadius.circular(
                                  AppSpacing.radiusMd,
                                ),
                                border: Border.all(
                                  color: AppColors.dangerAccent.withValues(
                                    alpha: 0.35,
                                  ),
                                ),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Icon(
                                    Icons.error_outline_rounded,
                                    color: AppColors.dangerAccent,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      authState.errorMessage!,
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w500,
                                        color: AppColors.dangerText,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: AppSpacing.md),
                          ],
                          ElderMedTextField(
                            label: 'Email atau Nomor HP',
                            controller: _identifierController,
                            hintText: 'sari.wijaya@eldermed.id / 0812...',
                            prefixIcon: Icons.person_outline_rounded,
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.next,
                            validator: AppValidators.emailOrPhone,
                            autofillHints: const [AutofillHints.username],
                            isRequired: true,
                          ),
                          const SizedBox(height: AppSpacing.md),
                          ElderMedTextField(
                            label: 'Kata Sandi',
                            controller: _passwordController,
                            hintText: 'Masukkan kata sandi Anda',
                            prefixIcon: Icons.lock_outline_rounded,
                            obscureText: _obscurePassword,
                            textInputAction: TextInputAction.done,
                            validator: AppValidators.password,
                            onFieldSubmitted: (_) => _submitLogin(),
                            autofillHints: const [AutofillHints.password],
                            isRequired: true,
                            suffixIcon: IconButton(
                              tooltip: _obscurePassword
                                  ? 'Tampilkan kata sandi'
                                  : 'Sembunyikan kata sandi',
                              constraints: const BoxConstraints(
                                minWidth: AppSpacing.minTouchTarget,
                                minHeight: AppSpacing.minTouchTarget,
                              ),
                              onPressed: () {
                                setState(() {
                                  _obscurePassword = !_obscurePassword;
                                });
                              },
                              icon: Icon(
                                _obscurePassword
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Row(
                            children: [
                              if (ref.watch(offlineDemoProvider))
                                InkWell(
                                  borderRadius: BorderRadius.circular(8),
                                  onTap: () {
                                    ref
                                        .read(authControllerProvider.notifier)
                                        .toggleRememberMe(
                                          !authState.rememberMe,
                                        );
                                  },
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 4,
                                      horizontal: 2,
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        SizedBox(
                                          width: 24,
                                          height: 24,
                                          child: Checkbox(
                                            value: authState.rememberMe,
                                            onChanged: (v) {
                                              ref
                                                  .read(
                                                    authControllerProvider
                                                        .notifier,
                                                  )
                                                  .toggleRememberMe(v ?? true);
                                            },
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        const Text(
                                          'Ingat saya',
                                          style: TextStyle(
                                            fontSize: 14.5,
                                            fontWeight: FontWeight.w500,
                                            color: AppColors.textPrimary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              const Spacer(),
                              TextButton(
                                onPressed: _openForgotPasswordSheet,
                                child: const Text('Lupa kata sandi?'),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.md),
                          ElderMedButton(
                            label: 'Masuk',
                            icon: Icons.login_rounded,
                            height: AppSpacing.elderlyButtonHeight,
                            isLoading: authState.isLoading,
                            onPressed: _submitLogin,
                          ),
                          const SizedBox(height: AppSpacing.md),
                          const Divider(),
                          const SizedBox(height: AppSpacing.md),
                          Center(
                            child: Text(
                              'Belum punya akun ElderMed?',
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          ElderMedButton(
                            label: 'Daftar Akun Baru',
                            icon: Icons.person_add_alt_1_rounded,
                            variant: ElderMedButtonVariant.outline,
                            onPressed: authState.isLoading
                                ? null
                                : () {
                                    ref
                                        .read(authControllerProvider.notifier)
                                        .clearError();
                                    context.push(AppRoutes.terms);
                                  },
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  // 4-role Quick Demo Login
                  if (ref.watch(offlineDemoProvider))
                    DemoLoginSection(
                      isLoading: authState.isLoading,
                      onSelectRole: _handleDemoLogin,
                    ),
                  const SizedBox(height: AppSpacing.md),
                  Center(
                    child: TextButton.icon(
                      onPressed: () {
                        context.push('${AppRoutes.terms}?viewOnly=true');
                      },
                      icon: const Icon(Icons.verified_user_outlined, size: 18),
                      label: const Text(
                        'Syarat & Ketentuan • Kebijakan Privasi (UU PDP)',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeaderFeatureChip extends StatelessWidget {
  const _HeaderFeatureChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
        border: Border.all(color: Colors.white.withValues(alpha: 0.28)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: Colors.white),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}
