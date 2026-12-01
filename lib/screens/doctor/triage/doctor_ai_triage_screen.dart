import 'package:flutter/material.dart';
import '../../../core/app_colors.dart';

class DoctorAiTriageScreen extends StatefulWidget {
  const DoctorAiTriageScreen({super.key});

  @override
  State<DoctorAiTriageScreen> createState() => _DoctorAiTriageScreenState();
}

class _DoctorAiTriageScreenState extends State<DoctorAiTriageScreen> {
  String _selectedFilter = 'Pending'; // 'Pending', 'High Risk', 'Approved', 'All'
  String _searchQuery = '';
  bool _isSearchOpen = false;
  final TextEditingController _searchCtrl = TextEditingController();

  // Sample AI Triage Patient Scans
  final List<Map<String, dynamic>> _triageCases = [
    {
      'id': 'TR-401',
      'patient': 'Amina Bibi',
      'initials': 'AB',
      'ageGender': '32 Y • Female',
      'procedure': 'Appendectomy Post-Op Day 4',
      'riskScore': 78,
      'riskLevel': 'High Risk',
      'riskColor': const Color(0xFFEF4444),
      'riskBgColor': const Color(0xFFFEF2F2),
      'findings': 'Periwound erythema > 2cm with mild serous exudate.',
      'scanTime': '18 mins ago',
      'status': 'Pending',
      'needsAction': true,
      'isHighRisk': true,
      'confidence': '91.4%',
    },
    {
      'id': 'TR-402',
      'patient': 'Junaid Tariq',
      'initials': 'JT',
      'ageGender': '24 Y • Male',
      'procedure': 'Laparoscopic Cholecystectomy Day 3',
      'riskScore': 6,
      'riskLevel': 'Low Risk',
      'riskColor': const Color(0xFF10B981),
      'riskBgColor': const Color(0xFFECFDF5),
      'findings': 'Clean granulation tissue, margins closed, zero discharge.',
      'scanTime': '1 hour ago',
      'status': 'Pending',
      'needsAction': true,
      'isHighRisk': false,
      'confidence': '96.2%',
    },
    {
      'id': 'TR-403',
      'patient': 'Usman Farooq',
      'initials': 'UF',
      'ageGender': '45 Y • Male',
      'procedure': 'Inguinal Hernia Repair Day 5',
      'riskScore': 54,
      'riskLevel': 'Moderate Risk',
      'riskColor': const Color(0xFFF59E0B),
      'riskBgColor': const Color(0xFFFFFBEB),
      'findings': 'Mild superficial edema detected; monitor for heat or discharge.',
      'scanTime': '3 hours ago',
      'status': 'Pending',
      'needsAction': true,
      'isHighRisk': false,
      'confidence': '88.5%',
    },
    {
      'id': 'TR-404',
      'patient': 'Zainab Fatima',
      'initials': 'ZF',
      'ageGender': '28 Y • Female',
      'procedure': 'Thyroidectomy Post-Op Day 7',
      'riskScore': 3,
      'riskLevel': 'Low Risk',
      'riskColor': const Color(0xFF10B981),
      'riskBgColor': const Color(0xFFECFDF5),
      'findings': 'Incision fully epithelialized. Suture absorption optimal.',
      'scanTime': 'Yesterday',
      'status': 'Approved',
      'needsAction': false,
      'isHighRisk': false,
      'confidence': '98.1%',
    },
    {
      'id': 'TR-405',
      'patient': 'Bilal Ahmed',
      'initials': 'BA',
      'ageGender': '38 Y • Male',
      'procedure': 'Umbilical Hernia Day 10',
      'riskScore': 4,
      'riskLevel': 'Low Risk',
      'riskColor': const Color(0xFF10B981),
      'riskBgColor': const Color(0xFFECFDF5),
      'findings': 'Normal scar maturation, zero inflammation.',
      'scanTime': '2 days ago',
      'status': 'Approved',
      'needsAction': false,
      'isHighRisk': false,
      'confidence': '97.5%',
    },
  ];

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<Map<String, dynamic>> get _filteredCases {
    return _triageCases.where((item) {
      if (_selectedFilter == 'Pending' && item['status'] != 'Pending') return false;
      if (_selectedFilter == 'High Risk' && item['isHighRisk'] != true) return false;
      if (_selectedFilter == 'Approved' && item['status'] != 'Approved') return false;

      if (_searchQuery.isNotEmpty) {
        final q = _searchQuery.toLowerCase();
        final name = (item['patient'] as String).toLowerCase();
        final proc = (item['procedure'] as String).toLowerCase();
        final id = (item['id'] as String).toLowerCase();
        if (!name.contains(q) && !proc.contains(q) && !id.contains(q)) {
          return false;
        }
      }
      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            // ==========================================
            // 1. BRAND HEADER (CareSpectrum 48px standard)
            // ==========================================
            _buildHeader(),

            // ==========================================
            // 2. SEARCH BAR (Optional slide-down)
            // ==========================================
            if (_isSearchOpen) _buildSearchBar(),

            // ==========================================
            // 3. FULL-WIDTH FILTER SEGMENT (Left to Right)
            // ==========================================
            _buildFilterRow(),

            const SizedBox(height: 6),

            // ==========================================
            // 4. TRIAGE CASES LIST (Direct on background)
            // ==========================================
            Expanded(
              child: _buildCasesList(),
            ),
          ],
        ),
      ),
    );
  }

  // =========================================================================
  // 1. HEADER (48px with Rounded Bottom Corners & No Drawer)
  // =========================================================================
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
          // Left: Balanced 32px box (No drawer on triage!)
          const SizedBox(width: 32),

          // Center: Title
          const Text(
            'AI Wound Triage',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
              letterSpacing: -0.2,
            ),
          ),

          // Right: Search Toggle Button
          InkWell(
            onTap: () {
              setState(() {
                _isSearchOpen = !_isSearchOpen;
                if (!_isSearchOpen) {
                  _searchQuery = '';
                  _searchCtrl.clear();
                }
              });
            },
            borderRadius: BorderRadius.circular(8),
            child: Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: _isSearchOpen ? AppColors.primaryLight : AppColors.background,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: _isSearchOpen ? AppColors.primary : AppColors.border),
              ),
              child: Icon(
                _isSearchOpen ? Icons.close_rounded : Icons.search_rounded,
                size: 18,
                color: _isSearchOpen ? AppColors.primary : AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================================
  // 2. SEARCH BAR
  // =========================================================================
  Widget _buildSearchBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 6),
      color: AppColors.surface,
      child: Container(
        height: 38,
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.border),
        ),
        child: TextField(
          controller: _searchCtrl,
          onChanged: (val) {
            setState(() {
              _searchQuery = val.trim();
            });
          },
          decoration: const InputDecoration(
            hintText: 'Search patient, procedure, or case...',
            hintStyle: TextStyle(fontSize: 11.5, color: AppColors.textMuted),
            prefixIcon: Icon(Icons.search, size: 16, color: AppColors.textMuted),
            border: InputBorder.none,
            contentPadding: EdgeInsets.symmetric(vertical: 9),
          ),
        ),
      ),
    );
  }

  // =========================================================================
  // 3. FULL-WIDTH FILTER ROW (Left to Right)
  // =========================================================================
  Widget _buildFilterRow() {
    final filters = ['Pending', 'High Risk', 'Approved', 'All'];

    return Container(
      margin: const EdgeInsets.fromLTRB(14, 10, 14, 6),
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: filters.map((f) {
          final isSelected = _selectedFilter == f;

          return Expanded(
            child: InkWell(
              onTap: () {
                setState(() {
                  _selectedFilter = f;
                });
              },
              borderRadius: BorderRadius.circular(8),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(vertical: 7),
                decoration: BoxDecoration(
                  color: isSelected ? AppColors.primary : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Center(
                  child: Text(
                    f,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                      color: isSelected ? Colors.white : AppColors.textSecondary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  // =========================================================================
  // 5. CASES LIST (Direct on background with dotted separators)
  // =========================================================================
  Widget _buildCasesList() {
    final list = _filteredCases;

    if (list.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.camera_enhance_outlined, size: 40, color: AppColors.textMuted.withValues(alpha: 0.6)),
            const SizedBox(height: 8),
            const Text(
              'No triage scans found',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.textSecondary),
            ),
          ],
        ),
      );
    }

    final bool isDesktop = MediaQuery.of(context).size.width >= 700;

    return ListView.separated(
      padding: EdgeInsets.fromLTRB(isDesktop ? 20 : 16, 6, isDesktop ? 20 : 16, 24),
      itemCount: list.length,
      separatorBuilder: (_, __) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: _buildDottedLine(color: const Color(0xFFCBD5E1), dotWidth: 5, spacing: 3.5),
      ),
      itemBuilder: (context, index) {
        final item = list[index];
        final bool isPending = item['status'] == 'Pending';
        final bool isHighRisk = item['isHighRisk'] == true;

        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top Case ID, Risk Badge, and Scan Time
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEFF6FF),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          item['id'],
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      // AI Risk Pill
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                        decoration: BoxDecoration(
                          color: item['riskBgColor'] as Color,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              isHighRisk ? Icons.warning_rounded : Icons.shield_rounded,
                              size: 11,
                              color: item['riskColor'] as Color,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '${item['riskLevel']} (${item['riskScore']}%)',
                              style: TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w800,
                                color: item['riskColor'] as Color,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  Text(
                    item['scanTime'],
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              // Patient Avatar & Procedure Info Row
              Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: isHighRisk
                          ? const Color(0xFFFEE2E2)
                          : AppColors.primaryLight,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Center(
                      child: Text(
                        item['initials'],
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: isHighRisk ? const Color(0xFFDC2626) : AppColors.primaryDark,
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
                          item['patient'],
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        Text(
                          '${item['ageGender']} • ${item['procedure']}',
                          style: const TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textSecondary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              // AI Computer Vision Finding Note
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.auto_awesome, size: 13, color: AppColors.primary),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        item['findings'],
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                          height: 1.3,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 10),

              // Doctor Action Buttons Row (Responsive: Compact & Right-Aligned on Laptop, Full-touch on Mobile)
              Builder(
                builder: (context) {
                  final bool isDesktop = MediaQuery.of(context).size.width >= 700;

                  if (isDesktop) {
                    return Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        // View AI Scan Detail / Heatmap
                        OutlinedButton.icon(
                          onPressed: () => _openScanDetailModal(item),
                          icon: const Icon(Icons.visibility_outlined, size: 13),
                          label: const Text('Review Scan'),
                          style: OutlinedButton.styleFrom(
                            backgroundColor: AppColors.surface,
                            foregroundColor: AppColors.textPrimary,
                            side: const BorderSide(color: AppColors.border),
                            minimumSize: const Size(115, 32),
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            textStyle: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        if (isPending && isHighRisk) ...[
                          const SizedBox(width: 8),
                          ElevatedButton.icon(
                            onPressed: () {
                              _prescribeAntibiotics(item);
                            },
                            icon: const Icon(Icons.medication_rounded, size: 13),
                            label: const Text('Prescribe Antibiotic'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFDC2626),
                              foregroundColor: Colors.white,
                              minimumSize: const Size(155, 32),
                              padding: const EdgeInsets.symmetric(horizontal: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                              elevation: 0,
                              textStyle: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ] else if (isPending) ...[
                          const SizedBox(width: 8),
                          ElevatedButton.icon(
                            onPressed: () {
                              setState(() {
                                item['status'] = 'Approved';
                              });
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('${item['patient']}\'s wound scan signed off as Clean Healing ✓'),
                                  backgroundColor: const Color(0xFF10B981),
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                            },
                            icon: const Icon(Icons.check_circle_outline_rounded, size: 13),
                            label: const Text('Approve Healing ✓'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF10B981),
                              foregroundColor: Colors.white,
                              minimumSize: const Size(140, 32),
                              padding: const EdgeInsets.symmetric(horizontal: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                              elevation: 0,
                              textStyle: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ],
                    );
                  }

                  // Mobile View (Unchanged Original Full-Touch Width)
                  return Row(
                    children: [
                      if (isPending && isHighRisk) ...[
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () {
                              _prescribeAntibiotics(item);
                            },
                            icon: const Icon(Icons.medication_rounded, size: 13),
                            label: const Text('Prescribe Antibiotic'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFDC2626),
                              foregroundColor: Colors.white,
                              minimumSize: const Size(0, 30),
                              padding: const EdgeInsets.symmetric(horizontal: 8),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                              elevation: 0,
                              textStyle: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                      ] else if (isPending) ...[
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () {
                              setState(() {
                                item['status'] = 'Approved';
                              });
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('${item['patient']}\'s wound scan signed off as Clean Healing ✓'),
                                  backgroundColor: const Color(0xFF10B981),
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                            },
                            icon: const Icon(Icons.check_circle_outline_rounded, size: 13),
                            label: const Text('Approve Healing ✓'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF10B981),
                              foregroundColor: Colors.white,
                              minimumSize: const Size(0, 30),
                              padding: const EdgeInsets.symmetric(horizontal: 8),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                              elevation: 0,
                              textStyle: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                      ],

                      // View AI Scan Detail / Heatmap
                      OutlinedButton.icon(
                        onPressed: () => _openScanDetailModal(item),
                        icon: const Icon(Icons.visibility_outlined, size: 13),
                        label: const Text('Review Scan'),
                        style: OutlinedButton.styleFrom(
                          backgroundColor: AppColors.surface,
                          foregroundColor: AppColors.textPrimary,
                          side: const BorderSide(color: AppColors.border),
                          minimumSize: const Size(0, 30),
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          textStyle: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }

  // =========================================================================
  // DETAIL MODAL / HEATMAP VIEW
  // =========================================================================
  void _openScanDetailModal(Map<String, dynamic> item) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          height: MediaQuery.of(context).size.height * 0.72,
          padding: const EdgeInsets.all(18),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 34,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item['patient'],
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
                      ),
                      Text(
                        '${item['procedure']} • Confidence: ${item['confidence']}',
                        style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(ctx),
                    icon: const Icon(Icons.close_rounded, size: 20),
                  ),
                ],
              ),
              const Divider(height: 14, color: AppColors.border),

              // Visual Scan Frame Simulation
              Container(
                width: double.infinity,
                height: 140,
                decoration: BoxDecoration(
                  color: const Color(0xFF0F172A),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    const Icon(Icons.camera_enhance_rounded, size: 48, color: Colors.white24),
                    Positioned(
                      top: 10,
                      left: 10,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                        decoration: BoxDecoration(
                          color: (item['riskColor'] as Color).withValues(alpha: 0.9),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          '${item['riskLevel']} • ${item['riskScore']}%',
                          style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, color: Colors.white),
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: 10,
                      right: 10,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.6),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text(
                          'AI Computer Vision Mesh ✓',
                          style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w600, color: Colors.white70),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              const Text(
                'Clinical Observations',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
              ),
              const SizedBox(height: 4),
              Text(
                item['findings'],
                style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary, height: 1.4),
              ),
              const SizedBox(height: 14),

              // Certified by doctor badge
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.border),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.verified_user_rounded, size: 16, color: Color(0xFF10B981)),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Verified Triage Protocol: CDC Surgical Wound Grading Scale',
                        style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),

              SizedBox(
                width: double.infinity,
                height: 42,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    setState(() {
                      item['status'] = 'Approved';
                    });
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('${item['patient']}\'s case signed off by Dr. Salman.'),
                        backgroundColor: const Color(0xFF0284C7),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  child: const Text('Sign Off & Notify Patient', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800)),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _prescribeAntibiotics(Map<String, dynamic> item) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Augmentin 625mg & Mupirocin Ointment prescribed to ${item['patient']} 💊'),
        backgroundColor: const Color(0xFFDC2626),
        behavior: SnackBarBehavior.floating,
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
