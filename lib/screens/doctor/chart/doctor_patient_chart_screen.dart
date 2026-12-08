import 'package:flutter/material.dart';
import '../../../core/app_colors.dart';
import '../consultation/doctor_video_consultation_screen.dart';
import 'doctor_add_clinical_note_screen.dart';
import '../prescription/doctor_prescription_screen.dart';

class DoctorPatientChartScreen extends StatefulWidget {
  final String? appointmentId;
  final String? patientId;
  final String patientName;
  final String patientAgeGender;
  final String mrn;
  final String diagnosis;
  final String bloodGroup;
  final String allergyWarning;

  const DoctorPatientChartScreen({
    super.key,
    this.appointmentId,
    this.patientId,
    this.patientName = 'Junaid Tariq',
    this.patientAgeGender = '24 Y • Male',
    this.mrn = '#CS-89241',
    this.diagnosis = 'Post-Laparoscopic Cholecystectomy (Day 3)',
    this.bloodGroup = 'B Positive',
    this.allergyWarning = 'Penicillin (Severe Anaphylaxis Risk)',
  });

  @override
  State<DoctorPatientChartScreen> createState() => _DoctorPatientChartScreenState();
}

class _DoctorPatientChartScreenState extends State<DoctorPatientChartScreen> {
  // Current Active Tab (0: Vitals, 1: Labs, 2: Medications, 3: SOAP Notes)
  int _activeTabIndex = 0;

  // Editable SOAP Note fields for quick addition
  final TextEditingController _noteSubjectiveCtrl = TextEditingController(
    text: 'Patient reports mild umbilical port soreness, afebrile, tolerating oral diet well.',
  );
  final TextEditingController _noteAssessmentCtrl = TextEditingController(
    text: 'Post-op recovery satisfactory. Surgical wound clean and dry, no signs of SSI.',
  );

  @override
  void dispose() {
    _noteSubjectiveCtrl.dispose();
    _noteAssessmentCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            // ==========================================
            // 1. BRAND HEADER (CareSpectrum 48px Standard)
            // ==========================================
            _buildStandardHeader(),

            // ==========================================
            // 2. SCROLLABLE CLINICAL CONTENT
            // ==========================================
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                children: [
                  // Patient Demographic Card
                  _buildPatientDemographicCard(),

                  const SizedBox(height: 12),

                  // Critical Allergy Banner
                  _buildAllergyBanner(),

                  const SizedBox(height: 14),

                  // Full-Width Segment Switcher
                  _buildTabSwitcher(),

                  const SizedBox(height: 14),

                  // Dynamic Tab Content
                  _buildActiveTabContent(),
                ],
              ),
            ),

            // ==========================================
            // 3. BOTTOM CLINICAL ACTION DOCK
            // ==========================================
            _buildBottomDock(),
          ],
        ),
      ),
    );
  }

  // =========================================================================
  // 1. BRAND HEADER (Strict CareSpectrum Standard 48px)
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
              child: const Center(
                child: Icon(
                  Icons.arrow_back_ios_new_rounded,
                  size: 15,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ),
          const Text(
            'Patient Clinical Chart',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          InkWell(
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Exporting official EMR PDF chart...'),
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
                  Icons.print_outlined,
                  size: 16,
                  color: AppColors.primary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================================
  // 2. PATIENT DEMOGRAPHIC CARD
  // =========================================================================
  Widget _buildPatientDemographicCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          // Initials Avatar
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF2563EB), Color(0xFF1D4ED8)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Center(
              child: Text(
                widget.patientName.split(' ').map((n) => n.isNotEmpty ? n[0] : '').take(2).join(),
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      widget.patientName,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEFF6FF),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        widget.mrn,
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  '${widget.patientAgeGender} • Blood: ${widget.bloodGroup}',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(Icons.medical_services_outlined, size: 12, color: Color(0xFF0284C7)),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        widget.diagnosis,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFF0284C7),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================================
  // 3. ALLERGY WARNING BANNER
  // =========================================================================
  Widget _buildAllergyBanner() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF2F2),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFFECACA)),
      ),
      child: Row(
        children: [
          const Icon(Icons.warning_amber_rounded, size: 18, color: Color(0xFFDC2626)),
          const SizedBox(width: 8),
          Expanded(
            child: RichText(
              text: TextSpan(
                style: const TextStyle(fontSize: 11, color: Color(0xFF991B1B)),
                children: [
                  const TextSpan(
                    text: 'Allergy Alert: ',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  TextSpan(
                    text: widget.allergyWarning,
                    style: const TextStyle(fontWeight: FontWeight.w500),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================================
  // 4. FULL-WIDTH TAB SWITCHER
  // =========================================================================
  Widget _buildTabSwitcher() {
    final tabs = ['Vitals', 'Labs', 'Meds', 'Notes'];

    return Container(
      height: 38,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: const Color(0xFFE2E8F0),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: List.generate(tabs.length, (i) {
          final isSelected = _activeTabIndex == i;
          return Expanded(
            child: InkWell(
              onTap: () => setState(() => _activeTabIndex = i),
              borderRadius: BorderRadius.circular(8),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isSelected ? Colors.white : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.05),
                            blurRadius: 4,
                            offset: const Offset(0, 1),
                          ),
                        ]
                      : null,
                ),
                child: Text(
                  tabs[i],
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                    color: isSelected ? AppColors.primary : AppColors.textSecondary,
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  // =========================================================================
  // 5. ACTIVE TAB CONTENT
  // =========================================================================
  Widget _buildActiveTabContent() {
    switch (_activeTabIndex) {
      case 0:
        return _buildVitalsSection();
      case 1:
        return _buildLabsSection();
      case 2:
        return _buildMedicationsSection();
      case 3:
      default:
        return _buildSoapNotesSection();
    }
  }

  // --- TAB 1: VITALS ---
  Widget _buildVitalsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Current Post-Op Vitals',
              style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
            ),
            Text(
              'Recorded: Today 02:40 PM',
              style: TextStyle(fontSize: 10, color: AppColors.textMuted, fontWeight: FontWeight.w500),
            ),
          ],
        ),
        const SizedBox(height: 10),

        // 2x2 Grid of Vital Indicators
        Row(
          children: [
            Expanded(
              child: _buildVitalPill(
                icon: Icons.favorite_rounded,
                iconColor: const Color(0xFFEF4444),
                label: 'Heart Rate',
                value: '72',
                unit: 'bpm',
                status: 'Normal',
                statusColor: const Color(0xFF10B981),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _buildVitalPill(
                icon: Icons.speed_rounded,
                iconColor: const Color(0xFF0284C7),
                label: 'Blood Pressure',
                value: '118/78',
                unit: 'mmHg',
                status: 'Optimal',
                statusColor: const Color(0xFF10B981),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _buildVitalPill(
                icon: Icons.thermostat_rounded,
                iconColor: const Color(0xFFF59E0B),
                label: 'Temperature',
                value: '98.6',
                unit: '°F',
                status: 'Afebrile',
                statusColor: const Color(0xFF10B981),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _buildVitalPill(
                icon: Icons.air_rounded,
                iconColor: const Color(0xFF10B981),
                label: 'SpO2 Oxygen',
                value: '99',
                unit: '%',
                status: 'Room Air',
                statusColor: const Color(0xFF10B981),
              ),
            ),
          ],
        ),

        const SizedBox(height: 14),
        _buildDottedLine(),
        const SizedBox(height: 14),

        // Pain Assessment Scale
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Visual Pain Score (VAS)',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                  ),
                  Text(
                    '3 / 10 • Mild Pain',
                    style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: Color(0xFFF59E0B)),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: const LinearProgressIndicator(
                  value: 0.3,
                  minHeight: 8,
                  backgroundColor: Color(0xFFF1F5F9),
                  valueColor: AlwaysStoppedAnimation<Color>(Color(0xFFF59E0B)),
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Localized mild surgical site ache at umbilical port during ambulation.',
                style: TextStyle(fontSize: 10.5, color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildVitalPill({
    required IconData icon,
    required Color iconColor,
    required String label,
    required String value,
    required String unit,
    required String status,
    required Color statusColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(icon, size: 18, color: iconColor),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  status,
                  style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w500, color: statusColor),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                value,
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
              ),
              const SizedBox(width: 3),
              Text(
                unit,
                style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w400, color: AppColors.textMuted),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w500, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }

  // --- TAB 2: LABS & DIAGNOSTICS ---
  Widget _buildLabsSection() {
    final labs = [
      {
        'title': 'Complete Blood Count (CBC)',
        'date': 'Yesterday, 06:15 PM',
        'result': 'WBC: 7.4 x 10⁹/L (Normal) • Hb: 13.8 g/dL',
        'status': 'Normal',
        'statusColor': const Color(0xFF10B981),
      },
      {
        'title': 'Liver Function Test (LFT)',
        'date': 'Day of Surgery',
        'result': 'ALT: 28 U/L • Total Bilirubin: 0.7 mg/dL',
        'status': 'Normal',
        'statusColor': const Color(0xFF10B981),
      },
      {
        'title': 'Post-Op Ultrasound Abdomen',
        'date': 'Post-Op Day 1',
        'result': 'Gallbladder bed clean. No free fluid or hematoma.',
        'status': 'Verified',
        'statusColor': const Color(0xFF0284C7),
      },
      {
        'title': 'SSI Wound Exudate Culture',
        'date': 'Ordered Today',
        'result': 'Sample plated in pathology lab. Incubation in progress.',
        'status': 'Pending',
        'statusColor': const Color(0xFFF59E0B),
      },
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Diagnostic Reports & Pathology',
          style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
        ),
        const SizedBox(height: 10),
        ...labs.map((lab) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          lab['title'] as String,
                          style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: (lab['statusColor'] as Color).withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          lab['status'] as String,
                          style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w500, color: lab['statusColor'] as Color),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    lab['date'] as String,
                    style: const TextStyle(fontSize: 10, color: AppColors.textMuted, fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    lab['result'] as String,
                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  // --- TAB 3: MEDICATIONS ---
  Widget _buildMedicationsSection() {
    final meds = [
      {
        'name': 'Tab. Cefixime (Suprax)',
        'dose': '400 mg • Once Daily',
        'duration': '5 Days remaining',
        'tag': 'Oral Antibiotic',
        'isUrgent': false,
      },
      {
        'name': 'Tab. Paracetamol (Panadol Extra)',
        'dose': '500 mg • SOS for mild pain',
        'duration': 'Max 3 tablets / day',
        'tag': 'Analgesic',
        'isUrgent': false,
      },
      {
        'name': 'Cap. Omeprazole (Risek)',
        'dose': '20 mg • Before breakfast',
        'duration': '14 Days course',
        'tag': 'PPI Antacid',
        'isUrgent': false,
      },
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Active Prescriptions',
              style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
            ),
            InkWell(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => DoctorPrescriptionScreen(
                      appointmentId: widget.appointmentId,
                      patientId: widget.patientId,
                      patientName: widget.patientName,
                      patientAgeGender: widget.patientAgeGender,
                      mrn: widget.mrn,
                      diagnosis: widget.diagnosis,
                    ),
                  ),
                );
              },
              child: const Text(
                '+ Add Rx',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.primary),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        ...meds.map((m) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.medication_rounded, size: 20, color: AppColors.primary),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          m['name'] as String,
                          style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${m['dose']} • ${m['duration']}',
                          style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w400, color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      m['tag'] as String,
                      style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w500, color: AppColors.textMuted),
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  // --- TAB 4: SOAP CLINICAL NOTES ---
  Widget _buildSoapNotesSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Clinical Progress Note (SOAP)',
              style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
            ),
            InkWell(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => DoctorAddClinicalNoteScreen(
                      patientName: widget.patientName,
                      patientAgeGender: widget.patientAgeGender,
                      mrn: widget.mrn,
                      diagnosis: widget.diagnosis,
                    ),
                  ),
                );
              },
              child: const Text(
                '+ Add Note',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.primary),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),

        // Subjective
        _buildSoapField(
          label: 'S (Subjective):',
          text: _noteSubjectiveCtrl.text,
          icon: Icons.person_outline_rounded,
          color: const Color(0xFF0284C7),
        ),
        const SizedBox(height: 8),

        // Objective
        _buildSoapField(
          label: 'O (Objective):',
          text: 'Vitals stable. Abdomen soft, non-tender away from port sites. Incisions dry with minimal serous fluid.',
          icon: Icons.visibility_outlined,
          color: const Color(0xFF10B981),
        ),
        const SizedBox(height: 8),

        // Assessment
        _buildSoapField(
          label: 'A (Assessment):',
          text: _noteAssessmentCtrl.text,
          icon: Icons.analytics_outlined,
          color: const Color(0xFF8B5CF6),
        ),
        const SizedBox(height: 8),

        // Plan
        _buildSoapField(
          label: 'P (Plan):',
          text: 'Continue oral antibiotic prophylaxis. Suture removal scheduled for Post-Op Day 7. Return to clinic if fever > 100.4°F.',
          icon: Icons.checklist_rounded,
          color: const Color(0xFFD97706),
        ),
      ],
    );
  }

  Widget _buildSoapField({
    required String label,
    required String text,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 14, color: color),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: color),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            text,
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w400, color: AppColors.textPrimary, height: 1.35),
          ),
        ],
      ),
    );
  }

  // =========================================================================
  // 6. BOTTOM ACTION DOCK
  // =========================================================================
  Widget _buildBottomDock() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(20),
        ),
        border: const Border(top: BorderSide(color: AppColors.border)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: Row(
        children: [
          // Video Consultation Button
          Expanded(
            flex: 3,
            child: SizedBox(
              height: 42,
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => DoctorVideoConsultationScreen(
                        appointmentId: widget.appointmentId,
                        patientId: widget.patientId,
                        patientName: widget.patientName,
                        patientAgeGender: widget.patientAgeGender,
                        clinicalNote: widget.diagnosis,
                        tokenNumber: widget.mrn,
                        initials: widget.patientName.split(' ').map((n) => n.isNotEmpty ? n[0] : '').take(2).join(),
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.videocam_rounded, size: 16),
                label: const Text('Start Teleconsult'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF10B981),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),

          // Add SOAP Note Button
          Expanded(
            flex: 2,
            child: SizedBox(
              height: 42,
              child: OutlinedButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => DoctorAddClinicalNoteScreen(
                        patientName: widget.patientName,
                        patientAgeGender: widget.patientAgeGender,
                        mrn: widget.mrn,
                        diagnosis: widget.diagnosis,
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.edit_note_rounded, size: 16),
                label: const Text('Add Note'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: const BorderSide(color: AppColors.primary, width: 1.2),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================================
  // DOTTED LINE WIDGET
  // =========================================================================
  Widget _buildDottedLine({
    Color color = const Color(0xFFCBD5E1),
    double height = 1.0,
    double dotWidth = 5.0,
    double spacing = 3.5,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final boxWidth = constraints.constrainWidth();
        if (boxWidth <= 0) return const SizedBox.shrink();
        final count = (boxWidth / (dotWidth + spacing)).floor();
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(count, (_) {
            return SizedBox(
              width: dotWidth,
              height: height,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(height / 2),
                ),
              ),
            );
          }),
        );
      },
    );
  }
}
