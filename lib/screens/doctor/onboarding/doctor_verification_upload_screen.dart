import 'package:flutter/material.dart';
import '../../../core/app_colors.dart';
import '../../../core/portal_registry.dart';
import 'doctor_documents_upload_screen.dart';
import 'doctor_pending_verification_screen.dart';

class DoctorVerificationUploadScreen extends StatefulWidget {
  final String fullName;
  final String email;
  final String? initialPmdc;
  final String? initialSpecialty;
  final String? initialQualification;
  final String? initialExperience;
  final String? initialHospital;
  final String? initialFee;
  final bool showBackToStatus;

  const DoctorVerificationUploadScreen({
    super.key,
    required this.fullName,
    required this.email,
    this.initialPmdc,
    this.initialSpecialty,
    this.initialQualification,
    this.initialExperience,
    this.initialHospital,
    this.initialFee,
    this.showBackToStatus = false,
  });

  @override
  State<DoctorVerificationUploadScreen> createState() =>
      _DoctorVerificationUploadScreenState();
}

class _DoctorVerificationUploadScreenState
    extends State<DoctorVerificationUploadScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _pmdcCtrl;
  late final TextEditingController _qualCtrl;
  late final TextEditingController _expCtrl;
  late final TextEditingController _hospitalCtrl;
  late final TextEditingController _feeCtrl;

  String? _selectedSpecialty;

  final List<String> _specialties = const [
    'General Surgery',
    'Cardiology',
    'Orthopedic Surgery',
    'Neurosurgery',
    'Dermatology',
    'Urology',
  ];

  @override
  void initState() {
    super.initState();
    _pmdcCtrl = TextEditingController(text: widget.initialPmdc ?? '');
    _qualCtrl = TextEditingController(text: widget.initialQualification ?? '');
    _expCtrl = TextEditingController(text: widget.initialExperience ?? '');
    _hospitalCtrl = TextEditingController(text: widget.initialHospital ?? '');
    _feeCtrl = TextEditingController(text: widget.initialFee ?? '');

    if (widget.initialSpecialty != null &&
        _specialties.contains(widget.initialSpecialty)) {
      _selectedSpecialty = widget.initialSpecialty;
    }

    for (final ctrl in [
      _pmdcCtrl,
      _qualCtrl,
      _expCtrl,
      _hospitalCtrl,
      _feeCtrl,
    ]) {
      ctrl.addListener(_onFormChanged);
    }
  }

  void _onFormChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    for (final ctrl in [
      _pmdcCtrl,
      _qualCtrl,
      _expCtrl,
      _hospitalCtrl,
      _feeCtrl,
    ]) {
      ctrl.removeListener(_onFormChanged);
      ctrl.dispose();
    }
    super.dispose();
  }

  bool get _hasAllFields =>
      _pmdcCtrl.text.trim().isNotEmpty &&
      _selectedSpecialty != null &&
      _qualCtrl.text.trim().isNotEmpty &&
      (int.tryParse(_expCtrl.text.trim()) ?? -1) >= 0 &&
      _expCtrl.text.trim().isNotEmpty &&
      _hospitalCtrl.text.trim().isNotEmpty &&
      (int.tryParse(_feeCtrl.text.trim()) ?? 0) > 0;

  bool get _canGoBackToStatus =>
      widget.showBackToStatus ||
      PortalRegistry.instance.findDoctorByEmail(widget.email) != null;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 500),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildDoctorHeaderInfo(),
                          const SizedBox(height: 16),
                          _buildCredentialsCard(),
                          const SizedBox(height: 20),
                          _buildNextButton(),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(22),
          bottomRight: Radius.circular(22),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          if (_canGoBackToStatus)
            InkWell(
              onTap: _goToStatusScreen,
              borderRadius: BorderRadius.circular(8),
              child: Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.border),
                ),
                child: const Icon(
                  Icons.arrow_back_ios_new_rounded,
                  size: 15,
                  color: AppColors.textPrimary,
                ),
              ),
            )
          else
            const SizedBox(width: 32),
          const Text(
            'Doctor Verification',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
              letterSpacing: -0.2,
            ),
          ),
          const SizedBox(width: 32),
        ],
      ),
    );
  }

  Widget _buildDoctorHeaderInfo() {
    final trimmed = widget.fullName.replaceFirst('Dr. ', '').trim();
    final initial = trimmed.isEmpty ? 'D' : trimmed[0].toUpperCase();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              shape: BoxShape.circle,
              border: Border.all(
                color: AppColors.primary.withValues(alpha: 0.2),
              ),
            ),
            child: Center(
              child: Text(
                initial,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primaryDark,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.fullName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  widget.email,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCredentialsCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Professional Details',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 14),

          // 1. PMDC / PMC Number
          _fieldLabel('PMDC / PMC Number'),
          const SizedBox(height: 6),
          TextFormField(
            controller: _pmdcCtrl,
            style:
                const TextStyle(fontSize: 13.5, color: AppColors.textPrimary),
            decoration: _inputDecoration(
              hint: 'PMDC-58210-P',
              icon: Icons.badge_outlined,
            ),
            validator: (v) => v == null || v.trim().isEmpty ? 'Required' : null,
          ),
          const SizedBox(height: 12),

          // 2. Hospital / Clinic (Single Row, Position 2)
          _fieldLabel('Hospital / Clinic'),
          const SizedBox(height: 6),
          TextFormField(
            controller: _hospitalCtrl,
            style:
                const TextStyle(fontSize: 13.5, color: AppColors.textPrimary),
            decoration: _inputDecoration(
              hint: 'Shifa Intl',
              icon: Icons.local_hospital_outlined,
            ),
            validator: (v) => v == null || v.trim().isEmpty ? 'Required' : null,
          ),
          const SizedBox(height: 12),

          // 3. Specialty
          _fieldLabel('Specialty'),
          const SizedBox(height: 6),
          DropdownButtonFormField<String>(
            initialValue: _selectedSpecialty,
            hint: const Text(
              'Select specialty',
              style: TextStyle(fontSize: 13, color: AppColors.textMuted),
            ),
            style:
                const TextStyle(fontSize: 13.5, color: AppColors.textPrimary),
            decoration: _inputDecoration(
              hint: 'Select specialty',
              icon: Icons.medical_services_outlined,
            ),
            items: _specialties
                .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                .toList(),
            onChanged: (val) => setState(() => _selectedSpecialty = val),
            validator: (v) => v == null ? 'Required' : null,
          ),
          const SizedBox(height: 12),

          // 4. Qualification & Experience (Yrs)
          Row(
            children: [
              Expanded(
                flex: 3,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _fieldLabel('Qualification'),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _qualCtrl,
                      style: const TextStyle(
                        fontSize: 13.5,
                        color: AppColors.textPrimary,
                      ),
                      decoration: _inputDecoration(
                        hint: 'MBBS, FCPS',
                        icon: Icons.school_outlined,
                      ),
                      validator: (v) =>
                          v == null || v.trim().isEmpty ? 'Required' : null,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _fieldLabel('Experience (Yrs)'),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _expCtrl,
                      keyboardType: TextInputType.number,
                      style: const TextStyle(
                        fontSize: 13.5,
                        color: AppColors.textPrimary,
                      ),
                      decoration: _inputDecoration(
                        hint: '8',
                        icon: Icons.work_outline_rounded,
                      ),
                      validator: (v) =>
                          v == null || v.trim().isEmpty ? 'Required' : null,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // 5. OPD Fee (PKR)
          _fieldLabel('OPD Fee (PKR)'),
          const SizedBox(height: 6),
          TextFormField(
            controller: _feeCtrl,
            keyboardType: TextInputType.number,
            style:
                const TextStyle(fontSize: 13.5, color: AppColors.textPrimary),
            decoration: _inputDecoration(
              hint: '3000',
              icon: Icons.payments_outlined,
            ),
            validator: (v) => v == null || v.trim().isEmpty ? 'Required' : null,
          ),
        ],
      ),
    );
  }

  Widget _fieldLabel(String label) {
    return Row(
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: AppColors.textPrimary,
          ),
        ),
        const Text(
          ' *',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: AppColors.error,
          ),
        ),
      ],
    );
  }

  InputDecoration _inputDecoration({required String hint, IconData? icon}) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(fontSize: 13, color: AppColors.textMuted),
      filled: true,
      fillColor: AppColors.background,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      isDense: true,
      prefixIcon: icon != null
          ? Icon(icon, size: 17, color: AppColors.textSecondary)
          : null,
      prefixIconConstraints: icon != null
          ? const BoxConstraints(minWidth: 38, minHeight: 0)
          : null,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.primary, width: 1.2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.error, width: 1),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.error, width: 1.2),
      ),
    );
  }

  Widget _buildNextButton() {
    return SizedBox(
      height: 42,
      child: ElevatedButton(
        onPressed: _hasAllFields ? _handleNext : null,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          disabledBackgroundColor: const Color(0xFFE2E8F0),
          disabledForegroundColor: AppColors.textMuted,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        child: const Text(
          'Continue',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  void _handleNext() {
    if (!_formKey.currentState!.validate() || !_hasAllFields) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => DoctorDocumentsUploadScreen(
          fullName: widget.fullName,
          email: widget.email,
          pmdcNumber: _pmdcCtrl.text.trim(),
          specialty: _selectedSpecialty!,
          qualification: _qualCtrl.text.trim(),
          experienceYears: int.tryParse(_expCtrl.text.trim()) ?? 0,
          hospitalName: _hospitalCtrl.text.trim(),
          consultationFeePkr: int.tryParse(_feeCtrl.text.trim()) ?? 0,
        ),
      ),
    );
  }

  void _goToStatusScreen() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => DoctorPendingVerificationScreen(
          email: widget.email,
          doctorName: widget.fullName,
        ),
      ),
    );
  }
}
