import 'package:flutter/material.dart';
import '../../../core/app_colors.dart';

class DoctorAddClinicalNoteScreen extends StatefulWidget {
  final String patientName;
  final String patientAgeGender;
  final String mrn;
  final String diagnosis;

  const DoctorAddClinicalNoteScreen({
    super.key,
    this.patientName = 'Junaid Tariq',
    this.patientAgeGender = '24 Y • Male',
    this.mrn = '#CS-89241',
    this.diagnosis = 'Post-Laparoscopic Cholecystectomy (Day 3)',
  });

  @override
  State<DoctorAddClinicalNoteScreen> createState() => _DoctorAddClinicalNoteScreenState();
}

class _DoctorAddClinicalNoteScreenState extends State<DoctorAddClinicalNoteScreen> {
  // Note Category (0: Routine SOAP, 1: Post-Op Round, 2: Discharge Note, 3: Urgent Review)
  int _selectedCategoryIndex = 0;
  final List<String> _categories = [
    'Routine SOAP',
    'Post-Op Round',
    'Discharge Note',
    'Urgent Review',
  ];

  // Quick 1-Tap Clinical Chips
  final List<String> _quickFindings = [
    'Afebrile (98.6°F)',
    'Wound Clean & Dry',
    'Abdomen Soft & Flat',
    'Bowel Sounds Present',
    'Flatus Passed',
    'Oral Diet Tolerated',
    'No Exudate / SSI Signs',
    'Mild Ambulation Soreness',
  ];
  final Set<String> _selectedFindings = {
    'Afebrile (98.6°F)',
    'Wound Clean & Dry',
    'Oral Diet Tolerated',
  };

  // SOAP Text Controllers
  final TextEditingController _subjectiveCtrl = TextEditingController(
    text: 'Patient feels comfortable today. Oral liquids and soft diet tolerated without nausea. Mild soreness at the umbilical trocar site upon walking.',
  );
  final TextEditingController _objectiveCtrl = TextEditingController(
    text: 'Vitals stable. BP: 118/78, HR: 72 bpm, SpO2: 99%. All 4 laparoscopic port dressings dry. No erythema, warmth, or purulent drainage.',
  );
  final TextEditingController _assessmentCtrl = TextEditingController(
    text: 'Post-Laparoscopic Cholecystectomy Day 3. Uncomplicated recovery. CDC Wound Classification: Clean (Class I). Low SSI risk.',
  );
  final TextEditingController _planCtrl = TextEditingController(
    text: '1. Continue Tab. Cefixime 400mg OD for 4 more days.\n2. Tab. Paracetamol 500mg SOS for pain.\n3. Suture removal scheduled on Post-Op Day 7.\n4. Call OPD emergency if temp > 100.4°F.',
  );

  // Follow-up Interval
  String _selectedFollowUp = '5 Days';
  final List<String> _followUpOptions = ['3 Days', '5 Days', '1 Week', '2 Weeks'];

  @override
  void dispose() {
    _subjectiveCtrl.dispose();
    _objectiveCtrl.dispose();
    _assessmentCtrl.dispose();
    _planCtrl.dispose();
    super.dispose();
  }

  void _toggleFinding(String finding) {
    setState(() {
      if (_selectedFindings.contains(finding)) {
        _selectedFindings.remove(finding);
      } else {
        _selectedFindings.add(finding);
      }
    });
  }

  void _saveAndSignNote() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('SOAP Note digitally signed & saved to ${widget.patientName}\'s EMR.'),
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF10B981),
      ),
    );
    Navigator.pop(context, true);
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
            // 2. MAIN SCROLLABLE FORM
            // ==========================================
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                children: [
                  // Category Selector
                  _buildCategorySelector(),

                  const SizedBox(height: 14),

                  // 1-Tap Quick Clinical Findings
                  _buildQuickFindingsSection(),

                  const SizedBox(height: 14),
                  _buildDottedLine(),
                  const SizedBox(height: 14),

                  // S - Subjective Field
                  _buildSoapInputField(
                    code: 'S',
                    title: 'Subjective (Patient Reported)',
                    subtitle: 'Chief complaint, symptoms, pain score, oral intake',
                    controller: _subjectiveCtrl,
                    codeColor: const Color(0xFF0284C7),
                    minLines: 2,
                  ),

                  const SizedBox(height: 12),

                  // O - Objective Field
                  _buildSoapInputField(
                    code: 'O',
                    title: 'Objective (Clinical Exam & Vitals)',
                    subtitle: 'Physical exam, wound inspection, vitals verification',
                    controller: _objectiveCtrl,
                    codeColor: const Color(0xFF10B981),
                    minLines: 2,
                  ),

                  const SizedBox(height: 12),

                  // A - Assessment Field
                  _buildSoapInputField(
                    code: 'A',
                    title: 'Assessment & Diagnosis',
                    subtitle: 'Post-op progress, wound status, differential evaluation',
                    controller: _assessmentCtrl,
                    codeColor: const Color(0xFF8B5CF6),
                    minLines: 2,
                  ),

                  const SizedBox(height: 12),

                  // P - Plan Field
                  _buildSoapInputField(
                    code: 'P',
                    title: 'Plan & Management',
                    subtitle: 'Medication regimen, dressing changes, suture removal',
                    controller: _planCtrl,
                    codeColor: const Color(0xFFD97706),
                    minLines: 3,
                  ),

                  const SizedBox(height: 14),
                  _buildDottedLine(),
                  const SizedBox(height: 14),

                  // Follow-Up Scheduling
                  _buildFollowUpSection(),

                  const SizedBox(height: 20),

                  // Primary Save Button
                  _buildSaveButton(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // =========================================================================
  // 1. BRAND HEADER (Standard 48px)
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
            'Add Clinical Note',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          InkWell(
            onTap: () {
              setState(() {
                _subjectiveCtrl.clear();
                _objectiveCtrl.clear();
                _assessmentCtrl.clear();
                _planCtrl.clear();
                _selectedFindings.clear();
              });
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Note fields cleared.'),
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
                  color: AppColors.textMuted,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }



  // =========================================================================
  // 3. NOTE CATEGORY SELECTOR
  // =========================================================================
  Widget _buildCategorySelector() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      child: Row(
        children: List.generate(_categories.length, (i) {
          final isSelected = _selectedCategoryIndex == i;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: InkWell(
              onTap: () => setState(() => _selectedCategoryIndex = i),
              borderRadius: BorderRadius.circular(8),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: isSelected ? AppColors.primary : AppColors.surface,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: isSelected ? AppColors.primary : AppColors.border,
                  ),
                ),
                child: Text(
                  _categories[i],
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                    color: isSelected ? Colors.white : AppColors.textSecondary,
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
  // 4. QUICK 1-TAP FINDINGS
  // =========================================================================
  Widget _buildQuickFindingsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '1-Tap Clinical Findings',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
            ),
            Text(
              'Tap to attach',
              style: TextStyle(fontSize: 10, color: AppColors.textMuted),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: _quickFindings.map((finding) {
            final isSelected = _selectedFindings.contains(finding);
            return InkWell(
              onTap: () => _toggleFinding(finding),
              borderRadius: BorderRadius.circular(6),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 140),
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: isSelected ? const Color(0xFFEFF6FF) : AppColors.surface,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: isSelected ? const Color(0xFF93C5FD) : AppColors.border,
                    width: isSelected ? 1.2 : 1,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isSelected ? Icons.check_circle_rounded : Icons.add_circle_outline_rounded,
                      size: 12,
                      color: isSelected ? AppColors.primary : AppColors.textMuted,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      finding,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                        color: isSelected ? AppColors.primaryDark : AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  // =========================================================================
  // 5. SOAP INPUT COMPONENT
  // =========================================================================
  Widget _buildSoapInputField({
    required String code,
    required String title,
    required String subtitle,
    required TextEditingController controller,
    required Color codeColor,
    int minLines = 2,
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
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: codeColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Center(
                  child: Text(
                    code,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                      color: codeColor,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 9.5,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: TextField(
              controller: controller,
              minLines: minLines,
              maxLines: 6,
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
                height: 1.4,
              ),
              decoration: const InputDecoration(
                border: InputBorder.none,
                isDense: true,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================================
  // 6. FOLLOW-UP DATE SELECTOR (Zero-Overflow Full Width)
  // =========================================================================
  Widget _buildFollowUpSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          children: [
            Icon(Icons.calendar_today_rounded, size: 14, color: AppColors.primary),
            SizedBox(width: 6),
            Text(
              'Next Follow-Up Visit',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: _followUpOptions.map((opt) {
            final isSelected = _selectedFollowUp == opt;
            return Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2.5),
                child: InkWell(
                  onTap: () => setState(() => _selectedFollowUp = opt),
                  borderRadius: BorderRadius.circular(8),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 140),
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: isSelected ? AppColors.primary : AppColors.surface,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: isSelected ? AppColors.primary : AppColors.border,
                        width: isSelected ? 1.2 : 1,
                      ),
                    ),
                    child: Text(
                      opt,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                        color: isSelected ? Colors.white : AppColors.textSecondary,
                      ),
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }



  // =========================================================================
  // 8. PRIMARY SAVE BUTTON
  // =========================================================================
  Widget _buildSaveButton() {
    return SizedBox(
      width: double.infinity,
      height: 46,
      child: ElevatedButton.icon(
        onPressed: _saveAndSignNote,
        icon: const Icon(Icons.check_circle_outline_rounded, size: 18),
        label: const Text('Save & Sign Clinical Note ✍️'),
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
          ),
        ),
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
