import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/app_colors.dart';
import '../../core/chat_service.dart';
import '../../core/session_manager.dart';
import '../../core/supabase_config.dart';
import '../../core/supabase_service.dart';
import '../../models/appointment.dart';
import '../chat/chat_inbox_screen.dart';
import 'home/patient_home.dart';
import 'appointments/patient_appointments.dart';
import 'doctors/patient_doctors.dart';
import 'records/medical_records_hub_screen.dart';
import 'profile/patient_profile.dart';
import 'consultation/incoming_call_screen.dart';
import 'consultation/patient_video_consultation_screen.dart';
import 'ai_assistant/ai_assistant_screen.dart';
import 'medication/medication_reminder_screen.dart';
import 'surgical/wound_scanner_screen.dart';
import '../doctor/doctor_shell.dart';

class PatientShell extends StatefulWidget {
  final int initialIndex;

  const PatientShell({
    super.key,
    this.initialIndex = 0,
  });

  @override
  State<PatientShell> createState() => _PatientShellState();
}

class _PatientShellState extends State<PatientShell> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  late int _currentIndex;
  StreamSubscription<List<Appointment>>? _callListenerSub;
  final Set<String> _dismissedCallIds = {};
  String? _activeIncomingCallId;
  Appointment? _liveCallBannerAppt;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _startIncomingCallListener();
    ChatService.instance.startPresenceLoop();
  }

  void _startIncomingCallListener() {
    if (!SupabaseService.instance.isReady ||
        SupabaseConfig.client?.auth.currentUser == null) {
      return;
    }
    _callListenerSub =
        SupabaseService.instance.streamPatientAppointments().listen((list) {
      if (!mounted) return;

      // Reset dismissed state for calls that stopped ringing
      final activeIds = list
          .where((a) => a.status == 'Upcoming' && a.isLiveNow)
          .map((a) => a.id)
          .toSet();
      _dismissedCallIds.removeWhere((id) => !activeIds.contains(id));

      final liveAppt = list
          .where((a) => a.status == 'Upcoming' && a.isLiveNow)
          .cast<Appointment?>()
          .firstWhere((_) => true, orElse: () => null);

      setState(() {
        _liveCallBannerAppt = liveAppt;
      });

      if (liveAppt != null &&
          _activeIncomingCallId != liveAppt.id &&
          !_dismissedCallIds.contains(liveAppt.id)) {
        _presentIncomingCall(liveAppt);
      }
    });
  }

  Future<void> _presentIncomingCall(Appointment appt) async {
    _activeIncomingCallId = appt.id;
    final result = await Navigator.of(context, rootNavigator: true).push<String>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => IncomingCallScreen(appointment: appt),
      ),
    );
    if (!mounted) return;
    _activeIncomingCallId = null;
    if (result != 'ended') {
      setState(() {
        _dismissedCallIds.add(appt.id);
      });
    }
  }

  @override
  void dispose() {
    _callListenerSub?.cancel();
    super.dispose();
  }

  void _onTabTapped(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final screens = [
      PatientHomeScreen(
        onTabChange: _onTabTapped,
        onOpenDrawer: () => _scaffoldKey.currentState?.openDrawer(),
      ),
      const PatientAppointmentsScreen(),
      const PatientDoctorsScreen(),
      const MedicalRecordsHubScreen(showBackButton: false),
      const PatientProfileScreen(),
    ];

    return Scaffold(
      key: _scaffoldKey,
      drawer: _buildDrawer(context),
      body: Column(
        children: [
          if (_liveCallBannerAppt != null)
            Material(
              color: const Color(0xFF047857),
              child: SafeArea(
                bottom: false,
                child: InkWell(
                  onTap: () {
                    final appt = _liveCallBannerAppt!;
                    Navigator.of(context, rootNavigator: true).push(
                      MaterialPageRoute(
                        builder: (_) =>
                            PatientVideoConsultationScreen(appointment: appt),
                      ),
                    );
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.videocam_rounded,
                          color: Colors.white,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '${_liveCallBannerAppt!.doctorName} is calling • Tap to Join',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Text(
                            'Pick Up',
                            style: TextStyle(
                              color: Color(0xFF047857),
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          Expanded(
            child: IndexedStack(
              index: _currentIndex,
              children: screens,
            ),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(22),
            topRight: Radius.circular(22),
          ),
          border: Border(
            top: BorderSide(
              color: AppColors.border.withValues(alpha: 0.8),
              width: 1,
            ),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 18,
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
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 5),
            child: Row(
              children: [
                _buildBottomNavItem(
                  index: 0,
                  icon: Icons.home_outlined,
                  activeIcon: Icons.home_rounded,
                  label: 'Home',
                ),
                _buildBottomNavItem(
                  index: 1,
                  icon: Icons.calendar_today_outlined,
                  activeIcon: Icons.calendar_month_rounded,
                  label: 'Appointments',
                ),
                _buildBottomNavItem(
                  index: 2,
                  icon: Icons.people_outline_rounded,
                  activeIcon: Icons.people_rounded,
                  label: 'Doctors',
                ),
                _buildBottomNavItem(
                  index: 3,
                  icon: Icons.folder_shared_outlined,
                  activeIcon: Icons.folder_shared_rounded,
                  label: 'Records',
                ),
                _buildBottomNavItem(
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
      floatingActionButton: Container(
        height: 50,
        width: 50,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF0284C7), Color(0xFF0369A1)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF0284C7).withValues(alpha: 0.35),
              blurRadius: 14,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const AiAssistantScreen(),
                ),
              );
            },
            borderRadius: BorderRadius.circular(16),
            child: const Center(
              child: Icon(
                Icons.smart_toy_outlined,
                color: Colors.white,
                size: 24,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBottomNavItem({
    required int index,
    required IconData icon,
    required IconData activeIcon,
    required String label,
  }) {
    final isSelected = _currentIndex == index;

    return Expanded(
      child: Material(
        color: Colors.transparent,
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
                AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  padding: EdgeInsets.symmetric(
                    horizontal: isSelected ? 16 : 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? const Color(0xFFEFF6FF)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    isSelected ? activeIcon : icon,
                    size: 21,
                    color: isSelected
                        ? AppColors.primary
                        : const Color(0xFF94A3B8),
                  ),
                ),
                const SizedBox(height: 3),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: AnimatedDefaultTextStyle(
                    duration: const Duration(milliseconds: 200),
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight:
                          isSelected ? FontWeight.w600 : FontWeight.w500,
                      color: isSelected
                          ? AppColors.primary
                          : const Color(0xFF64748B),
                      letterSpacing: isSelected ? -0.1 : 0,
                    ),
                    child: Text(label),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDrawer(BuildContext context) {
    return Drawer(
      backgroundColor: AppColors.surface,
      width: 280,
      child: Column(
        children: [
          // Clean Clinical Header Card
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
              child: Material(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(16),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () {
                    Navigator.pop(context);
                    _onTabTapped(4);
                  },
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Color(0xFF0284C7),
                          Color(0xFF0369A1),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF0284C7).withValues(alpha: 0.22),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.85),
                              width: 1.5,
                            ),
                          ),
                          child: const Center(
                            child: Text(
                              'J',
                              style: TextStyle(
                                fontSize: 17,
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
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Text(
                                'Junaid',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white,
                                  letterSpacing: -0.1,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'patient@carespectrum.com',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w400,
                                  color: Colors.white.withValues(alpha: 0.85),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.chevron_right_rounded,
                          size: 18,
                          color: Colors.white.withValues(alpha: 0.75),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),

          // Concise Drawer Menu
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              children: [
                _buildDrawerTile(
                  icon: Icons.home_outlined,
                  activeIcon: Icons.home_rounded,
                  title: 'Home',
                  isSelected: _currentIndex == 0,
                  onTap: () {
                    Navigator.pop(context);
                    _onTabTapped(0);
                  },
                ),
                _buildDrawerTile(
                  icon: Icons.calendar_today_outlined,
                  activeIcon: Icons.calendar_month_rounded,
                  title: 'Appointments',
                  isSelected: _currentIndex == 1,
                  onTap: () {
                    Navigator.pop(context);
                    _onTabTapped(1);
                  },
                ),
                _buildDrawerTile(
                  icon: Icons.medical_services_outlined,
                  activeIcon: Icons.medical_services_rounded,
                  title: 'Doctors',
                  isSelected: _currentIndex == 2,
                  onTap: () {
                    Navigator.pop(context);
                    _onTabTapped(2);
                  },
                ),
                _buildDrawerTile(
                  icon: Icons.folder_shared_outlined,
                  activeIcon: Icons.folder_shared_rounded,
                  title: 'Records',
                  isSelected: _currentIndex == 3,
                  onTap: () {
                    Navigator.pop(context);
                    _onTabTapped(3);
                  },
                ),
                _buildDrawerTile(
                  icon: Icons.person_outline_rounded,
                  activeIcon: Icons.person_rounded,
                  title: 'Profile',
                  isSelected: _currentIndex == 4,
                  onTap: () {
                    Navigator.pop(context);
                    _onTabTapped(4);
                  },
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Divider(height: 1, color: AppColors.border),
                ),
                _buildDrawerTile(
                  icon: Icons.chat_bubble_outline_rounded,
                  title: 'Messages',
                  iconColor: AppColors.primary,
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const ChatInboxScreen(
                          isDoctorPortal: false,
                        ),
                      ),
                    );
                  },
                ),
                _buildDrawerTile(
                  icon: Icons.alarm_on_rounded,
                  title: 'Reminders',
                  iconColor: const Color(0xFF9333EA),
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const MedicationReminderScreen(),
                      ),
                    );
                  },
                ),
                _buildDrawerTile(
                  icon: Icons.camera_enhance_outlined,
                  title: 'Wound Scan',
                  iconColor: const Color(0xFF10B981),
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const WoundScannerScreen(),
                      ),
                    );
                  },
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Divider(height: 1, color: AppColors.border),
                ),
                _buildDrawerTile(
                  icon: Icons.emergency_outlined,
                  title: 'Emergency SOS',
                  iconColor: AppColors.error,
                  onTap: () {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('CareSpectrum Emergency Helpline: 1122'),
                        backgroundColor: AppColors.error,
                      ),
                    );
                  },
                ),
                _buildDrawerTile(
                  icon: Icons.help_outline_rounded,
                  title: 'Help & Support',
                  onTap: () {
                    Navigator.pop(context);
                  },
                ),
                _buildDrawerTile(
                  icon: Icons.swap_horiz_rounded,
                  title: 'Doctor Portal',
                  iconColor: const Color(0xFF0284C7),
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const DoctorShell(),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),

          // Clean Sign Out Footer
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: SizedBox(
                width: double.infinity,
                height: 42,
                child: TextButton.icon(
                  onPressed: () async {
                    Navigator.pop(context);
                    await SessionManager.instance.signOutAndNavigate(context);
                  },
                  icon: const Icon(Icons.logout_rounded, size: 17, color: AppColors.error),
                  label: const Text(
                    'Sign Out',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.error,
                    ),
                  ),
                  style: TextButton.styleFrom(
                    backgroundColor: const Color(0xFFFEF2F2),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDrawerTile({
    required IconData icon,
    IconData? activeIcon,
    required String title,
    bool isSelected = false,
    Color? iconColor,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 3),
      child: Material(
        color: isSelected
            ? AppColors.primary.withValues(alpha: 0.08)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          onTap: onTap,
          dense: true,
          visualDensity: const VisualDensity(vertical: -0.5),
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 1),
          leading: Icon(
            isSelected ? (activeIcon ?? icon) : icon,
            size: 19,
            color: isSelected
                ? AppColors.primary
                : iconColor ?? AppColors.textSecondary,
          ),
          title: Text(
            title,
            style: TextStyle(
              fontSize: 13,
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
              color: isSelected ? AppColors.primaryDark : AppColors.textPrimary,
            ),
          ),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      ),
    );
  }
}
