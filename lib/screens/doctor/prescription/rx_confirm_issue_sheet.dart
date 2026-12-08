import 'package:flutter/material.dart';
import '../../../core/app_colors.dart';
import '../../../core/portal_registry.dart';
import '../../../core/supabase_service.dart';
import 'rx_models.dart';

/// Displays the confirmation & digital signature sheet and transmits the Rx to Supabase.
Future<bool> showConfirmIssueRxSheet({
  required BuildContext context,
  required String? appointmentId,
  required String? patientId,
  required String patientName,
  required String mrn,
  required String diagnosis,
  required List<PrescribedMedicine> prescriptions,
  required List<String> advices,
}) async {
  bool isTransmitting = false;
  String? errorMessage;

  final issued = await showModalBottomSheet<bool>(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      return StatefulBuilder(
        builder: (sheetCtx, setSheetState) {
          final doc = PortalRegistry.instance.activeDoctor;
          final docId = (doc['id'] ?? '').toString();
          final docName = (doc['name'] ?? 'Doctor').toString();
          final pmdc = (doc['pmdc'] ?? 'PMC Verified').toString();
          final hospital = (doc['hospital'] ?? 'CareSpectrum Clinic').toString();

          return Container(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
            decoration: const BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.border,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Row(
                    children: [
                      Icon(
                        Icons.verified_rounded,
                        size: 22,
                        color: Color(0xFF10B981),
                      ),
                      SizedBox(width: 8),
                      Text(
                        'Confirm & Sign E-Prescription',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Issuing ${prescriptions.length} medicines for $patientName ($mrn). This syncs directly to the patient\'s Prescriptions record.',
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textSecondary,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.security_rounded,
                          size: 18,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Signed by: $docName',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              Text(
                                'PMC $pmdc • $hospital',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 10.5,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (errorMessage != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEF2F2),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFFECACA)),
                      ),
                      child: Text(
                        errorMessage!,
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: Color(0xFF991B1B),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed:
                              isTransmitting ? null : () => Navigator.pop(ctx, false),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            side: const BorderSide(color: AppColors.border),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          child: const Text(
                            'Review',
                            style: TextStyle(color: AppColors.textSecondary),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: isTransmitting
                              ? null
                              : () async {
                                  final details = <String>[
                                    ...prescriptions.map((m) => m.toRecordLine()),
                                    ...advices.map((a) => 'Advice: $a'),
                                  ];

                                  if (SupabaseService.instance.isReady) {
                                    if (appointmentId == null &&
                                        patientId == null) {
                                      setSheetState(() {
                                        errorMessage =
                                            'No booked patient selected. Tap "Switch" to choose a patient.';
                                      });
                                      return;
                                    }
                                    setSheetState(() {
                                      isTransmitting = true;
                                      errorMessage = null;
                                    });
                                    try {
                                      await SupabaseService.instance
                                          .issuePrescription(
                                        appointmentId: appointmentId,
                                        patientId: patientId,
                                        doctorId:
                                            SupabaseService.instance.isUuid(docId)
                                                ? docId
                                                : null,
                                        doctorName: docName,
                                        hospitalName: hospital,
                                        title: 'E-Prescription ($diagnosis)',
                                        summary:
                                            '${prescriptions.length} medicines prescribed for $patientName ($mrn).',
                                        medicationDetails: details,
                                      );
                                    } catch (e) {
                                      if (sheetCtx.mounted) {
                                        setSheetState(() {
                                          isTransmitting = false;
                                          errorMessage =
                                              'Failed to transmit Rx: $e';
                                        });
                                      }
                                      return;
                                    }
                                  }

                                  if (ctx.mounted) Navigator.pop(ctx, true);
                                },
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            backgroundColor: const Color(0xFF10B981),
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                            elevation: 0,
                          ),
                          child: isTransmitting
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Text(
                                  'Confirm & Issue',
                                  style: TextStyle(fontWeight: FontWeight.w700),
                                ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      );
    },
  );

  return issued == true;
}
