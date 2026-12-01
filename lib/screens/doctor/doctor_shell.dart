import 'package:flutter/material.dart';
import '../../core/app_colors.dart';
import 'dashboard/doctor_dashboard_screen.dart';
import 'bookings/doctor_bookings_screen.dart';
import 'surgical/surgeon_ot_control_screen.dart';
import 'triage/doctor_ai_triage_screen.dart';
import 'schedule/doctor_schedule_screen.dart';
import 'profile/doctor_profile_screen.dart';
import 'notifications/doctor_notifications_screen.dart';
import 'prescription/doctor_prescription_screen.dart';
import '../patient/patient_shell.dart';
import '../login_screen.dart';

class DoctorShell extends StatefulWidget {
  final int initialIndex;

  const DoctorShell({
    super.key,
    this.initialIndex = 0,
  });

  @override
  State<DoctorShell> createState() => _DoctorShellState();
}

class _DoctorShellState extends State<DoctorShell> {
  late int _currentIndex;
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
  }

  void _onTabTapped(int index) {
    if (_currentIndex != index) {
      setState(() => _currentIndex = index);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isDesktop = MediaQuery.of(context).size.width >= 800;

    final List<Widget> screens = [
      DoctorDashboardScreen(
        onOpenDrawer: () => _scaffoldKey.currentState?.openDrawer(),
        onNavigateToBookings: () => _onTabTapped(1),
      ),
      const DoctorBookingsScreen(),
      const SurgeonOtControlScreen(),
      const DoctorAiTriageScreen(),
      const DoctorProfileScreen(),
    ];

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: AppColors.background,
      drawer: isDesktop ? null : _buildDoctorDrawer(),
      body: isDesktop
          ? Row(
              children: [
                _buildDesktopSidebar(),
                VerticalDivider(
                  width: 1,
                  thickness: 1,
                  color: AppColors.border.withValues(alpha: 0.8),
                ),
                Expanded(
                  child: IndexedStack(
                    index: _currentIndex,
                    children: screens,
                  ),
                ),
              ],
            )
          : IndexedStack(
              index: _currentIndex,
              children: screens,
            ),
      bottomNavigationBar: isDesktop
          ? null
          : Container(
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(24),
                  topRight: Radius.circular(24),
                ),
                border: Border(
                  top: BorderSide(
                    color: AppColors.border.withValues(alpha: 0.7),
                    width: 1,
                  ),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 20,
                    offset: const Offset(0, -4),
                  ),
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.02),
                    blurRadius: 8,
                    offset: const Offset(0, -1),
                  ),
                ],
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                  child: Row(
                    children: [
                      _buildNavItem(
                        index: 0,
                        icon: Icons.dashboard_outlined,
                        activeIcon: Icons.dashboard_rounded,
                        label: 'Dashboard',
                      ),
                      _buildNavItem(
                        index: 1,
                        icon: Icons.calendar_month_outlined,
                        activeIcon: Icons.calendar_month_rounded,
                        label: 'Bookings',
                      ),
                      _buildNavItem(
                        index: 2,
                        icon: Icons.meeting_room_outlined,
                        activeIcon: Icons.meeting_room_rounded,
                        label: 'Live OT',
                        badge: Container(
                          width: 6,
                          height: 6,
                          decoration: const BoxDecoration(
                            color: Color(0xFFEF4444),
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                      _buildNavItem(
                        index: 3,
                        icon: Icons.camera_enhance_outlined,
                        activeIcon: Icons.camera_enhance_rounded,
                        label: 'AI Triage',
                        badge: Container(
                          width: 6,
                          height: 6,
                          decoration: const BoxDecoration(
                            color: Color(0xFF10B981),
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                      _buildNavItem(
                        index: 4,
                        icon: Icons.person_outline_rounded,
                        activeIcon: Icons.person_rounded,
                        label: 'Profile',
                      ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }

  Widget _buildNavItem({
    required int index,
    required IconData icon,
    required IconData activeIcon,
    required String label,
    Widget? badge,
  }) {
    final isSelected = _currentIndex == index;

    return Expanded(
      child: InkWell(
        onTap: () => _onTabTapped(index),
        splashColor: AppColors.primary.withValues(alpha: 0.08),
        highlightColor: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Top Active Indicator Capsule
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: isSelected ? 18 : 0,
                height: 3,
                decoration: BoxDecoration(
                  color: isSelected ? AppColors.primary : Colors.transparent,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 3),

              // Icon with Pill Container
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOutCubic,
                padding: EdgeInsets.symmetric(
                  horizontal: isSelected ? 12 : 6,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color: isSelected ? const Color(0xFFEFF6FF) : Colors.transparent,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Icon(
                      isSelected ? activeIcon : icon,
                      color: isSelected ? AppColors.primary : const Color(0xFF94A3B8),
                      size: isSelected ? 22 : 21,
                    ),
                    if (badge != null)
                      Positioned(
                        top: -2,
                        right: -4,
                        child: badge,
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 2),

              // Label
              AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 180),
                style: TextStyle(
                  fontSize: isSelected ? 10.5 : 10,
                  fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                  color: isSelected ? AppColors.primary : const Color(0xFF64748B),
                  letterSpacing: isSelected ? -0.1 : 0,
                ),
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ==========================================
  // DESKTOP / LAPTOP CLINICAL SIDEBAR (Permanent Left Navigation)
  // ==========================================
  Widget _buildDesktopSidebar() {
    return Container(
      width: 240,
      decoration: const BoxDecoration(
        color: AppColors.primary,
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFF0284C7),
            Color(0xFF0369A1),
          ],
        ),
      ),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. Top Brand Logo & EMR Suite Tag
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(9),
                      border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
                    ),
                    child: const Center(
                      child: Icon(Icons.medical_services_rounded, size: 19, color: Colors.white),
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: 'Care',
                              style: TextStyle(
                                fontSize: 16.5,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                                letterSpacing: -0.2,
                              ),
                            ),
                            TextSpan(
                              text: 'Spectrum',
                              style: TextStyle(
                                fontSize: 16.5,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFFBAE6FD),
                                letterSpacing: -0.2,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        'CLINICAL EMR SUITE',
                        style: TextStyle(
                          fontSize: 8.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.6,
                          color: Color(0xFFE0F2FE),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            Divider(height: 1, color: Colors.white.withValues(alpha: 0.18)),

            const SizedBox(height: 6),

            // 2. Navigation Menu Items List
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                children: [
                  const Padding(
                    padding: EdgeInsets.fromLTRB(10, 8, 10, 6),
                    child: Text(
                      'CLINICAL VIEWS',
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                        color: Color(0xFFBAE6FD),
                      ),
                    ),
                  ),
                  _buildSidebarItem(
                    index: 0,
                    icon: Icons.dashboard_outlined,
                    activeIcon: Icons.dashboard_rounded,
                    label: 'Dashboard',
                  ),
                  _buildSidebarItem(
                    index: 1,
                    icon: Icons.calendar_month_outlined,
                    activeIcon: Icons.calendar_month_rounded,
                    label: 'Patient Bookings',
                    badgeText: '14',
                    badgeColor: const Color(0xFF0284C7),
                  ),
                  _buildSidebarItem(
                    index: 2,
                    icon: Icons.meeting_room_outlined,
                    activeIcon: Icons.meeting_room_rounded,
                    label: 'Live OT Telemetry',
                    badgeText: 'LIVE',
                    badgeColor: const Color(0xFFEF4444),
                  ),
                  _buildSidebarItem(
                    index: 3,
                    icon: Icons.camera_enhance_outlined,
                    activeIcon: Icons.camera_enhance_rounded,
                    label: 'AI Wound Triage',
                    badgeText: '3',
                    badgeColor: const Color(0xFF10B981),
                  ),
                  _buildSidebarItem(
                    index: 4,
                    icon: Icons.person_outline_rounded,
                    activeIcon: Icons.person_rounded,
                    label: 'Doctor Profile',
                  ),

                  const SizedBox(height: 14),
                  const Padding(
                    padding: EdgeInsets.fromLTRB(10, 6, 10, 6),
                    child: Text(
                      'PRACTICE TOOLS',
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                        color: Color(0xFFBAE6FD),
                      ),
                    ),
                  ),
                  _buildSidebarActionTile(
                    icon: Icons.notifications_active_outlined,
                    label: 'Clinical Alerts',
                    badgeText: '2 New',
                    badgeColor: const Color(0xFFEF4444),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const DoctorNotificationsScreen()),
                      );
                    },
                  ),
                  _buildSidebarActionTile(
                    icon: Icons.medication_outlined,
                    label: 'Digital Rx Pad',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const DoctorPrescriptionScreen()),
                      );
                    },
                  ),
                  _buildSidebarActionTile(
                    icon: Icons.schedule_outlined,
                    label: 'OPD Schedule & Slots',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const DoctorScheduleScreen()),
                      );
                    },
                  ),
                ],
              ),
            ),

            // 3. Bottom Footer: Switch Portal & Logout
            Divider(height: 1, color: Colors.white.withValues(alpha: 0.18)),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              child: Column(
                children: [
                  _buildSidebarActionTile(
                    icon: Icons.swap_horiz_rounded,
                    label: 'Patient Portal',
                    onTap: () {
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(builder: (_) => const PatientShell()),
                      );
                    },
                  ),
                  _buildSidebarActionTile(
                    icon: Icons.logout_rounded,
                    label: 'Sign Out',
                    iconColor: const Color(0xFFFECACA),
                    textColor: const Color(0xFFFECACA),
                    onTap: () {
                      Navigator.of(context).pushAndRemoveUntil(
                        MaterialPageRoute(builder: (_) => const LoginScreen()),
                        (route) => false,
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSidebarItem({
    required int index,
    required IconData icon,
    required IconData activeIcon,
    required String label,
    String? badgeText,
    Color? badgeColor,
  }) {
    final bool isSelected = _currentIndex == index;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2.5),
      child: InkWell(
        onTap: () => _onTabTapped(index),
        borderRadius: BorderRadius.circular(10),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9.5),
          decoration: BoxDecoration(
            color: isSelected ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.08),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Row(
            children: [
              Icon(
                isSelected ? activeIcon : icon,
                size: 19,
                color: isSelected ? AppColors.primary : Colors.white.withValues(alpha: 0.85),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: isSelected ? FontWeight.w800 : FontWeight.w500,
                    color: isSelected ? AppColors.primary : Colors.white,
                  ),
                ),
              ),
              if (badgeText != null) ...[
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: isSelected ? (badgeColor ?? AppColors.primary) : Colors.white.withValues(alpha: 0.22),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    badgeText,
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                      color: isSelected ? Colors.white : Colors.white,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSidebarActionTile({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    Color? iconColor,
    Color? textColor,
    String? badgeText,
    Color? badgeColor,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 1.5),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8.5),
          child: Row(
            children: [
              Icon(icon, size: 18, color: iconColor ?? Colors.white.withValues(alpha: 0.85)),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: textColor ?? Colors.white.withValues(alpha: 0.92),
                  ),
                ),
              ),
              if (badgeText != null) ...[
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: badgeColor ?? Colors.white.withValues(alpha: 0.25),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    badgeText,
                    style: const TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  // ==========================================
  // DOCTOR SIDE DRAWER
  // ==========================================
  Widget _buildDoctorDrawer() {
    return Drawer(
      backgroundColor: AppColors.surface,
      child: SafeArea(
        child: Column(
          children: [
            // Header Profile
            Container(
              padding: const EdgeInsets.all(16),
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: AppColors.border)),
              ),
              child: const Row(
                children: [
                  CircleAvatar(
                    radius: 24,
                    backgroundImage: NetworkImage(
                      'https://images.unsplash.com/photo-1612349317150-e413f6a5b16d?w=400&auto=format&fit=crop&q=80',
                    ),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Dr. Salman Haider',
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        Text(
                          'Consultant Surgeon • Shifa',
                          style: TextStyle(
                            fontSize: 11,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Navigation Options
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: 8),
                children: [
                  ListTile(
                    leading: const Icon(Icons.dashboard_rounded, color: AppColors.primary, size: 20),
                    title: const Text('Dashboard', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                    onTap: () {
                      Navigator.pop(context);
                      _onTabTapped(0);
                    },
                  ),
                  ListTile(
                    leading: const Icon(Icons.notifications_active_rounded, color: Color(0xFFEF4444), size: 20),
                    title: const Text('Clinical Alerts & SSI', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                    trailing: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEF4444),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Text(
                        '2 New',
                        style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700, color: Colors.white),
                      ),
                    ),
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const DoctorNotificationsScreen()),
                      );
                    },
                  ),
                  ListTile(
                    leading: const Icon(Icons.calendar_month_rounded, color: AppColors.primary, size: 20),
                    title: const Text('Patient Bookings', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                    onTap: () {
                      Navigator.pop(context);
                      _onTabTapped(1);
                    },
                  ),
                  ListTile(
                    leading: const Icon(Icons.meeting_room_rounded, color: Color(0xFF0284C7), size: 20),
                    title: const Text('Live OT Telemetry', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                    onTap: () {
                      Navigator.pop(context);
                      _onTabTapped(2);
                    },
                  ),
                  ListTile(
                    leading: const Icon(Icons.camera_enhance_rounded, color: Color(0xFF10B981), size: 20),
                    title: const Text('AI SSI Triage Scanner', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                    onTap: () {
                      Navigator.pop(context);
                      _onTabTapped(3);
                    },
                  ),
                  ListTile(
                    leading: const Icon(Icons.schedule_rounded, color: AppColors.primary, size: 20),
                    title: const Text('Set OPD Schedule & Slots', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                    subtitle: const Text('Working days, timings & fees', style: TextStyle(fontSize: 10.5, color: AppColors.textMuted)),
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const DoctorScheduleScreen()),
                      );
                    },
                  ),
                  ListTile(
                    leading: const Icon(Icons.medication_rounded, color: Color(0xFF10B981), size: 20),
                    title: const Text('Digital Rx & Pharmacy Pad', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                    subtitle: const Text('Issue verified e-prescriptions', style: TextStyle(fontSize: 10.5, color: AppColors.textMuted)),
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const DoctorPrescriptionScreen()),
                      );
                    },
                  ),
                  const Divider(height: 16, color: AppColors.border),
                  ListTile(
                    leading: const Icon(Icons.swap_horiz_rounded, color: Color(0xFF0284C7), size: 20),
                    title: const Text('Switch to Patient Portal', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                    subtitle: const Text('View patient-facing app view', style: TextStyle(fontSize: 10.5, color: AppColors.textMuted)),
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(builder: (_) => const PatientShell()),
                      );
                    },
                  ),
                ],
              ),
            ),

            // Sign Out
            Padding(
              padding: const EdgeInsets.all(16),
              child: SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute(builder: (_) => const LoginScreen()),
                      (route) => false,
                    );
                  },
                  icon: const Icon(Icons.logout_rounded, size: 16, color: Color(0xFFDC2626)),
                  label: const Text('Sign Out'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFDC2626),
                    side: const BorderSide(color: Color(0xFFFCA5A5)),
                    minimumSize: const Size(0, 38),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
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


}
