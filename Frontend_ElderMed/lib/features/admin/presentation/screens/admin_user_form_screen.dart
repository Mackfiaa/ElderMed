import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/eldermed_button.dart';
import '../../../../core/widgets/eldermed_header.dart';
import '../../../../core/widgets/eldermed_text_field.dart';
import '../../../../domain/enums/clinical_enums.dart';
import '../../../../domain/enums/user_role.dart';
import '../../../../domain/models/user_profile.dart';
import '../providers/admin_controller.dart';

/// Admin Add / Edit User Form Screen.
class AdminUserFormScreen extends ConsumerStatefulWidget {
  const AdminUserFormScreen({
    super.key,
    this.existingUser,
  });

  final UserProfile? existingUser;

  @override
  ConsumerState<AdminUserFormScreen> createState() =>
      _AdminUserFormScreenState();
}

class _AdminUserFormScreenState extends ConsumerState<AdminUserFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  late final TextEditingController _phoneController;
  late final TextEditingController _relationController;
  late final TextEditingController _strController;
  late final TextEditingController _sipController;
  late final TextEditingController _hospitalController;
  late final TextEditingController _specController;

  late UserRole _role;
  late bool _isActive;
  bool _isSaving = false;
  String? _errorMsg;

  bool get _isEditing => widget.existingUser != null;

  @override
  void initState() {
    super.initState();
    final u = widget.existingUser;
    _role = u?.role ?? UserRole.orangTua;
    _isActive = u?.isActive ?? true;
    _nameController = TextEditingController(text: u?.name ?? '');
    _emailController = TextEditingController(text: u?.email ?? '');
    _phoneController = TextEditingController(text: u?.phone ?? '');
    _relationController = TextEditingController(
      text: u?.familyRelation ?? 'Anak Kandung',
    );
    _strController = TextEditingController(
      text: u?.doctorCredential?.strNumber ?? '',
    );
    _sipController = TextEditingController(
      text: u?.doctorCredential?.sipNumber ?? '',
    );
    _hospitalController = TextEditingController(
      text: u?.doctorCredential?.hospital ?? '',
    );
    _specController = TextEditingController(
      text: u?.doctorCredential?.specialization ?? '',
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _relationController.dispose();
    _strController.dispose();
    _sipController.dispose();
    _hospitalController.dispose();
    _specController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSaving = true;
      _errorMsg = null;
    });

    try {
      final now = DateTime.now();
      final userId = widget.existingUser?.id ??
          'usr-${_role.apiValue}-${now.millisecondsSinceEpoch}';

      final profile = UserProfile(
        id: userId,
        role: _role,
        name: _nameController.text.trim(),
        email: _emailController.text.trim().toLowerCase(),
        phone: _phoneController.text.trim(),
        timezone: widget.existingUser?.timezone ?? 'Asia/Jakarta',
        consentAcceptedAt: widget.existingUser?.consentAcceptedAt ?? now,
        createdAt: widget.existingUser?.createdAt ?? now,
        isActive: _isActive,
        familyRelation: _role == UserRole.anak
            ? _relationController.text.trim()
            : null,
        doctorCredential: _role == UserRole.dokter
            ? DoctorCredential(
                userId: userId,
                strNumber: _strController.text.trim(),
                sipNumber: _sipController.text.trim(),
                hospital: _hospitalController.text.trim(),
                specialization: _specController.text.trim().isEmpty
                    ? null
                    : _specController.text.trim(),
                verificationStatus: widget
                        .existingUser?.doctorCredential?.verificationStatus ??
                    DoctorVerificationStatus.pending,
              )
            : null,
      );

      final controller = ref.read(adminControllerProvider.notifier);
      if (_isEditing) {
        await controller.updateUser(profile);
      } else {
        final err = await controller.createUser(profile);
        if (err != null) {
          if (mounted) setState(() => _errorMsg = err);
          return;
        }
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            duration: const Duration(seconds: 2),
            backgroundColor: AppColors.safeAccent,
            content: Text(
              _isEditing
                  ? 'Data pengguna "${profile.name}" berhasil diperbarui.'
                  : 'Pengguna "${profile.name}" berhasil ditambahkan.',
            ),
          ),
        );
      context.pop();
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      body: Column(
        children: [
          ElderMedHeader(
            padding: const EdgeInsets.fromLTRB(12, 8, 16, 18),
            child: Row(
              children: [
                IconButton(
                  tooltip: 'Kembali',
                  onPressed: () => context.pop(),
                  icon: const Icon(
                    Icons.arrow_back_rounded,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    _isEditing ? 'Edit Pengguna' : 'Tambah Pengguna Baru',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.md,
                AppSpacing.lg,
                AppSpacing.xxl,
              ),
              child: Material(
                color: AppColors.cardBg,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
                  side: const BorderSide(color: AppColors.border),
                ),
                clipBehavior: Clip.antiAlias,
                child: Padding(
                  padding: AppSpacing.cardPadding,
                  child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (_errorMsg != null) ...[
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.dangerBg,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            _errorMsg!,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.dangerText,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                      const Text(
                        'Peran Pengguna *',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      DropdownButtonFormField<UserRole>(
                        initialValue: _role,
                        isExpanded: true,
                        items: UserRole.values
                            .map(
                              (r) => DropdownMenuItem<UserRole>(
                                value: r,
                                child: Text(r.label),
                              ),
                            )
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setState(() => _role = v);
                        },
                      ),
                      const SizedBox(height: AppSpacing.md),
                      ElderMedTextField(
                        label: 'Nama Lengkap',
                        controller: _nameController,
                        hintText: 'Contoh: Bapak Suryanto',
                        prefixIcon: Icons.person_outline_rounded,
                        validator: (v) =>
                            AppValidators.requiredField(v, 'Nama lengkap'),
                        isRequired: true,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      ElderMedTextField(
                        label: 'Alamat Email',
                        controller: _emailController,
                        hintText: 'nama@eldermed.id',
                        prefixIcon: Icons.email_outlined,
                        keyboardType: TextInputType.emailAddress,
                        validator: AppValidators.email,
                        isRequired: true,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      ElderMedTextField(
                        label: 'Nomor HP / WhatsApp',
                        controller: _phoneController,
                        hintText: '081234567890',
                        prefixIcon: Icons.phone_android_rounded,
                        keyboardType: TextInputType.phone,
                        validator: AppValidators.indonesianPhone,
                        isRequired: true,
                      ),
                      if (_role == UserRole.anak) ...[
                        const SizedBox(height: AppSpacing.md),
                        ElderMedTextField(
                          label: 'Hubungan Keluarga',
                          controller: _relationController,
                          hintText: 'Anak Kandung / Menantu / Wali',
                          prefixIcon: Icons.family_restroom_rounded,
                        ),
                      ],
                      if (_role == UserRole.dokter) ...[
                        const SizedBox(height: AppSpacing.md),
                        ElderMedTextField(
                          label: 'Nomor STR',
                          controller: _strController,
                          hintText: 'STR-...',
                          prefixIcon: Icons.assignment_ind_outlined,
                          validator: (v) =>
                              AppValidators.strOrSipNumber(v, 'STR'),
                          isRequired: true,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        ElderMedTextField(
                          label: 'Nomor SIP',
                          controller: _sipController,
                          hintText: 'SIP-...',
                          prefixIcon: Icons.medical_information_outlined,
                          validator: (v) =>
                              AppValidators.strOrSipNumber(v, 'SIP'),
                          isRequired: true,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        ElderMedTextField(
                          label: 'Nama Rumah Sakit',
                          controller: _hospitalController,
                          hintText: 'RSUP / RS Mitra',
                          prefixIcon: Icons.local_hospital_outlined,
                          validator: (v) =>
                              AppValidators.requiredField(v, 'Nama Rumah Sakit'),
                          isRequired: true,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        ElderMedTextField(
                          label: 'Spesialisasi (Opsional)',
                          controller: _specController,
                          hintText: 'Spesialis Penyakit Dalam',
                          prefixIcon: Icons.school_outlined,
                        ),
                      ],
                      const SizedBox(height: AppSpacing.md),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text(
                          'Status Akun Aktif',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        subtitle: const Text(
                          'Nonaktifkan untuk menangguhkan akses masuk akun ini.',
                        ),
                        value: _isActive,
                        activeThumbColor: AppColors.primary,
                        onChanged: (v) => setState(() => _isActive = v),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      ElderMedButton(
                        key: const Key('admin_save_user_button'),
                        label: _isEditing
                            ? 'Simpan Perubahan User'
                            : 'Simpan Pengguna Baru',
                        icon: Icons.check_circle_outline_rounded,
                        height: AppSpacing.elderlyButtonHeight,
                        isLoading: _isSaving,
                        onPressed: _save,
                      ),
                    ],
                  ),
                ),
              ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
