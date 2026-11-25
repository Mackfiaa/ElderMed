import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/clinical_status_badge.dart';
import '../../../../core/widgets/eldermed_button.dart';
import '../../../../core/widgets/eldermed_header.dart';
import '../../../../core/widgets/eldermed_logo.dart';
import '../../../../core/widgets/eldermed_text_field.dart';
import '../../../../domain/enums/user_role.dart';
import '../../../../domain/models/partner_hospital.dart';
import '../providers/auth_controller.dart';
import '../widgets/role_tab_selector.dart';

const String _manualHospitalOption = '__MANUAL_HOSPITAL__';

/// Registration Screen supporting 3 self-registrable roles:
/// 1. Orang Tua (Elderly)
/// 2. Anak / Keluarga (Family Caregiver)
/// 3. Dokter (Mandatory STR, SIP, and Hospital Name)
class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  // Doctor-only fields
  final _strController = TextEditingController();
  final _sipController = TextEditingController();
  final _manualHospitalController = TextEditingController();
  final _specializationController = TextEditingController();

  UserRole _selectedRole = UserRole.orangTua;
  String _selectedFamilyRelation = 'Anak Kandung';
  String? _selectedHospitalId;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  static const List<String> _familyRelationOptions = [
    'Anak Kandung',
    'Menantu',
    'Cucu',
    'Pendamping / Wali Keluarga',
  ];

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _strController.dispose();
    _sipController.dispose();
    _manualHospitalController.dispose();
    _specializationController.dispose();
    super.dispose();
  }

  Future<void> _submitRegister(List<PartnerHospital> hospitals) async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    String? hospitalName;
    String? partnerHospitalId;

    if (_selectedRole == UserRole.dokter) {
      if (_selectedHospitalId == _manualHospitalOption) {
        hospitalName = _manualHospitalController.text.trim();
        partnerHospitalId = null;
      } else {
        final found = hospitals.where((h) => h.id == _selectedHospitalId);
        if (found.isNotEmpty) {
          hospitalName = found.first.name;
          partnerHospitalId = found.first.id;
        } else {
          hospitalName = _manualHospitalController.text.trim();
        }
      }
    }

    final success = await ref.read(authControllerProvider.notifier).register(
          role: _selectedRole,
          name: _nameController.text,
          email: _emailController.text,
          phone: _phoneController.text,
          password: _passwordController.text,
          familyRelation:
              _selectedRole == UserRole.anak ? _selectedFamilyRelation : null,
          strNumber:
              _selectedRole == UserRole.dokter ? _strController.text : null,
          sipNumber:
              _selectedRole == UserRole.dokter ? _sipController.text : null,
          hospital: hospitalName,
          partnerHospitalId: partnerHospitalId,
          specialization: _selectedRole == UserRole.dokter &&
                  _specializationController.text.trim().isNotEmpty
              ? _specializationController.text
              : null,
        );

    if (success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.safeAccent,
          content: Text(
            'Akun ${_selectedRole.label} berhasil dibuat! Selamat datang di ElderMed.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authControllerProvider);
    final hospitalsAsync = ref.watch(partnerHospitalsProvider);
    final hospitals = hospitalsAsync.valueOrNull ?? const <PartnerHospital>[];

    final nameHint = switch (_selectedRole) {
      UserRole.orangTua => 'Contoh: Ibu Sari Wijaya',
      UserRole.anak => 'Contoh: Raka Pratama',
      UserRole.dokter => 'Contoh: dr. Hendra Wijaya, Sp.PD',
      UserRole.admin => 'Nama Lengkap',
    };

    final sectionTitle = switch (_selectedRole) {
      UserRole.orangTua => 'Data Akun Orang Tua',
      UserRole.anak => 'Data Akun Anak / Keluarga',
      UserRole.dokter => 'Data Akun & Kredensial Dokter',
      UserRole.admin => 'Data Akun',
    };

    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      body: Column(
        children: [
          ElderMedHeader(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.sm,
              AppSpacing.sm,
              AppSpacing.lg,
              AppSpacing.lg,
            ),
            child: Row(
              children: [
                IconButton(
                  tooltip: 'Kembali',
                  constraints: const BoxConstraints(
                    minWidth: AppSpacing.minTouchTarget,
                    minHeight: AppSpacing.minTouchTarget,
                  ),
                  onPressed: () => context.pop(),
                  icon: const Icon(
                    Icons.arrow_back_rounded,
                    color: Colors.white,
                    size: 26,
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Daftar Akun Baru',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Langkah 2 dari 2 • Pilih Peran & Lengkapi Data',
                        style: TextStyle(
                          fontSize: 13.5,
                          color: Colors.white.withValues(alpha: 0.9),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                const ElderMedLogo(size: 46, onDarkHeader: true),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.lg,
                AppSpacing.lg,
                AppSpacing.xxl,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: ClinicalStatusBadge(
                      label: 'Persetujuan UU PDP & Medical Disclaimer Aktif',
                      tone: ClinicalTone.safe,
                      icon: Icons.verified_user_rounded,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  RoleTabSelector(
                    selectedRole: _selectedRole,
                    onChanged: (role) {
                      ref.read(authControllerProvider.notifier).clearError();
                      setState(() {
                        _selectedRole = role;
                        if (role == UserRole.dokter &&
                            _selectedHospitalId == null &&
                            hospitals.isNotEmpty) {
                          _selectedHospitalId = hospitals.first.id;
                        }
                      });
                    },
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.softBlueBg,
                      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                      border: Border.all(color: AppColors.primaryBorder),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.info_outline_rounded,
                          color: AppColors.primaryDark,
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            _selectedRole.description,
                            style: const TextStyle(
                              fontSize: 14,
                              height: 1.45,
                              fontWeight: FontWeight.w500,
                              color: AppColors.primaryDark,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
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
                            sectionTitle,
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Semua kolom bertanda bintang (*) wajib diisi.',
                            style: Theme.of(context).textTheme.bodySmall,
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
                                  color: AppColors.dangerAccent
                                      .withValues(alpha: 0.35),
                                ),
                              ),
                              child: Text(
                                authState.errorMessage!,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.dangerText,
                                ),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.md),
                          ],
                          ElderMedTextField(
                            label: _selectedRole == UserRole.dokter
                                ? 'Nama Lengkap & Gelar'
                                : 'Nama Lengkap',
                            controller: _nameController,
                            hintText: nameHint,
                            prefixIcon: Icons.badge_outlined,
                            textInputAction: TextInputAction.next,
                            validator: (v) => AppValidators.requiredField(
                              v,
                              'Nama lengkap',
                            ),
                            isRequired: true,
                          ),
                          const SizedBox(height: AppSpacing.md),
                          ElderMedTextField(
                            label: 'Alamat Email',
                            controller: _emailController,
                            hintText: 'nama@email.com',
                            prefixIcon: Icons.email_outlined,
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.next,
                            validator: AppValidators.email,
                            isRequired: true,
                          ),
                          const SizedBox(height: AppSpacing.md),
                          ElderMedTextField(
                            label: 'Nomor HP / WhatsApp',
                            controller: _phoneController,
                            hintText: '0812-3456-7890',
                            prefixIcon: Icons.phone_android_rounded,
                            keyboardType: TextInputType.phone,
                            textInputAction: TextInputAction.next,
                            validator: AppValidators.indonesianPhone,
                            isRequired: true,
                          ),
                          if (_selectedRole == UserRole.anak) ...[
                            const SizedBox(height: AppSpacing.md),
                            _DropdownLabel(
                              label: 'Hubungan Keluarga dengan Orang Tua',
                              isRequired: true,
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            DropdownButtonFormField<String>(
                              initialValue: _selectedFamilyRelation,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                prefixIcon: Icon(
                                  Icons.people_outline_rounded,
                                  color: AppColors.primaryDark,
                                ),
                              ),
                              items: _familyRelationOptions
                                  .map(
                                    (rel) => DropdownMenuItem<String>(
                                      value: rel,
                                      child: Text(
                                        rel,
                                        style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (value) {
                                if (value != null) {
                                  setState(
                                    () => _selectedFamilyRelation = value,
                                  );
                                }
                              },
                            ),
                          ],
                          if (_selectedRole == UserRole.dokter) ...[
                            const SizedBox(height: AppSpacing.lg),
                            const Divider(),
                            const SizedBox(height: AppSpacing.md),
                            Row(
                              children: [
                                const Icon(
                                  Icons.verified_outlined,
                                  color: AppColors.primary,
                                  size: 20,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Kredensial Praktik Dokter (Wajib)',
                                    style:
                                        Theme.of(context).textTheme.titleMedium,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.md),
                            ElderMedTextField(
                              label: 'Nomor STR (Surat Tanda Registrasi)',
                              controller: _strController,
                              hintText: 'Contoh: STR-3111100422019845',
                              prefixIcon: Icons.assignment_ind_outlined,
                              textInputAction: TextInputAction.next,
                              validator: (v) =>
                                  AppValidators.strOrSipNumber(v, 'STR'),
                              isRequired: true,
                            ),
                            const SizedBox(height: AppSpacing.md),
                            ElderMedTextField(
                              label: 'Nomor SIP (Surat Izin Praktik)',
                              controller: _sipController,
                              hintText: 'Contoh: SIP-503/0142/DINKES/2025',
                              prefixIcon: Icons.medical_information_outlined,
                              textInputAction: TextInputAction.next,
                              validator: (v) =>
                                  AppValidators.strOrSipNumber(v, 'SIP'),
                              isRequired: true,
                            ),
                            const SizedBox(height: AppSpacing.md),
                            const _DropdownLabel(
                              label: 'Nama Rumah Sakit / Faskes Praktik',
                              isRequired: true,
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            DropdownButtonFormField<String>(
                              initialValue: _selectedHospitalId ??
                                  (hospitals.isNotEmpty
                                      ? hospitals.first.id
                                      : _manualHospitalOption),
                              isExpanded: true,
                              decoration: const InputDecoration(
                                prefixIcon: Icon(
                                  Icons.local_hospital_outlined,
                                  color: AppColors.primaryDark,
                                ),
                              ),
                              items: [
                                ...hospitals.map(
                                  (h) => DropdownMenuItem<String>(
                                    value: h.id,
                                    child: Text(
                                      '${h.name} (${h.city})',
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                ),
                                const DropdownMenuItem<String>(
                                  value: _manualHospitalOption,
                                  child: Text(
                                    'Rumah Sakit Lainnya (Ketik Manual)',
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.primaryDark,
                                    ),
                                  ),
                                ),
                              ],
                              onChanged: (value) {
                                setState(() {
                                  _selectedHospitalId = value;
                                });
                              },
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Pilih Rumah Sakit praktik Anda.';
                                }
                                return null;
                              },
                            ),
                            if (_selectedHospitalId == _manualHospitalOption ||
                                hospitals.isEmpty) ...[
                              const SizedBox(height: AppSpacing.md),
                              ElderMedTextField(
                                label: 'Ketik Nama Rumah Sakit',
                                controller: _manualHospitalController,
                                hintText: 'Contoh: RSUD Tarakan Jakarta',
                                prefixIcon: Icons.apartment_rounded,
                                textInputAction: TextInputAction.next,
                                validator: (v) => AppValidators.requiredField(
                                  v,
                                  'Nama Rumah Sakit',
                                ),
                                isRequired: true,
                              ),
                            ],
                            const SizedBox(height: AppSpacing.md),
                            ElderMedTextField(
                              label: 'Spesialisasi (Opsional)',
                              controller: _specializationController,
                              hintText: 'Contoh: Spesialis Penyakit Dalam',
                              prefixIcon: Icons.school_outlined,
                              textInputAction: TextInputAction.next,
                            ),
                            const SizedBox(height: AppSpacing.md),
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppColors.cautionBg,
                                borderRadius: BorderRadius.circular(
                                  AppSpacing.radiusMd,
                                ),
                                border: Border.all(
                                  color: AppColors.cautionAccent
                                      .withValues(alpha: 0.35),
                                ),
                              ),
                              child: const Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Icon(
                                    Icons.pending_actions_rounded,
                                    color: AppColors.cautionAccent,
                                    size: 20,
                                  ),
                                  SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      'Setelah mendaftar, kredensial STR/SIP dan Rumah Sakit Anda akan berstatus Menunggu Verifikasi oleh Admin ElderMed.',
                                      style: TextStyle(
                                        fontSize: 13.5,
                                        height: 1.45,
                                        color: AppColors.cautionText,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          const SizedBox(height: AppSpacing.lg),
                          const Divider(),
                          const SizedBox(height: AppSpacing.md),
                          ElderMedTextField(
                            label: 'Kata Sandi',
                            controller: _passwordController,
                            hintText: 'Minimal 6 karakter',
                            prefixIcon: Icons.lock_outline_rounded,
                            obscureText: _obscurePassword,
                            textInputAction: TextInputAction.next,
                            validator: AppValidators.password,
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
                                setState(
                                  () => _obscurePassword = !_obscurePassword,
                                );
                              },
                              icon: Icon(
                                _obscurePassword
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          ElderMedTextField(
                            label: 'Konfirmasi Kata Sandi',
                            controller: _confirmPasswordController,
                            hintText: 'Ulangi kata sandi yang sama',
                            prefixIcon: Icons.lock_reset_rounded,
                            obscureText: _obscureConfirmPassword,
                            textInputAction: TextInputAction.done,
                            validator: (v) => AppValidators.confirmPassword(
                              v,
                              _passwordController.text,
                            ),
                            onFieldSubmitted: (_) => _submitRegister(hospitals),
                            isRequired: true,
                            suffixIcon: IconButton(
                              tooltip: _obscureConfirmPassword
                                  ? 'Tampilkan konfirmasi kata sandi'
                                  : 'Sembunyikan konfirmasi kata sandi',
                              constraints: const BoxConstraints(
                                minWidth: AppSpacing.minTouchTarget,
                                minHeight: AppSpacing.minTouchTarget,
                              ),
                              onPressed: () {
                                setState(
                                  () => _obscureConfirmPassword =
                                      !_obscureConfirmPassword,
                                );
                              },
                              icon: Icon(
                                _obscureConfirmPassword
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xl),
                          ElderMedButton(
                            label: 'Daftar sebagai ${_selectedRole.shortLabel}',
                            icon: Icons.how_to_reg_rounded,
                            height: AppSpacing.elderlyButtonHeight,
                            isLoading: authState.isLoading,
                            onPressed: () => _submitRegister(hospitals),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Center(
                            child: TextButton(
                              onPressed: () => context.go(AppRoutes.login),
                              child: const Text(
                                'Sudah punya akun? Masuk di sini',
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DropdownLabel extends StatelessWidget {
  const _DropdownLabel({
    required this.label,
    this.isRequired = false,
  });

  final String label;
  final bool isRequired;

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        text: label,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
        children: [
          if (isRequired)
            const TextSpan(
              text: ' *',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppColors.dangerAccent,
              ),
            ),
        ],
      ),
    );
  }
}
