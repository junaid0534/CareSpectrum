import 'package:flutter/material.dart';
import '../../../core/app_colors.dart';
import '../chart/doctor_patient_chart_screen.dart';
import '../triage/doctor_ai_triage_screen.dart';
import '../surgical/surgeon_ot_control_screen.dart';
import '../consultation/doctor_video_consultation_screen.dart';

enum AlertCategory { all, ssi, lab, ot }

enum AlertSeverity { critical, warning, info }

class ClinicalAlertItem {
  final String id;
  final String patientName;
  final String patientId;
  final String title;
  final String description;
  final AlertCategory category;
  final AlertSeverity severity;
  final String timeAgo;
  final String location;
  bool isUnread;

  ClinicalAlertItem({
    required this.id,
    required this.patientName,
    required this.patientId,
    required this.title,
    required this.description,
    required this.category,
    required this.severity,
    required this.timeAgo,
    required this.location,
    this.isUnread = true,
  });
}

class DoctorNotificationsScreen extends StatefulWidget {
  const DoctorNotificationsScreen({super.key});

  @override
  State<DoctorNotificationsScreen> createState() =>
      _DoctorNotificationsScreenState();
}

class _DoctorNotificationsScreenState extends State<DoctorNotificationsScreen> {
  AlertCategory _selectedCategory = AlertCategory.all;

  final List<ClinicalAlertItem> _alerts = [
    ClinicalAlertItem(
      id: 'ALT-101',
      patientName: 'Junaid Tariq',
      patientId: '#CS-89241',
      title: '🚨 Critical AI SSI Alert • Day 3 Post-Op',
      description:
          'AI Vision detected 82% purulent exudate & 2.4cm peri-incisional erythema. High risk of superficial SSI infection.',
      category: AlertCategory.ssi,
      severity: AlertSeverity.critical,
      timeAgo: '12m ago',
      location: 'Ward 3B • Bed 04',
      isUnread: true,
    ),
    ClinicalAlertItem(
      id: 'ALT-102',
      patientName: 'Amina Bibi',
      patientId: '#CS-78119',
      title: '🧪 Critical Pathology Alert • Pre-Op Fitness',
      description:
          'Serum Creatinine elevated to 2.4 mg/dL (Normal: 0.6–1.2). Laparoscopic clearance placed on provisional hold.',
      category: AlertCategory.lab,
      severity: AlertSeverity.warning,
      timeAgo: '35m ago',
      location: 'Central Pathology Lab',
      isUnread: true,
    ),
    ClinicalAlertItem(
      id: 'ALT-103',
      patientName: 'Usman Farooq',
      patientId: '#CS-62401',
      title: '🔥 High Fever & Tachycardia Alert',
      description:
          'Bedside monitor logged temperature spike to 102.6°F and persistent HR 116 bpm post-appendectomy.',
      category: AlertCategory.ssi,
      severity: AlertSeverity.critical,
      timeAgo: '1h ago',
      location: 'Ward 4A • Bed 12',
      isUnread: false,
    ),
    ClinicalAlertItem(
      id: 'ALT-104',
      patientName: 'OT-2 Surgical Wing',
      patientId: '#OT-ROOM-02',
      title: '⏱️ OT Room Sterilization & Anesthesia Ready',
      description:
          'Scrub nurse confirmed HEPA filter cycle complete. Patient shifted to pre-op bay for 03:30 PM Cholecystectomy.',
      category: AlertCategory.ot,
      severity: AlertSeverity.info,
      timeAgo: '1.5h ago',
      location: 'Main Operating Tower',
      isUnread: false,
    ),
    ClinicalAlertItem(
      id: 'ALT-105',
      patientName: 'Zainab Fatima',
      patientId: '#CS-90112',
      title: '📞 Urgent Teleconsult Request',
      description:
          'Patient reported severe localized tenderness around drain site. Teleconsult triage queue prioritized.',
      category: AlertCategory.ot,
      severity: AlertSeverity.warning,
      timeAgo: '3h ago',
      location: 'Home Care • Tele-Triage',
      isUnread: false,
    ),
  ];

  void _markAllAsRead() {
    setState(() {
      for (final alert in _alerts) {
        alert.isUnread = false;
      }
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('All alerts marked as read.'),
        behavior: SnackBarBehavior.floating,
        duration: Duration(seconds: 2),
      ),
    );
  }

  List<ClinicalAlertItem> get _filteredAlerts {
    if (_selectedCategory == AlertCategory.all) return _alerts;
    return _alerts.where((item) => item.category == _selectedCategory).toList();
  }

  int get _unreadCount => _alerts.where((a) => a.isUnread).length;
  int get _criticalCount =>
      _alerts.where((a) => a.severity == AlertSeverity.critical).length;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            // 1. BRAND HEADER (CareSpectrum 48px Standard)
            _buildStandardHeader(),

            // 2. CRITICAL BANNER (Summary Strip)
            if (_criticalCount > 0) _buildCriticalSummaryBanner(),

            // 3. HORIZONTAL CATEGORY FILTER PILLS
            _buildCategoryFilterBar(),

            // 4. ALERTS LIST VIEW
            Expanded(
              child: _filteredAlerts.isEmpty
                  ? _buildEmptyState()
                  : ListView.separated(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                      itemCount: _filteredAlerts.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        return _buildAlertCard(_filteredAlerts[index]);
                      },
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
          // Back Button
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

          // Title & Count Pill
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Clinical Alerts',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              if (_unreadCount > 0) ...[
                const SizedBox(width: 6),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEF4444),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '$_unreadCount New',
                    style: const TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ],
          ),

          // Mark all read button
          InkWell(
            onTap: _unreadCount > 0 ? _markAllAsRead : null,
            borderRadius: BorderRadius.circular(8),
            child: Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.border),
              ),
              child: Center(
                child: Icon(
                  Icons.done_all_rounded,
                  size: 16,
                  color: _unreadCount > 0
                      ? AppColors.primary
                      : AppColors.textMuted,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================================
  // 2. CRITICAL SUMMARY BANNER
  // =========================================================================
  Widget _buildCriticalSummaryBanner() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 10, 16, 4),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF2F2),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFFCA5A5)),
      ),
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: const BoxDecoration(
              color: Color(0xFFFEE2E2),
              shape: BoxShape.circle,
            ),
            child: const Center(
              child: Icon(
                Icons.warning_amber_rounded,
                size: 16,
                color: Color(0xFFDC2626),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              '$_criticalCount critical SSI & vitals alerts require your urgent clinical review.',
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w500,
                color: Color(0xFF991B1B),
                height: 1.25,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================================
  // 3. HORIZONTAL CATEGORY FILTER PILLS (Zero-Overflow Scroll)
  // =========================================================================
  Widget _buildCategoryFilterBar() {
    final ssiCount =
        _alerts.where((a) => a.category == AlertCategory.ssi).length;
    final labCount =
        _alerts.where((a) => a.category == AlertCategory.lab).length;
    final otCount = _alerts.where((a) => a.category == AlertCategory.ot).length;

    final categories = [
      {'cat': AlertCategory.all, 'label': 'All (${_alerts.length})'},
      {'cat': AlertCategory.ssi, 'label': 'Critical SSI ($ssiCount)'},
      {'cat': AlertCategory.lab, 'label': 'Lab Alerts ($labCount)'},
      {'cat': AlertCategory.ot, 'label': 'OT & Wards ($otCount)'},
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: categories.map((c) {
          final isSelected = _selectedCategory == c['cat'];
          final category = c['cat'] as AlertCategory;
          final label = c['label'] as String;

          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: InkWell(
              onTap: () => setState(() => _selectedCategory = category),
              borderRadius: BorderRadius.circular(20),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: isSelected ? AppColors.primary : AppColors.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isSelected ? AppColors.primary : AppColors.border,
                  ),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: AppColors.primary.withValues(alpha: 0.2),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ]
                      : null,
                ),
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                    color: isSelected ? Colors.white : AppColors.textSecondary,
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
  // 4. ALERT CARD ITEM (Clean, High-Legibility Clinical Design)
  // =========================================================================
  Widget _buildAlertCard(ClinicalAlertItem item) {
    Color accentColor;
    Color lightBg;
    IconData icon;

    switch (item.severity) {
      case AlertSeverity.critical:
        accentColor = const Color(0xFFDC2626);
        lightBg = const Color(0xFFFEF2F2);
        icon = Icons.error_outline_rounded;
        break;
      case AlertSeverity.warning:
        accentColor = const Color(0xFFD97706);
        lightBg = const Color(0xFFFFFBEB);
        icon = Icons.warning_amber_rounded;
        break;
      case AlertSeverity.info:
        accentColor = const Color(0xFF0284C7);
        lightBg = const Color(0xFFF0F9FF);
        icon = Icons.info_outline_rounded;
        break;
    }

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: item.isUnread
              ? accentColor.withValues(alpha: 0.35)
              : AppColors.border,
          width: item.isUnread ? 1.2 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: item.isUnread ? 0.04 : 0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Left Severity Accent Strip
              Container(
                width: 4.5,
                color: accentColor,
              ),

              // Main Content
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Top Row: Patient Name, ID, Unread Dot & Time
                      Row(
                        children: [
                          Container(
                            width: 26,
                            height: 26,
                            decoration: BoxDecoration(
                              color: lightBg,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Icon(icon, size: 15, color: accentColor),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        item.patientName,
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.textPrimary,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    const SizedBox(width: 5),
                                    Text(
                                      item.patientId,
                                      style: const TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w500,
                                        color: AppColors.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                                Text(
                                  item.location,
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w400,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                item.timeAgo,
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w400,
                                  color: AppColors.textMuted,
                                ),
                              ),
                              if (item.isUnread) ...[
                                const SizedBox(width: 5),
                                Container(
                                  width: 7,
                                  height: 7,
                                  decoration: BoxDecoration(
                                    color: accentColor,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),

                      const SizedBox(height: 8),

                      // Alert Title
                      Text(
                        item.title,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: item.severity == AlertSeverity.critical
                              ? const Color(0xFFB91C1C)
                              : AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 3),

                      // Alert Description
                      Text(
                        item.description,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w400,
                          color: Color(0xFF475569),
                          height: 1.35,
                        ),
                      ),

                      const SizedBox(height: 10),

                      // Action Buttons Row (Interactive Quick Actions)
                      _buildActionButtons(item),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // =========================================================================
  // 5. ACTION BUTTONS ROW (Context-Aware Navigation)
  // =========================================================================
  Widget _buildActionButtons(ClinicalAlertItem item) {
    switch (item.category) {
      case AlertCategory.ssi:
        return Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () {
                  setState(() => item.isUnread = false);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const DoctorAiTriageScreen(),
                    ),
                  );
                },
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 7),
                  side: const BorderSide(color: Color(0xFFE2E8F0)),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8)),
                  backgroundColor: AppColors.background,
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.camera_alt_outlined,
                        size: 13, color: AppColors.primary),
                    SizedBox(width: 5),
                    Text(
                      'Review Scan',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: ElevatedButton(
                onPressed: () {
                  setState(() => item.isUnread = false);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const DoctorPatientChartScreen(),
                    ),
                  );
                },
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 7),
                  backgroundColor: AppColors.primary,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8)),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.assignment_outlined,
                        size: 13, color: Colors.white),
                    SizedBox(width: 5),
                    Text(
                      'Open Chart',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );

      case AlertCategory.lab:
        return Row(
          children: [
            Expanded(
              child: ElevatedButton(
                onPressed: () {
                  setState(() => item.isUnread = false);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const DoctorPatientChartScreen(),
                    ),
                  );
                },
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 7),
                  backgroundColor: const Color(0xFFD97706),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8)),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.biotech_outlined, size: 14, color: Colors.white),
                    SizedBox(width: 5),
                    Text(
                      'View Lab Findings & Chart',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );

      case AlertCategory.ot:
        if (item.patientId.contains('OT-ROOM')) {
          return Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  onPressed: () {
                    setState(() => item.isUnread = false);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const SurgeonOtControlScreen(),
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 7),
                    backgroundColor: const Color(0xFF0284C7),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8)),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.meeting_room_rounded,
                          size: 13, color: Colors.white),
                      SizedBox(width: 5),
                      Text(
                        'Launch Live OT Telemetry',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        } else {
          return Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  onPressed: () {
                    setState(() => item.isUnread = false);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const DoctorVideoConsultationScreen(),
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 7),
                    backgroundColor: const Color(0xFF8B5CF6),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8)),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.videocam_rounded,
                          size: 14, color: Colors.white),
                      SizedBox(width: 5),
                      Text(
                        'Start Urgent Video Consult',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        }

      default:
        return const SizedBox.shrink();
    }
  }

  // =========================================================================
  // 6. EMPTY STATE (When Filter Has 0 Alerts)
  // =========================================================================
  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: AppColors.surface,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.border),
            ),
            child: const Icon(
              Icons.notifications_off_outlined,
              size: 26,
              color: AppColors.textMuted,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'No Alerts in This Category',
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'All clinical cases are stable and reviewed.',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w400,
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}
