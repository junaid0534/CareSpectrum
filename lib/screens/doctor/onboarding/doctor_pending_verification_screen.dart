import 'package:flutter/material.dart';
import '../../../core/app_colors.dart';
import '../../../core/portal_registry.dart';
import '../../../core/supabase_service.dart';
import '../../login_screen.dart';
import '../doctor_shell.dart';
import 'doctor_verification_upload_screen.dart';

class DoctorPendingVerificationScreen extends StatefulWidget {
  final String email;
  final String doctorName;

  const DoctorPendingVerificationScreen({
    super.key,
    required this.email,
    required this.doctorName,
  });

  @override
  State<DoctorPendingVerificationScreen> createState() =>
      _DoctorPendingVerificationScreenState();
}

class _DoctorPendingVerificationScreenState
    extends State<DoctorPendingVerificationScreen> {
  final PortalRegistry _registry = PortalRegistry.instance;
  bool _checking = false;

  @override
  void initState() {
    super.initState();
    _syncFromRemote(showToast: false);
  }

  Future<void> _syncFromRemote({bool showToast = true}) async {
    if (showToast && mounted) setState(() => _checking = true);
    try {
      if (SupabaseService.instance.isReady) {
        final remote = await SupabaseService.instance
            .fetchDoctorVerification(email: widget.email);
        if (remote != null) {
          _registry.upsertDoctorFromSupabase(remote);
        }
      } else if (showToast) {
        await Future.delayed(const Duration(milliseconds: 350));
      }
    } catch (_) {}

    if (!mounted) return;
    if (showToast) {
      setState(() => _checking = false);
      final doc = _registry.findDoctorByEmail(widget.email);
      final isVerified = doc != null && doc['status'] == 'Verified';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(isVerified ? 'Approved' : 'Pending review'),
          behavior: SnackBarBehavior.floating,
          backgroundColor: isVerified ? AppColors.secondary : AppColors.primary,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: ListenableBuilder(
                listenable: _registry,
                builder: (context, _) {
                  final doc = _registry.findDoctorByEmail(widget.email);
                  final status = (doc?['status'] as String?) ?? 'Pending';
                  final bool isVerified = status == 'Verified';
                  final docsCount =
                      (doc?['documents'] as List<dynamic>? ?? []).length;

                  return SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 480),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _buildStatusCard(isVerified),
                            const SizedBox(height: 12),
                            _buildDetailsCard(doc, docsCount),
                            const SizedBox(height: 18),
                            if (isVerified)
                              SizedBox(
                                height: 44,
                                child: ElevatedButton(
                                  onPressed: () {
                                    if (doc != null) {
                                      _registry.setActiveDoctor(doc);
                                    }
                                    Navigator.of(context).pushReplacement(
                                      MaterialPageRoute(
                                        builder: (_) => const DoctorShell(),
                                      ),
                                    );
                                  },
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.secondary,
                                    foregroundColor: Colors.white,
                                    elevation: 0,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  child: const Text(
                                    'Open Dashboard',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              )
                            else ...[
                              SizedBox(
                                height: 44,
                                child: ElevatedButton.icon(
                                  onPressed: _checking
                                      ? null
                                      : () => _syncFromRemote(showToast: true),
                                  icon: _checking
                                      ? const SizedBox(
                                          width: 16,
                                          height: 16,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: Colors.white,
                                          ),
                                        )
                                      : const Icon(
                                          Icons.refresh_rounded,
                                          size: 18,
                                        ),
                                  label: const Text(
                                    'Refresh Status',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.primary,
                                    foregroundColor: Colors.white,
                                    disabledBackgroundColor:
                                        const Color(0xFFE2E8F0),
                                    disabledForegroundColor:
                                        AppColors.textMuted,
                                    elevation: 0,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Expanded(
                                    child: SizedBox(
                                      height: 42,
                                      child: OutlinedButton(
                                        onPressed: () => _openEditDocs(doc),
                                        style: OutlinedButton.styleFrom(
                                          backgroundColor: AppColors.surface,
                                          foregroundColor:
                                              AppColors.textPrimary,
                                          side: const BorderSide(
                                            color: AppColors.border,
                                          ),
                                          shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(12),
                                          ),
                                        ),
                                        child: const Text(
                                          'Edit Docs',
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: SizedBox(
                                      height: 42,
                                      child: TextButton(
                                        onPressed: _backToLogin,
                                        style: TextButton.styleFrom(
                                          foregroundColor: AppColors.error,
                                          backgroundColor:
                                              const Color(0xFFFEF2F2),
                                          shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(12),
                                          ),
                                        ),
                                        child: const Text(
                                          'Sign Out',
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openEditDocs(Map<String, dynamic>? doc) {
    final expRaw = (doc?['experience'] as String? ?? '').split(' ').first;
    final feeRaw =
        (doc?['fee'] as String? ?? '').replaceAll(RegExp(r'[^0-9]'), '');

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => DoctorVerificationUploadScreen(
          fullName: (doc?['name'] as String?) ?? widget.doctorName,
          email: widget.email,
          initialPmdc: doc?['pmdc'] as String?,
          initialSpecialty: doc?['specialty'] as String?,
          initialQualification: doc?['qualification'] as String?,
          initialExperience: expRaw.isEmpty ? null : expRaw,
          initialHospital: doc?['hospital'] as String?,
          initialFee: feeRaw.isEmpty ? null : feeRaw,
          showBackToStatus: true,
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      height: 48,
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
      child: const Center(
        child: Text(
          'Verification Status',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
            letterSpacing: -0.2,
          ),
        ),
      ),
    );
  }

  Widget _buildStatusCard(bool isVerified) {
    final Color accent =
        isVerified ? AppColors.secondary : const Color(0xFFD97706);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 22),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.12),
              shape: BoxShape.circle,
              border: Border.all(color: accent.withValues(alpha: 0.25)),
            ),
            child: Icon(
              isVerified ? Icons.verified_rounded : Icons.schedule_rounded,
              size: 27,
              color: accent,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            isVerified ? 'Verified' : 'Pending Approval',
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
              letterSpacing: -0.2,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            isVerified ? 'Account active' : 'Under admin review',
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _miniStep('Docs', true),
              Container(
                width: 24,
                height: 1.5,
                margin: const EdgeInsets.symmetric(horizontal: 8),
                color: isVerified ? AppColors.secondary : AppColors.border,
              ),
              _miniStep(isVerified ? 'Approved' : 'Review', isVerified),
            ],
          ),
        ],
      ),
    );
  }

  Widget _miniStep(String label, bool done) {
    final Color color = done ? AppColors.secondary : const Color(0xFFD97706);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            done
                ? Icons.check_circle_rounded
                : Icons.radio_button_checked_rounded,
            size: 13,
            color: color,
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailsCard(Map<String, dynamic>? doc, int docsCount) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          _row('Doctor', (doc?['name'] as String?) ?? widget.doctorName),
          const Divider(height: 14, color: Color(0xFFF1F5F9)),
          _row('PMDC #', (doc?['pmdc'] as String?) ?? '—'),
          const Divider(height: 14, color: Color(0xFFF1F5F9)),
          _row('Specialty', (doc?['specialty'] as String?) ?? '—'),
          const Divider(height: 14, color: Color(0xFFF1F5F9)),
          _row('Hospital', (doc?['hospital'] as String?) ?? '—'),
          const Divider(height: 14, color: Color(0xFFF1F5F9)),
          _row('Documents', '$docsCount / 3'),
        ],
      ),
    );
  }

  Widget _row(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }

  void _backToLogin() {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }
}
