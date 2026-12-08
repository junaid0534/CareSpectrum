import 'package:flutter/material.dart';
import '../../../core/app_colors.dart';
import '../../../core/rx_pdf_generator.dart';
import '../../../core/supabase_config.dart';
import '../../../core/supabase_service.dart';
import '../../../models/medical_record.dart';

/// Clean Digital Rx Slip view for a patient's verified E-Prescription.
class PatientPrescriptionDetailScreen extends StatefulWidget {
  final MedicalRecord record;

  const PatientPrescriptionDetailScreen({
    super.key,
    required this.record,
  });

  @override
  State<PatientPrescriptionDetailScreen> createState() =>
      _PatientPrescriptionDetailScreenState();
}

class _PatientPrescriptionDetailScreenState
    extends State<PatientPrescriptionDetailScreen> {
  bool _isGeneratingPdf = false;
  bool _isSyncingReminders = false;
  bool _remindersSynced = false;

  bool get _hasLiveAuth =>
      SupabaseService.instance.isReady &&
      SupabaseConfig.client?.auth.currentUser != null;

  List<String> get _medicines => widget.record.details
      .where((line) => !line.trim().startsWith('Advice:'))
      .toList();

  List<String> get _advices => widget.record.details
      .where((line) => line.trim().startsWith('Advice:'))
      .map((line) => line.replaceFirst(RegExp(r'^Advice:\s*'), '').trim())
      .where((line) => line.isNotEmpty)
      .toList();

  String get _patientName {
    final name = SupabaseService.instance.currentUserDefaults()['fullName'] ?? '';
    return name.isNotEmpty ? name : 'CareSpectrum Patient';
  }

  @override
  void initState() {
    super.initState();
    _checkReminderSyncStatus();
  }

  Future<void> _checkReminderSyncStatus() async {
    if (!_hasLiveAuth) return;
    try {
      final synced =
          await SupabaseService.instance.hasRemindersForRecord(widget.record.id);
      if (mounted && synced) {
        setState(() => _remindersSynced = true);
      }
    } catch (_) {}
  }

  Future<void> _syncToReminders() async {
    if (!_hasLiveAuth) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please sign in to sync medication reminders.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() => _isSyncingReminders = true);
    try {
      final addedCount =
          await SupabaseService.instance.syncPrescriptionToReminders(widget.record);
      if (!mounted) return;
      setState(() {
        _isSyncingReminders = false;
        _remindersSynced = true;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            addedCount > 0
                ? '$addedCount daily dose reminders synced to Medication Reminder! ✓'
                : 'Prescription doses are already synced to your reminders.',
          ),
          backgroundColor: const Color(0xFF059669),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSyncingReminders = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Reminder sync failed: $e'),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _openA4Pdf() async {
    setState(() => _isGeneratingPdf = true);
    try {
      await RxPdfGenerator.previewAndPrint(
        widget.record,
        patientName: _patientName,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not generate A4 PDF: $e'),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _isGeneratingPdf = false);
    }
  }

  Future<void> _shareA4Pdf() async {
    try {
      await RxPdfGenerator.sharePdf(
        widget.record,
        patientName: _patientName,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not share PDF: $e'),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final meds = _medicines;
    final advices = _advices;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(48),
        child: Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: const BorderRadius.only(
              bottomLeft: Radius.circular(20),
              bottomRight: Radius.circular(20),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(
                      Icons.arrow_back_ios_new_rounded,
                      size: 18,
                      color: AppColors.textPrimary,
                    ),
                    onPressed: () => Navigator.pop(context),
                  ),
                  const Expanded(
                    child: Center(
                      child: Text(
                        'Digital E-Prescription',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(
                      Icons.share_outlined,
                      size: 20,
                      color: AppColors.textPrimary,
                    ),
                    tooltip: 'Share A4 PDF',
                    onPressed: _shareA4Pdf,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        children: [
          _buildRxHeaderCard(),
          const SizedBox(height: 14),
          _buildMedicationsPaper(meds),
          if (advices.isNotEmpty) ...[
            const SizedBox(height: 14),
            _buildAdvicesCard(advices),
          ],
          const SizedBox(height: 14),
          _buildVerificationStrip(),
        ],
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: SafeArea(
          top: false,
          child: Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 46,
                  child: OutlinedButton.icon(
                    onPressed:
                        (_isSyncingReminders || _remindersSynced)
                            ? null
                            : _syncToReminders,
                    icon: _isSyncingReminders
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Icon(
                            _remindersSynced
                                ? Icons.alarm_on_rounded
                                : Icons.add_alarm_rounded,
                            size: 18,
                          ),
                    label: Text(
                      _remindersSynced ? 'Synced ✓' : 'Set Reminders',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _remindersSynced
                          ? const Color(0xFF059669)
                          : const Color(0xFF0284C7),
                      side: BorderSide(
                        color: _remindersSynced
                            ? const Color(0xFF10B981)
                            : const Color(0xFF0284C7),
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: SizedBox(
                  height: 46,
                  child: ElevatedButton.icon(
                    onPressed: _isGeneratingPdf ? null : _openA4Pdf,
                    icon: _isGeneratingPdf
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.picture_as_pdf_outlined, size: 18),
                    label: const Text(
                      'A4 Rx PDF',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0284C7),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRxHeaderCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Center(
                  child: Text(
                    '℞',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF0284C7),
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
                      widget.record.doctorOrLab,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Issued on ${widget.record.date}',
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFECFDF5),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  widget.record.fileSize,
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF059669),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(height: 1, color: AppColors.border),
          const SizedBox(height: 12),
          Text(
            widget.record.title,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          if (widget.record.summary.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              widget.record.summary,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
                height: 1.4,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMedicationsPaper(List<String> meds) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'PRESCRIBED MEDICATIONS (${meds.length})',
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.7,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 12),
          if (meds.isEmpty)
            const Text(
              'No medication entries attached.',
              style: TextStyle(fontSize: 12.5, color: AppColors.textMuted),
            )
          else
            ...meds.asMap().entries.map((entry) {
              final idx = entry.key;
              final raw = entry.value;
              final parts = raw.split('—');
              final drugTitle = parts.first.trim();
              final schedule =
                  parts.length > 1 ? parts.sublist(1).join('—').trim() : '';

              return Padding(
                padding: EdgeInsets.only(bottom: idx == meds.length - 1 ? 0 : 10),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 26,
                        height: 26,
                        decoration: BoxDecoration(
                          color: const Color(0xFFEFF6FF),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Center(
                          child: Text(
                            '${idx + 1}',
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF0284C7),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              drugTitle,
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            if (schedule.isNotEmpty) ...[
                              const SizedBox(height: 3),
                              Text(
                                schedule,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: Color(0xFF0284C7),
                                  fontWeight: FontWeight.w500,
                                  height: 1.35,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildAdvicesCard(List<String> advices) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'CLINICAL ADVICE & PRECAUTIONS',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.7,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 10),
          ...advices.map(
            (tip) => Padding(
              padding: const EdgeInsets.only(bottom: 7),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.check_circle_outline_rounded,
                    size: 16,
                    color: Color(0xFF059669),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      tip,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textPrimary,
                        height: 1.35,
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

  Widget _buildVerificationStrip() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFF0FDF4),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFBBF7D0)),
      ),
      child: const Row(
        children: [
          Icon(
            Icons.verified_user_rounded,
            size: 18,
            color: Color(0xFF059669),
          ),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Digitally signed & encrypted by CareSpectrum E-Rx Network.',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w500,
                color: Color(0xFF065F46),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
