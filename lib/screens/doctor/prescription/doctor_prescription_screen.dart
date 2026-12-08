import 'package:flutter/material.dart';
import '../../../core/app_colors.dart';
import '../../../core/portal_registry.dart';
import '../../../core/supabase_service.dart';
import '../../../models/appointment.dart';
import 'rx_add_medicine_sheet.dart';
import 'rx_confirm_issue_sheet.dart';
import 'rx_medicine_list_card.dart';
import 'rx_models.dart';
import 'rx_patient_card.dart';

export 'rx_models.dart' show PrescribedMedicine;

class DoctorPrescriptionScreen extends StatefulWidget {
  final String? appointmentId;
  final String? patientId;
  final String patientName;
  final String patientAgeGender;
  final String mrn;
  final String diagnosis;

  const DoctorPrescriptionScreen({
    super.key,
    this.appointmentId,
    this.patientId,
    this.patientName = 'Patient',
    this.patientAgeGender = 'Adult',
    this.mrn = '#01',
    this.diagnosis = 'Clinical Consultation',
  });

  @override
  State<DoctorPrescriptionScreen> createState() =>
      _DoctorPrescriptionScreenState();
}

class _DoctorPrescriptionScreenState extends State<DoctorPrescriptionScreen> {
  String? _selectedAppointmentId;
  String? _selectedPatientId;
  late String _patientName;
  late String _patientAgeGender;
  late String _mrn;
  late String _diagnosis;
  List<Appointment> _doctorPatients = [];

  final List<PrescribedMedicine> _prescriptions = [];
  final List<PrescribedMedicine> _stoppedPrevious = [];
  final List<String> _selectedAdvices = [];
  String? _previousRxDate;
  bool _isLoadingPrevious = false;

  @override
  void initState() {
    super.initState();
    _selectedAppointmentId = widget.appointmentId;
    _selectedPatientId = widget.patientId;
    _patientName = widget.patientName;
    _patientAgeGender = widget.patientAgeGender;
    _mrn = widget.mrn;
    _diagnosis = widget.diagnosis;
    _initializeRxContext();
  }

  Future<void> _initializeRxContext() async {
    if (!SupabaseService.instance.isReady) return;

    var docId = (PortalRegistry.instance.activeDoctor['id'] ?? '').toString();
    if (!SupabaseService.instance.isUuid(docId)) {
      await PortalRegistry.instance.loadCurrentDoctorProfile();
      docId = (PortalRegistry.instance.activeDoctor['id'] ?? '').toString();
    }

    if (SupabaseService.instance.isUuid(docId)) {
      try {
        final list =
            await SupabaseService.instance.fetchDoctorPatientsForRx(docId);
        if (mounted && list.isNotEmpty) {
          setState(() {
            _doctorPatients = list;
            if (_selectedAppointmentId == null && _selectedPatientId == null) {
              _applyAppointmentContext(list.first);
            }
          });
        }
      } catch (e) {
        debugPrint('Failed to load Rx patients: $e');
      }
    }

    await _loadPreviousDoctorRx(docId: docId);
  }

  void _applyAppointmentContext(Appointment appt) {
    _selectedAppointmentId = appt.id;
    _selectedPatientId = appt.patientId;
    _patientName = (appt.patientName != null && appt.patientName!.isNotEmpty)
        ? appt.patientName!
        : 'Patient';
    final ageLabel = appt.patientAge != null && appt.patientAge!.isNotEmpty
        ? '${appt.patientAge} Y'
        : 'Adult';
    _patientAgeGender = '$ageLabel • ${appt.patientPhone ?? "Patient"}';
    _mrn = appt.tokenNumber ?? '#01';
    _diagnosis =
        (appt.reasonForVisit != null && appt.reasonForVisit!.isNotEmpty)
            ? appt.reasonForVisit!
            : 'Clinical Consultation';
  }

  Future<void> _loadPreviousDoctorRx({String? docId}) async {
    if (!SupabaseService.instance.isReady) return;
    if (_selectedAppointmentId == null && _selectedPatientId == null) return;

    if (mounted) {
      setState(() => _isLoadingPrevious = true);
    }

    try {
      final resolvedDocId = docId ??
          (PortalRegistry.instance.activeDoctor['id'] ?? '').toString();
      final prevRecord =
          await SupabaseService.instance.fetchLatestDoctorRxForPatient(
        appointmentId: _selectedAppointmentId,
        patientId: _selectedPatientId,
        doctorId: SupabaseService.instance.isUuid(resolvedDocId)
            ? resolvedDocId
            : null,
      );
      if (!mounted) return;

      final parsedMeds = <PrescribedMedicine>[];
      final parsedAdvices = <String>[];
      if (prevRecord != null) {
        for (var i = 0; i < prevRecord.details.length; i++) {
          final line = prevRecord.details[i];
          if (line.trim().startsWith('Advice:')) {
            final tip = line.replaceFirst(RegExp(r'^Advice:\s*'), '').trim();
            if (tip.isNotEmpty && RxTemplates.allAdvices.contains(tip)) {
              parsedAdvices.add(tip);
            }
          } else {
            final med = PrescribedMedicine.tryParse(line, index: i);
            if (med != null) parsedMeds.add(med);
          }
        }
      }

      setState(() {
        _prescriptions
          ..clear()
          ..addAll(parsedMeds);
        _stoppedPrevious.clear();
        _selectedAdvices
          ..clear()
          ..addAll(parsedAdvices);
        _previousRxDate = prevRecord?.date;
        _isLoadingPrevious = false;
      });
    } catch (e) {
      debugPrint('Failed to load previous Rx: $e');
      if (mounted) {
        setState(() => _isLoadingPrevious = false);
      }
    }
  }

  Future<void> _openAddMedicine() async {
    final added = await showAddMedicineSheet(context);
    if (added == null || !mounted) return;
    setState(() => _prescriptions.add(added));
  }

  Future<void> _openEditMedicine(int index) async {
    final current = _prescriptions[index];
    final updated = await showAddMedicineSheet(
      context,
      initialMedicine: current,
    );
    if (updated == null || !mounted) return;
    setState(() {
      _prescriptions[index] = updated;
    });
  }

  void _removeMedicineAt(int index) {
    setState(() {
      final removed = _prescriptions.removeAt(index);
      if (removed.isFromPreviousRx) {
        _stoppedPrevious.add(removed);
      }
    });
  }

  void _restoreStopped(PrescribedMedicine med) {
    setState(() {
      _stoppedPrevious.removeWhere((m) => m.id == med.id);
      _prescriptions.add(med);
    });
  }

  Future<void> _issuePrescription() async {
    if (_prescriptions.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please add at least one medicine first.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final issued = await showConfirmIssueRxSheet(
      context: context,
      appointmentId: _selectedAppointmentId,
      patientId: _selectedPatientId,
      patientName: _patientName,
      mrn: _mrn,
      diagnosis: _diagnosis,
      prescriptions: _prescriptions,
      advices: _selectedAdvices,
    );

    if (issued && mounted) {
      Navigator.pop(context, true);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Prescription issued & synced to patient records! ✓'),
          behavior: SnackBarBehavior.floating,
          backgroundColor: Color(0xFF047857),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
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
                        'E-Prescription',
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
                      Icons.delete_sweep_outlined,
                      size: 20,
                      color: AppColors.textSecondary,
                    ),
                    tooltip: 'Clear Medicines',
                    onPressed: () {
                      setState(() {
                        for (final med in _prescriptions) {
                          if (med.isFromPreviousRx) {
                            _stoppedPrevious.add(med);
                          }
                        }
                        _prescriptions.clear();
                      });
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
        children: [
          RxPatientCard(
            patientName: _patientName,
            patientAgeGender: _patientAgeGender,
            mrn: _mrn,
            diagnosis: _diagnosis,
            availablePatients: _doctorPatients,
            allowSwitch: widget.appointmentId == null,
            onSwitchPatient: (appt) {
              setState(() => _applyAppointmentContext(appt));
              _loadPreviousDoctorRx();
            },
          ),
          const SizedBox(height: 12),
          RxMedicineListCard(
            prescriptions: _prescriptions,
            stoppedPrevious: _stoppedPrevious,
            previousRxDate: _previousRxDate,
            isLoadingPrevious: _isLoadingPrevious,
            onAddTap: _openAddMedicine,
            onEditAt: _openEditMedicine,
            onRemoveAt: _removeMedicineAt,
            onRestoreStopped: _restoreStopped,
          ),
          const SizedBox(height: 12),
          _buildAdviceCard(),
          const SizedBox(height: 12),
          _buildSignatureFooter(),
        ],
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          border: const Border(top: BorderSide(color: AppColors.border)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 10,
              offset: const Offset(0, -3),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 46,
            child: ElevatedButton.icon(
              onPressed: _issuePrescription,
              icon: const Icon(Icons.send_rounded, size: 17),
              label: Text(
                'Issue E-Prescription (${_prescriptions.length})',
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF10B981),
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAdviceCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Advice',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: RxTemplates.allAdvices.map((advice) {
              final isChecked = _selectedAdvices.contains(advice);
              return FilterChip(
                label: Text(advice),
                selected: isChecked,
                onSelected: (val) {
                  setState(() {
                    if (val) {
                      _selectedAdvices.add(advice);
                    } else {
                      _selectedAdvices.remove(advice);
                    }
                  });
                },
                selectedColor: const Color(0xFFEFF6FF),
                checkmarkColor: AppColors.primary,
                backgroundColor: AppColors.background,
                labelStyle: TextStyle(
                  fontSize: 11,
                  fontWeight: isChecked ? FontWeight.w600 : FontWeight.w400,
                  color: isChecked ? AppColors.primary : AppColors.textSecondary,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                  side: BorderSide(
                    color: isChecked ? AppColors.primary : AppColors.border,
                  ),
                ),
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildSignatureFooter() {
    final doc = PortalRegistry.instance.activeDoctor;
    final docName = (doc['name'] ?? 'Dr. CareSpectrum').toString();
    final pmdc = (doc['pmdc'] ?? 'PMC Verified').toString();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              '$docName • PMC $pmdc',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          const Icon(
            Icons.verified_user_rounded,
            size: 16,
            color: Color(0xFF059669),
          ),
        ],
      ),
    );
  }
}
