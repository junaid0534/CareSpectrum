import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../../../core/app_colors.dart';
import '../../../core/portal_registry.dart';
import '../../../core/supabase_service.dart';
import 'doctor_pending_verification_screen.dart';

class DoctorDocumentsUploadScreen extends StatefulWidget {
  final String fullName;
  final String email;
  final String pmdcNumber;
  final String specialty;
  final String qualification;
  final int experienceYears;
  final String hospitalName;
  final int consultationFeePkr;

  const DoctorDocumentsUploadScreen({
    super.key,
    required this.fullName,
    required this.email,
    required this.pmdcNumber,
    required this.specialty,
    required this.qualification,
    required this.experienceYears,
    required this.hospitalName,
    required this.consultationFeePkr,
  });

  @override
  State<DoctorDocumentsUploadScreen> createState() =>
      _DoctorDocumentsUploadScreenState();
}

class _DoctorDocumentsUploadScreenState
    extends State<DoctorDocumentsUploadScreen> {
  static const int _maxFileBytes = 5 * 1024 * 1024; // 5 MB
  static const List<String> _allowedExtensions = ['pdf', 'jpg', 'jpeg', 'png'];

  bool _isSubmitting = false;
  final Set<String> _uploadingSlots = {};

  final Map<String, Map<String, String>?> _uploadedDocs = {
    'PMDC License': null,
    'Specialization Certificate': null,
    'CNIC': null,
  };

  int get _uploadedCount => _uploadedDocs.values.where((v) => v != null).length;

  bool get _canSubmit =>
      _uploadedCount == 3 && _uploadingSlots.isEmpty && !_isSubmitting;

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
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildTopContextRow(),
                        const SizedBox(height: 16),
                        _buildDocumentsCard(),
                        const SizedBox(height: 20),
                        _buildSubmitButton(),
                      ],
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
          InkWell(
            onTap: () => Navigator.pop(context),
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
          ),
          const Text(
            'Upload Documents',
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

  Widget _buildTopContextRow() {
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
                  '${widget.pmdcNumber} • ${widget.specialty}',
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

  Widget _buildDocumentsCard() {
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
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Required Documents',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: _uploadedCount == 3
                      ? AppColors.secondaryLight
                      : AppColors.background,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: _uploadedCount == 3
                        ? AppColors.secondary.withValues(alpha: 0.35)
                        : AppColors.border,
                  ),
                ),
                child: Text(
                  '$_uploadedCount / 3',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: _uploadedCount == 3
                        ? const Color(0xFF047857)
                        : AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          const Text(
            'PDF, JPG, PNG • Max 5 MB',
            style: TextStyle(
              fontSize: 11.5,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 14),
          _buildDocumentRow(
            keyName: 'PMDC License',
            title: 'PMDC / PMC License',
            hint: 'Valid registration certificate',
            icon: Icons.badge_outlined,
          ),
          const SizedBox(height: 10),
          _buildDocumentRow(
            keyName: 'Specialization Certificate',
            title: 'Degree / FCPS Certificate',
            hint: 'MBBS or specialization certificate',
            icon: Icons.workspace_premium_outlined,
          ),
          const SizedBox(height: 10),
          _buildDocumentRow(
            keyName: 'CNIC',
            title: 'CNIC (Front & Back)',
            hint: 'Clear ID scan or photo',
            icon: Icons.credit_card_outlined,
          ),
        ],
      ),
    );
  }

  Widget _buildDocumentRow({
    required String keyName,
    required String title,
    required String hint,
    required IconData icon,
  }) {
    final uploaded = _uploadedDocs[keyName];
    final bool isAttached = uploaded != null;
    final bool isUploading = _uploadingSlots.contains(keyName);
    final fileName = uploaded?['file_name'] ?? '';
    final isPdf = fileName.toLowerCase().endsWith('.pdf');

    return InkWell(
      onTap: isUploading ? null : () => _openUploadPicker(keyName, title),
      borderRadius: BorderRadius.circular(10),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        decoration: BoxDecoration(
          color: isAttached ? const Color(0xFFF0FDF4) : AppColors.background,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isAttached
                ? AppColors.secondary.withValues(alpha: 0.45)
                : AppColors.border,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: isAttached ? AppColors.secondaryLight : Colors.white,
                borderRadius: BorderRadius.circular(9),
                border: Border.all(
                  color: isAttached
                      ? AppColors.secondary.withValues(alpha: 0.25)
                      : AppColors.border,
                ),
              ),
              child: isUploading
                  ? const Padding(
                      padding: EdgeInsets.all(9),
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Icon(
                      isAttached
                          ? (isPdf
                              ? Icons.picture_as_pdf_outlined
                              : Icons.image_outlined)
                          : icon,
                      size: 18,
                      color: isAttached
                          ? const Color(0xFF047857)
                          : AppColors.textSecondary,
                    ),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textPrimary,
                          ),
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
                  ),
                  const SizedBox(height: 2),
                  Text(
                    isUploading
                        ? 'Uploading...'
                        : isAttached
                            ? '$fileName • ${uploaded['size_label']}'
                            : hint,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      color: isAttached
                          ? const Color(0xFF047857)
                          : AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: isAttached ? Colors.white : AppColors.primaryLight,
                borderRadius: BorderRadius.circular(8),
                border: isAttached
                    ? Border.all(
                        color: AppColors.secondary.withValues(alpha: 0.35),
                      )
                    : null,
              ),
              child: Text(
                isUploading
                    ? '...'
                    : isAttached
                        ? 'Change'
                        : 'Upload',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: isAttached
                      ? const Color(0xFF047857)
                      : AppColors.primaryDark,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSubmitButton() {
    return SizedBox(
      height: 42,
      child: ElevatedButton(
        onPressed: _canSubmit ? _handleSubmit : null,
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
        child: _isSubmitting
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : const Text(
                'Submit',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
      ),
    );
  }

  void _openUploadPicker(String keyName, String title) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Align(
        alignment: Alignment.bottomCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(18, 10, 18, 18),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
            ),
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppColors.background,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: const Text(
                          'Max 5 MB',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _pickerRow(
                          icon: Icons.photo_library_outlined,
                          title: 'Photo Gallery',
                          subtitle: 'JPG, PNG',
                          color: AppColors.primary,
                          onTap: () {
                            Navigator.pop(ctx);
                            _pickAndUploadFile(
                              keyName: keyName,
                              title: title,
                              fileType: FileType.image,
                            );
                          },
                        ),
                        const Divider(height: 1, color: AppColors.border),
                        _pickerRow(
                          icon: Icons.picture_as_pdf_outlined,
                          title: 'Browse Files',
                          subtitle: 'PDF, Image',
                          color: const Color(0xFF6366F1),
                          onTap: () {
                            Navigator.pop(ctx);
                            _pickAndUploadFile(
                              keyName: keyName,
                              title: title,
                              fileType: FileType.custom,
                              allowedExtensions: _allowedExtensions,
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _pickerRow({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(9),
              ),
              child: Icon(icon, size: 18, color: color),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            Text(
              subtitle,
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(width: 6),
            const Icon(
              Icons.chevron_right_rounded,
              size: 18,
              color: AppColors.textMuted,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickAndUploadFile({
    required String keyName,
    required String title,
    required FileType fileType,
    List<String>? allowedExtensions,
  }) async {
    try {
      final picked = await FilePicker.pickFile(
        dialogTitle: 'Select $title (Max 5 MB)',
        type: fileType,
        allowedExtensions: allowedExtensions,
      );

      if (picked == null) return;

      final ext = (picked.extension ?? '').toLowerCase();
      if (!_allowedExtensions.contains(ext)) {
        _showMessage(
          'Only PDF, JPG, or PNG files are allowed.',
          isError: true,
        );
        return;
      }

      final initialLength = await picked.length();
      if (initialLength != null && initialLength > _maxFileBytes) {
        final mb = (initialLength / (1024 * 1024)).toStringAsFixed(2);
        _showMessage(
          'File is $mb MB. Max allowed size is 5 MB.',
          isError: true,
        );
        return;
      }

      setState(() => _uploadingSlots.add(keyName));

      final bytes = await picked.readAsBytes();
      if (bytes.isEmpty) {
        if (mounted) setState(() => _uploadingSlots.remove(keyName));
        _showMessage('Empty file selected.', isError: true);
        return;
      }

      if (bytes.length > _maxFileBytes) {
        final mb = (bytes.length / (1024 * 1024)).toStringAsFixed(2);
        if (mounted) setState(() => _uploadingSlots.remove(keyName));
        _showMessage(
          'File is $mb MB. Max allowed size is 5 MB.',
          isError: true,
        );
        return;
      }

      String? storagePath;
      if (SupabaseService.instance.isReady) {
        storagePath = await SupabaseService.instance.uploadDoctorDocumentBinary(
          documentType: keyName,
          fileName: picked.name,
          bytes: bytes,
        );
      }

      final sizeMb = bytes.length >= 1024 * 1024
          ? '${(bytes.length / (1024 * 1024)).toStringAsFixed(2)} MB'
          : '${(bytes.length / 1024).toStringAsFixed(0)} KB';

      if (!mounted) return;
      setState(() {
        _uploadingSlots.remove(keyName);
        _uploadedDocs[keyName] = {
          'document_type': keyName,
          'title': title,
          'file_name': picked.name,
          'size_label': sizeMb,
          if (storagePath != null) 'storage_path': storagePath,
          'reference_number': widget.pmdcNumber,
          'description': '$title ($sizeMb)',
        };
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _uploadingSlots.remove(keyName));
      _showMessage('Upload failed: $e', isError: true);
    }
  }

  void _showMessage(String message, {required bool isError}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        backgroundColor: isError ? AppColors.error : AppColors.secondary,
      ),
    );
  }

  Future<void> _handleSubmit() async {
    if (!_canSubmit) return;

    setState(() => _isSubmitting = true);
    await Future.delayed(const Duration(milliseconds: 400));

    final docs = _uploadedDocs.values.whereType<Map<String, String>>().toList();

    PortalRegistry.instance.submitDoctorVerification(
      fullName: widget.fullName,
      email: widget.email,
      specialty: widget.specialty,
      qualification: widget.qualification,
      experienceYears: widget.experienceYears,
      pmdcNumber: widget.pmdcNumber,
      primaryHospitalName: widget.hospitalName,
      consultationFeePkr: widget.consultationFeePkr,
      documents: docs,
    );

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => DoctorPendingVerificationScreen(
          email: widget.email,
          doctorName: widget.fullName,
        ),
      ),
      (route) => false,
    );
  }
}
