import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/eldermed_button.dart';
import '../../../../core/widgets/eldermed_header.dart';
import '../../../../core/widgets/eldermed_text_field.dart';
import '../../../../domain/models/partner_hospital.dart';
import '../providers/admin_controller.dart';

/// Admin Add / Edit Partner Hospital (RS Mitra) Form Screen.
/// Synchronizes live to Orang Tua Empty State RS Mitra recommendations!
class AdminHospitalFormScreen extends ConsumerStatefulWidget {
  const AdminHospitalFormScreen({
    super.key,
    this.existingHospital,
  });

  final PartnerHospital? existingHospital;

  @override
  ConsumerState<AdminHospitalFormScreen> createState() =>
      _AdminHospitalFormScreenState();
}

class _AdminHospitalFormScreenState
    extends ConsumerState<AdminHospitalFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _typeController;
  late final TextEditingController _addressController;
  late final TextEditingController _cityController;
  late final TextEditingController _phoneController;
  late final TextEditingController _emergencyPhoneController;
  late final TextEditingController _specialtiesController;
  late final TextEditingController _hoursController;
  late final TextEditingController _descController;

  late bool _bpjsSupported;
  late bool _geriatricClinic;
  late bool _isActivePartner;
  bool _isSaving = false;

  bool get _isEditing => widget.existingHospital != null;

  @override
  void initState() {
    super.initState();
    final h = widget.existingHospital;
    _nameController = TextEditingController(text: h?.name ?? '');
    _typeController = TextEditingController(text: h?.type ?? 'RS Swasta Mitra');
    _addressController = TextEditingController(text: h?.address ?? '');
    _cityController = TextEditingController(text: h?.city ?? '');
    _phoneController = TextEditingController(text: h?.phone ?? '');
    _emergencyPhoneController =
        TextEditingController(text: h?.emergencyPhone ?? '');
    _specialtiesController = TextEditingController(
      text: h?.specialties.join(', ') ?? 'Poli Geriatri, Penyakit Dalam',
    );
    _hoursController = TextEditingController(
      text: h?.operatingHours ?? 'IGD 24 Jam • Poli 08.00–17.00',
    );
    _descController = TextEditingController(text: h?.description ?? '');
    _bpjsSupported = h?.bpjsSupported ?? true;
    _geriatricClinic = h?.geriatricClinicAvailable ?? true;
    _isActivePartner = h?.isVerifiedPartner ?? true;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _typeController.dispose();
    _addressController.dispose();
    _cityController.dispose();
    _phoneController.dispose();
    _emergencyPhoneController.dispose();
    _specialtiesController.dispose();
    _hoursController.dispose();
    _descController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);
    try {
      final specs = _specialtiesController.text
          .split(',')
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .toList();

      final hospital = PartnerHospital(
        id: widget.existingHospital?.id ??
            'hosp-${DateTime.now().millisecondsSinceEpoch}',
        name: _nameController.text.trim(),
        type: _typeController.text.trim(),
        address: _addressController.text.trim(),
        city: _cityController.text.trim(),
        phone: _phoneController.text.trim(),
        emergencyPhone: _emergencyPhoneController.text.trim().isEmpty
            ? null
            : _emergencyPhoneController.text.trim(),
        specialties: specs.isEmpty ? const ['Penyakit Dalam'] : specs,
        operatingHours: _hoursController.text.trim(),
        description: _descController.text.trim().isEmpty
            ? null
            : _descController.text.trim(),
        bpjsSupported: _bpjsSupported,
        geriatricClinicAvailable: _geriatricClinic,
        distanceKm: widget.existingHospital?.distanceKm ?? 3.5,
        isVerifiedPartner: _isActivePartner,
      );

      final controller = ref.read(adminControllerProvider.notifier);
      if (_isEditing) {
        await controller.updateHospital(hospital);
      } else {
        await controller.createHospital(hospital);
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
                  ? 'RS Mitra "${hospital.name}" berhasil diperbarui.'
                  : 'RS Mitra "${hospital.name}" ditambahkan & sinkron ke Beranda Orang Tua.',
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
                    _isEditing ? 'Edit RS Mitra' : 'Tambah RS Mitra',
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
                      ElderMedTextField(
                        label: 'Nama Rumah Sakit',
                        controller: _nameController,
                        hintText: 'Contoh: RS Medistra Jakarta',
                        prefixIcon: Icons.local_hospital_outlined,
                        validator: (v) =>
                            AppValidators.requiredField(v, 'Nama Rumah Sakit'),
                        isRequired: true,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      ElderMedTextField(
                        label: 'Tipe / Kategori RS',
                        controller: _typeController,
                        hintText: 'RS Umum Pusat / RS Swasta Mitra',
                        validator: (v) =>
                            AppValidators.requiredField(v, 'Tipe RS'),
                        isRequired: true,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      ElderMedTextField(
                        label: 'Alamat Lengkap',
                        controller: _addressController,
                        hintText: 'Jl. Gatot Subroto Kav. 59...',
                        prefixIcon: Icons.location_on_outlined,
                        maxLines: 2,
                        validator: (v) =>
                            AppValidators.requiredField(v, 'Alamat'),
                        isRequired: true,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      ElderMedTextField(
                        label: 'Kota / Wilayah',
                        controller: _cityController,
                        hintText: 'Jakarta Selatan',
                        prefixIcon: Icons.location_city_rounded,
                        validator: (v) => AppValidators.requiredField(v, 'Kota'),
                        isRequired: true,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Row(
                        children: [
                          Expanded(
                            child: ElderMedTextField(
                              label: 'No. Telepon',
                              controller: _phoneController,
                              hintText: '(021) 521-0200',
                              keyboardType: TextInputType.phone,
                              validator: (v) => AppValidators.requiredField(
                                v,
                                'No. Telepon',
                              ),
                              isRequired: true,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: ElderMedTextField(
                              label: 'No. IGD',
                              controller: _emergencyPhoneController,
                              hintText: '(021) 521-0201',
                              keyboardType: TextInputType.phone,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      ElderMedTextField(
                        label: 'Layanan / Spesialisasi (pisahkan koma)',
                        controller: _specialtiesController,
                        hintText: 'Poli Geriatri, Penyakit Dalam, Jantung',
                        validator: (v) =>
                            AppValidators.requiredField(v, 'Spesialisasi'),
                        isRequired: true,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      ElderMedTextField(
                        label: 'Jam Operasional',
                        controller: _hoursController,
                        hintText: 'IGD 24 Jam • Poli 08.00–17.00',
                      ),
                      const SizedBox(height: AppSpacing.md),
                      ElderMedTextField(
                        label: 'Deskripsi Singkat (Opsional)',
                        controller: _descController,
                        hintText: 'Fasilitas unggulan ramah lansia...',
                        maxLines: 2,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text(
                          'Status Mitra Aktif',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: const Text(
                          'Tampilkan di Empty State Beranda Orang Tua.',
                        ),
                        value: _isActivePartner,
                        activeThumbColor: AppColors.primary,
                        onChanged: (v) => setState(() => _isActivePartner = v),
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Mendukung BPJS Kesehatan'),
                        value: _bpjsSupported,
                        activeThumbColor: AppColors.primary,
                        onChanged: (v) => setState(() => _bpjsSupported = v),
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Tersedia Poli Geriatri / Lansia'),
                        value: _geriatricClinic,
                        activeThumbColor: AppColors.primary,
                        onChanged: (v) => setState(() => _geriatricClinic = v),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      ElderMedButton(
                        key: const Key('admin_save_hospital_button'),
                        label: _isEditing
                            ? 'Simpan Perubahan RS Mitra'
                            : 'Simpan RS Mitra Baru',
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
