import 'package:flutter/material.dart';
import '../../../core/app_colors.dart';

class PrescribedMedicine {
  final String id;
  final String name;
  final String form; // Tab, Cap, Syr, Inj
  final String dosage;
  final String frequency; // OD, BD, TDS, SOS
  final String timing; // After Meals, Before Meals
  final String duration;
  final String instructions;

  PrescribedMedicine({
    required this.id,
    required this.name,
    required this.form,
    required this.dosage,
    required this.frequency,
    required this.timing,
    required this.duration,
    this.instructions = '',
  });
}

class DoctorPrescriptionScreen extends StatefulWidget {
  final String patientName;
  final String patientAgeGender;
  final String mrn;
  final String diagnosis;

  const DoctorPrescriptionScreen({
    super.key,
    this.patientName = 'Junaid Tariq',
    this.patientAgeGender = '24 Y • Male',
    this.mrn = '#CS-89241',
    this.diagnosis = 'Post-Laparoscopic Cholecystectomy (Day 3)',
  });

  @override
  State<DoctorPrescriptionScreen> createState() => _DoctorPrescriptionScreenState();
}

class _DoctorPrescriptionScreenState extends State<DoctorPrescriptionScreen> {
  final List<PrescribedMedicine> _prescriptions = [
    PrescribedMedicine(
      id: 'MED-1',
      name: 'Cefixime (Suprax)',
      form: 'Tab',
      dosage: '400 mg',
      frequency: 'OD (Once Daily)',
      timing: 'After Meals',
      duration: '5 Days',
      instructions: 'Complete antibiotic course without skipping.',
    ),
    PrescribedMedicine(
      id: 'MED-2',
      name: 'Paracetamol (Panadol Extra)',
      form: 'Tab',
      dosage: '500 mg',
      frequency: 'SOS (As Needed)',
      timing: 'After Meals',
      duration: '3 Days',
      instructions: 'Take only when pain or fever occurs.',
    ),
    PrescribedMedicine(
      id: 'MED-3',
      name: 'Omeprazole (Risek)',
      form: 'Cap',
      dosage: '20 mg',
      frequency: 'OD (Once Daily)',
      timing: 'Before Breakfast',
      duration: '14 Days',
      instructions: '30 mins before morning meal.',
    ),
  ];

  // Quick templates
  final List<String> _quickDrugs = const [
    'Cefixime 400mg',
    'Augmentin 625mg',
    'Tramadol 50mg',
    'Metronidazole 400mg',
    'Diclofenac 50mg',
    'Linezolid 600mg',
  ];

  // Form State for new medicine
  final TextEditingController _drugNameCtrl = TextEditingController();
  final TextEditingController _dosageCtrl = TextEditingController(text: '1 Tablet');
  final TextEditingController _instructionsCtrl = TextEditingController();

  String _selectedForm = 'Tab';
  String _selectedFrequency = 'BD (Twice Daily)';
  String _selectedTiming = 'After Meals';
  String _selectedDuration = '5 Days';

  final List<String> _forms = const ['Tab', 'Cap', 'Inj', 'Syr'];
  final List<String> _frequencies = const [
    'OD (1-0-0)',
    'BD (1-0-1)',
    'TDS (1-1-1)',
    'QID (1-1-1-1)',
    'SOS (As needed)',
  ];
  final List<String> _timings = const [
    'After Meals',
    'Before Meals',
    'With Meals',
    'At Bedtime',
  ];
  final List<String> _durations = const ['3 Days', '5 Days', '7 Days', '10 Days', '14 Days'];

  // Clinical Advice Chips
  final List<String> _selectedAdvices = [
    'Keep surgical dressing clean & dry',
    'Avoid lifting weights > 5kg for 2 weeks',
  ];

  final List<String> _allAdvices = const [
    'Keep surgical dressing clean & dry',
    'Avoid lifting weights > 5kg for 2 weeks',
    'Report immediately if fever > 100.4°F',
    'High protein & low-fat diet',
    'Suture removal scheduled in 7 days',
    'Adequate oral fluid intake (2.5L/day)',
  ];

  @override
  void dispose() {
    _drugNameCtrl.dispose();
    _dosageCtrl.dispose();
    _instructionsCtrl.dispose();
    super.dispose();
  }

  void _addMedicine() {
    final name = _drugNameCtrl.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter or select a medicine name.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() {
      _prescriptions.add(
        PrescribedMedicine(
          id: 'MED-${DateTime.now().millisecondsSinceEpoch}',
          name: name,
          form: _selectedForm,
          dosage: _dosageCtrl.text.trim().isEmpty ? '1 Unit' : _dosageCtrl.text.trim(),
          frequency: _selectedFrequency,
          timing: _selectedTiming,
          duration: _selectedDuration,
          instructions: _instructionsCtrl.text.trim(),
        ),
      );
      _drugNameCtrl.clear();
      _instructionsCtrl.clear();
      _dosageCtrl.text = '1 Tablet';
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$name added to prescription.'),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 1),
      ),
    );
  }

  void _applyTemplate(String title) {
    setState(() {
      if (title.contains('Cholecystectomy')) {
        _prescriptions.clear();
        _prescriptions.addAll([
          PrescribedMedicine(
            id: 'T-1',
            name: 'Cefixime 400mg',
            form: 'Tab',
            dosage: '1 Tab',
            frequency: 'OD (Once Daily)',
            timing: 'After Meals',
            duration: '5 Days',
            instructions: 'Post-op antibiotic prophylaxis.',
          ),
          PrescribedMedicine(
            id: 'T-2',
            name: 'Paracetamol 500mg',
            form: 'Tab',
            dosage: '1 Tab',
            frequency: 'SOS (As Needed)',
            timing: 'After Meals',
            duration: '3 Days',
            instructions: 'For mild abdominal discomfort.',
          ),
          PrescribedMedicine(
            id: 'T-3',
            name: 'Omeprazole 20mg',
            form: 'Cap',
            dosage: '1 Cap',
            frequency: 'OD (Once Daily)',
            timing: 'Before Breakfast',
            duration: '14 Days',
            instructions: 'Acid suppression.',
          ),
        ]);
      } else if (title.contains('SSI Infection')) {
        _prescriptions.add(
          PrescribedMedicine(
            id: 'T-4',
            name: 'Linezolid 600mg',
            form: 'Tab',
            dosage: '1 Tab',
            frequency: 'BD (Twice Daily)',
            timing: 'After Meals',
            duration: '7 Days',
            instructions: 'Targeted MRSA / SSI wound management.',
          ),
        );
      }
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Template "$title" loaded.'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _confirmAndTransmitPrescription() {
    if (_prescriptions.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Cannot transmit an empty prescription.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(20),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(24),
            topRight: Radius.circular(24),
          ),
        ),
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
                Icon(Icons.verified_rounded, size: 22, color: Color(0xFF10B981)),
                SizedBox(width: 8),
                Text(
                  'Confirm & Digitally Sign Rx',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              'Transmitting ${_prescriptions.length} prescribed medications for ${widget.patientName} (${widget.mrn}). This will sync to patient portal and dispatch to hospital pharmacy.',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w400,
                color: AppColors.textSecondary,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.border),
              ),
              child: const Row(
                children: [
                  Icon(Icons.security_rounded, size: 18, color: AppColors.primary),
                  SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Signed by: Dr. Salman Haider',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                        ),
                        Text(
                          'PMC #48102-S • Timestamped & Encrypted',
                          style: TextStyle(fontSize: 10, color: AppColors.textMuted),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(ctx),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      side: const BorderSide(color: AppColors.border),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    child: const Text('Review Again', style: TextStyle(color: AppColors.textSecondary)),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(ctx);
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Prescription issued & transmitted successfully! 💊✓'),
                          behavior: SnackBarBehavior.floating,
                          backgroundColor: Color(0xFF047857),
                        ),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      backgroundColor: const Color(0xFF10B981),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      elevation: 0,
                    ),
                    child: const Text(
                      'Confirm & Issue',
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            // 1. BRAND HEADER (CareSpectrum Standard 48px)
            _buildStandardHeader(),

            // 2. SCROLLABLE FORM CONTENT
            Expanded(
              child: ListView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 30),
                children: [
                  // Patient Context Hero Card
                  _buildPatientContextCard(),

                  const SizedBox(height: 12),

                  // Quick Surgical Templates Bar
                  _buildQuickTemplatesStrip(),

                  const SizedBox(height: 14),

                  // Active Prescriptions List
                  _buildActivePrescriptionsSection(),

                  const SizedBox(height: 16),

                  // Add New Medicine Form Card
                  _buildAddMedicineCard(),

                  const SizedBox(height: 16),

                  // Clinical Precautions & Surgical Advice
                  _buildClinicalAdvicesCard(),

                  const SizedBox(height: 16),

                  // Doctor Signature & Stamp Preview
                  _buildDoctorSignatureStamp(),

                  const SizedBox(height: 20),

                  // Bottom Transmit Button
                  _buildTransmitButton(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // =========================================================================
  // 1. BRAND HEADER (48px Standard, Radius 22)
  // =========================================================================
  Widget _buildStandardHeader() {
    return Container(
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
            offset: const Offset(0, 3),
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
            'Digital e-Prescription (Rx)',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          InkWell(
            onTap: () {
              setState(() => _prescriptions.clear());
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Prescription cleared.'),
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
            borderRadius: BorderRadius.circular(8),
            child: Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.border),
              ),
              child: const Center(
                child: Icon(
                  Icons.refresh_rounded,
                  size: 16,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================================
  // 2. PATIENT CONTEXT HERO CARD
  // =========================================================================
  Widget _buildPatientContextCard() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.patientName,
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${widget.patientAgeGender} • MRN: ${widget.mrn}',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Text(
                  'Active Patient',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF0284C7),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Divider(height: 1, color: AppColors.border),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.healing_rounded, size: 14, color: AppColors.primary),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  widget.diagnosis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          // Allergy Tag
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFFFEF2F2),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: const Color(0xFFFCA5A5)),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.warning_amber_rounded, size: 13, color: Color(0xFFDC2626)),
                SizedBox(width: 5),
                Text(
                  'Allergy: Penicillin (Severe Anaphylaxis Risk)',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF991B1B),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================================
  // 3. QUICK SURGICAL TEMPLATES STRIP
  // =========================================================================
  Widget _buildQuickTemplatesStrip() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Quick 1-Tap Regimens',
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 6),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          child: Row(
            children: [
              _buildTemplateChip(
                label: 'Post-Lap Choly Standard',
                icon: Icons.flash_on_rounded,
                color: AppColors.primary,
                onTap: () => _applyTemplate('Cholecystectomy Regimen'),
              ),
              _buildTemplateChip(
                label: '+ Add SSI Infection Booster',
                icon: Icons.shield_rounded,
                color: const Color(0xFFDC2626),
                onTap: () => _applyTemplate('SSI Infection Booster'),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTemplateChip({
    required String label,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: color.withValues(alpha: 0.3)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 13, color: color),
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
        ),
      ),
    );
  }

  // =========================================================================
  // 4. ACTIVE PRESCRIBED MEDICINES LIST
  // =========================================================================
  Widget _buildActivePrescriptionsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                const Text(
                  'Prescribed Drugs',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF6FF),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '${_prescriptions.length}',
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ],
            ),
            const Text(
              'Rx Ordered',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: AppColors.textMuted,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (_prescriptions.isEmpty)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 20),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: const Center(
              child: Text(
                'No medicines prescribed yet. Add below.',
                style: TextStyle(fontSize: 12, color: AppColors.textMuted),
              ),
            ),
          )
        else
          ..._prescriptions.asMap().entries.map((entry) {
            final idx = entry.key;
            final med = entry.value;
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _buildMedicineCard(med, idx),
            );
          }),
      ],
    );
  }

  Widget _buildMedicineCard(PrescribedMedicine med, int index) {
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Center(
                  child: Text(
                    med.form,
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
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
                      med.name,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      '${med.dosage} • ${med.frequency}',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: Color(0xFF0284C7),
                      ),
                    ),
                  ],
                ),
              ),
              InkWell(
                onTap: () {
                  setState(() => _prescriptions.removeAt(index));
                },
                borderRadius: BorderRadius.circular(6),
                child: const Padding(
                  padding: EdgeInsets.all(4),
                  child: Icon(Icons.close_rounded, size: 16, color: Color(0xFF94A3B8)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          // Chips Row
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              _buildSmallChip(med.timing, Icons.access_time_rounded, const Color(0xFF64748B)),
              _buildSmallChip(med.duration, Icons.calendar_today_rounded, const Color(0xFF10B981)),
            ],
          ),
          if (med.instructions.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              'Note: ${med.instructions}',
              style: const TextStyle(
                fontSize: 10.5,
                fontStyle: FontStyle.italic,
                color: Color(0xFF475569),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSmallChip(String label, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(fontSize: 10, fontWeight: FontWeight.w500, color: color),
          ),
        ],
      ),
    );
  }

  // =========================================================================
  // 5. ADD NEW MEDICINE FORM CARD
  // =========================================================================
  Widget _buildAddMedicineCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.add_circle_outline_rounded, size: 18, color: AppColors.primary),
              SizedBox(width: 8),
              Text(
                'Add Drug to Prescription',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Quick Select Drug Chips
          const Text(
            'Frequently Prescribed:',
            style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w500, color: AppColors.textMuted),
          ),
          const SizedBox(height: 5),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: _quickDrugs.map((drug) {
              return InkWell(
                onTap: () => setState(() => _drugNameCtrl.text = drug),
                borderRadius: BorderRadius.circular(6),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Text(
                    drug,
                    style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w500, color: AppColors.textPrimary),
                  ),
                ),
              );
            }).toList(),
          ),

          const SizedBox(height: 12),

          // Medicine Name Input
          TextField(
            controller: _drugNameCtrl,
            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500),
            decoration: InputDecoration(
              labelText: 'Medicine Name & Brand',
              labelStyle: const TextStyle(fontSize: 11.5, color: AppColors.textMuted),
              hintText: 'e.g. Cefixime, Augmentin, Tramadol',
              hintStyle: const TextStyle(fontSize: 11.5, color: Color(0xFF94A3B8)),
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              filled: true,
              fillColor: AppColors.background,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: AppColors.primary, width: 1.2),
              ),
            ),
          ),

          const SizedBox(height: 10),

          // Formulation (Tab / Cap / Inj / Syr)
          Row(
            children: [
              const Text('Form:', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: AppColors.textMuted)),
              const SizedBox(width: 8),
              Expanded(
                child: Wrap(
                  spacing: 6,
                  children: _forms.map((f) {
                    final isSel = _selectedForm == f;
                    return ChoiceChip(
                      label: Text(f),
                      selected: isSel,
                      onSelected: (_) => setState(() => _selectedForm = f),
                      labelStyle: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: isSel ? Colors.white : AppColors.textSecondary,
                      ),
                      selectedColor: AppColors.primary,
                      backgroundColor: AppColors.background,
                      visualDensity: VisualDensity.compact,
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    );
                  }).toList(),
                ),
              ),
            ],
          ),

          const SizedBox(height: 10),

          // Dosage / Strength input
          TextField(
            controller: _dosageCtrl,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
            decoration: InputDecoration(
              labelText: 'Dose & Quantity',
              labelStyle: const TextStyle(fontSize: 11, color: AppColors.textMuted),
              hintText: 'e.g. 400 mg, 1 Tab, 2 Puffs',
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              filled: true,
              fillColor: AppColors.background,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: AppColors.border)),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: AppColors.border)),
              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: AppColors.primary, width: 1.2)),
            ),
          ),

          const SizedBox(height: 10),

          // Frequency Pills
          const Text('Frequency:', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: AppColors.textMuted)),
          const SizedBox(height: 5),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: _frequencies.map((freq) {
              final isSel = _selectedFrequency == freq;
              return InkWell(
                onTap: () => setState(() => _selectedFrequency = freq),
                borderRadius: BorderRadius.circular(6),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: isSel ? AppColors.primary : AppColors.background,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: isSel ? AppColors.primary : AppColors.border),
                  ),
                  child: Text(
                    freq,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: isSel ? FontWeight.w600 : FontWeight.w400,
                      color: isSel ? Colors.white : AppColors.textPrimary,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),

          const SizedBox(height: 10),

          // Intake Timing
          const Text('Timing:', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: AppColors.textMuted)),
          const SizedBox(height: 5),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: _timings.map((t) {
              final isSel = _selectedTiming == t;
              return InkWell(
                onTap: () => setState(() => _selectedTiming = t),
                borderRadius: BorderRadius.circular(6),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: isSel ? const Color(0xFF0284C7) : AppColors.background,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: isSel ? const Color(0xFF0284C7) : AppColors.border),
                  ),
                  child: Text(
                    t,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: isSel ? FontWeight.w600 : FontWeight.w400,
                      color: isSel ? Colors.white : AppColors.textPrimary,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),

          const SizedBox(height: 10),

          // Duration Pills
          const Text('Duration:', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: AppColors.textMuted)),
          const SizedBox(height: 5),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: _durations.map((d) {
              final isSel = _selectedDuration == d;
              return InkWell(
                onTap: () => setState(() => _selectedDuration = d),
                borderRadius: BorderRadius.circular(6),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: isSel ? const Color(0xFF10B981) : AppColors.background,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: isSel ? const Color(0xFF10B981) : AppColors.border),
                  ),
                  child: Text(
                    d,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: isSel ? FontWeight.w600 : FontWeight.w400,
                      color: isSel ? Colors.white : AppColors.textPrimary,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),

          const SizedBox(height: 10),

          // Additional Note
          TextField(
            controller: _instructionsCtrl,
            style: const TextStyle(fontSize: 12),
            decoration: InputDecoration(
              labelText: 'Special Instruction (Optional)',
              labelStyle: const TextStyle(fontSize: 11, color: AppColors.textMuted),
              hintText: 'e.g. Do not crush, take with plenty of water',
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              filled: true,
              fillColor: AppColors.background,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: AppColors.border)),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: AppColors.border)),
              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: AppColors.primary, width: 1.2)),
            ),
          ),

          const SizedBox(height: 12),

          // Add Drug Button
          SizedBox(
            width: double.infinity,
            height: 38,
            child: ElevatedButton.icon(
              onPressed: _addMedicine,
              icon: const Icon(Icons.add_rounded, size: 16),
              label: const Text('Add to Prescription'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================================
  // 6. CLINICAL ADVICES & SURGICAL PRECAUTIONS
  // =========================================================================
  Widget _buildClinicalAdvicesCard() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.shield_outlined, size: 17, color: Color(0xFF0284C7)),
              SizedBox(width: 8),
              Text(
                'Surgical Advice & Precautions',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: _allAdvices.map((advice) {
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
                  fontSize: 10.5,
                  fontWeight: isChecked ? FontWeight.w600 : FontWeight.w400,
                  color: isChecked ? AppColors.primary : AppColors.textSecondary,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(6),
                  side: BorderSide(color: isChecked ? AppColors.primary : const Color(0xFFE2E8F0)),
                ),
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  // =========================================================================
  // 7. DOCTOR SIGNATURE & PMC STAMP
  // =========================================================================
  Widget _buildDoctorSignatureStamp() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Dr. Salman Haider',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
              ),
              Text(
                'Consultant Laparoscopic Surgeon',
                style: TextStyle(fontSize: 10.5, color: Color(0xFF0284C7), fontWeight: FontWeight.w500),
              ),
              SizedBox(height: 2),
              Text(
                'PMC #48102-S • Shifa Int. Hospital',
                style: TextStyle(fontSize: 9.5, color: AppColors.textMuted),
              ),
            ],
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFFECFDF5),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFA7F3D0)),
            ),
            child: const Column(
              children: [
                Icon(Icons.verified_user_rounded, size: 16, color: Color(0xFF059669)),
                SizedBox(height: 2),
                Text(
                  'Verified Rx',
                  style: TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: Color(0xFF047857)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================================
  // 8. BOTTOM TRANSMIT BUTTON
  // =========================================================================
  Widget _buildTransmitButton() {
    return SizedBox(
      width: double.infinity,
      height: 44,
      child: ElevatedButton.icon(
        onPressed: _confirmAndTransmitPrescription,
        icon: const Icon(Icons.send_rounded, size: 16),
        label: Text('Issue & Transmit Prescription (${_prescriptions.length} Meds)'),
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF10B981),
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}
