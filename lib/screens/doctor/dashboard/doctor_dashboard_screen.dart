import 'package:flutter/material.dart';
import '../../../core/app_colors.dart';
import '../../../core/portal_registry.dart';
import '../../../core/supabase_service.dart';
import '../../../models/appointment.dart';
import '../triage/doctor_ai_triage_screen.dart';
import '../notifications/doctor_notifications_screen.dart';
import '../consultation/doctor_video_consultation_screen.dart';
import '../surgical/surgeon_ot_control_screen.dart';
import '../schedule/doctor_schedule_screen.dart';
import '../chart/doctor_patient_chart_screen.dart';

class DoctorDashboardScreen extends StatefulWidget {
  final VoidCallback? onOpenDrawer;
  final VoidCallback? onNavigateToBookings;

  const DoctorDashboardScreen({
    super.key,
    this.onOpenDrawer,
    this.onNavigateToBookings,
  });

  @override
  State<DoctorDashboardScreen> createState() => _DoctorDashboardScreenState();
}

class _DoctorDashboardScreenState extends State<DoctorDashboardScreen> {
  final PortalRegistry _registry = PortalRegistry.instance;

  @override
  void initState() {
    super.initState();
    _registry.loadCurrentDoctorProfile();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            // 1. Brand Header: Exactly like User Screen ("CareSpectrum")
            _buildBrandHeader(),

            // 2. Scrollable Body (Fluid Full-Width for all Screen Sizes)
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: EdgeInsets.fromLTRB(
                  MediaQuery.of(context).size.width >= 700 ? 20 : 16,
                  14,
                  MediaQuery.of(context).size.width >= 700 ? 20 : 16,
                  24,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // A. Doctor Profile Info Card
                    _buildDoctorInfoCard(),

                    const SizedBox(height: 16),

                    // B. Quick Actions (4 Large Icons, Direct on Background)
                    _buildQuickActionsSection(),

                    const SizedBox(height: 24),

                    // C & D. Live Queue Section (Next Patient Hero + Appointments List)
                    _buildLiveQueueSection(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // TOP BRAND HEADER (Exact CareSpectrum Style)
  // ==========================================
  Widget _buildBrandHeader() {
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
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Left: Menu Icon
          InkWell(
            onTap: widget.onOpenDrawer,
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
                Icons.notes_rounded,
                size: 18,
                color: AppColors.textPrimary,
              ),
            ),
          ),

          // Center: Brand Title "CareSpectrum"
          const Expanded(
            child: Center(
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: 'Care',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF0F172A),
                        letterSpacing: -0.3,
                      ),
                    ),
                    TextSpan(
                      text: 'Spectrum',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                        letterSpacing: -0.3,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Right: Notifications Bell
          InkWell(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const DoctorNotificationsScreen(),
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
              child: Stack(
                alignment: Alignment.center,
                children: [
                  const Icon(
                    Icons.notifications_none_rounded,
                    size: 18,
                    color: AppColors.textPrimary,
                  ),
                  // Critical Unread Alerts Dot
                  Positioned(
                    top: 6,
                    right: 6,
                    child: Container(
                      width: 6.5,
                      height: 6.5,
                      decoration: const BoxDecoration(
                        color: Color(0xFFEF4444),
                        shape: BoxShape.circle,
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



  // ==========================================
  // DOCTOR INFO CARD (Modern Clinical Profile Card)
  // ==========================================
  Widget _buildDoctorInfoCard() {
    return ListenableBuilder(
      listenable: _registry,
      builder: (context, _) {
        final doc = _registry.activeDoctor;
        final name = (doc['name'] as String?) ?? 'Doctor';
        final specialty = (doc['specialty'] as String?) ?? 'Specialist';
        final qual = (doc['qualification'] as String?) ?? 'MBBS';
        final hospital = (doc['hospital'] as String?) ?? 'CareSpectrum';
        final pmdc = (doc['pmdc'] as String?) ?? 'Verified';
        final fee = (doc['fee'] as String?) ?? 'Rs 3,000';
        final isDemoDoctor =
            (doc['email'] as String?)?.toLowerCase() ==
                'dr.salman@carespectrum.com';
        final trimmed = name.replaceFirst('Dr. ', '').trim();
        final initial = trimmed.isEmpty ? 'D' : trimmed[0].toUpperCase();

        return Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.border),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.025),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Stack(
                    children: [
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [Color(0xFFE0F2FE), Color(0xFFBAE6FD)],
                          ),
                          borderRadius: BorderRadius.circular(15),
                        ),
                        child: isDemoDoctor
                            ? ClipRRect(
                                borderRadius: BorderRadius.circular(15),
                                child: Image.network(
                                  'https://images.unsplash.com/photo-1612349317150-e413f6a5b16d?w=400&auto=format&fit=crop&q=80',
                                  width: 52,
                                  height: 52,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => Center(
                                    child: Text(
                                      initial,
                                      style: const TextStyle(
                                        fontSize: 19,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.primaryDark,
                                      ),
                                    ),
                                  ),
                                ),
                              )
                            : Center(
                                child: Text(
                                  initial,
                                  style: const TextStyle(
                                    fontSize: 19,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.primaryDark,
                                  ),
                                ),
                              ),
                      ),
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: Container(
                          padding: const EdgeInsets.all(1.5),
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.verified_rounded,
                            size: 14,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 13),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                            letterSpacing: -0.2,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '$specialty • $qual',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 11),
                child: Divider(height: 1, color: Color(0xFFF1F5F9)),
              ),
              Row(
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        const Icon(
                          Icons.local_hospital_outlined,
                          size: 14,
                          color: AppColors.textSecondary,
                        ),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            hospital,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Text(
                      pmdc,
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      fee,
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primaryDark,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  // ==========================================
  // QUICK ACTIONS (Direct on Screen, No Cards)
  // ==========================================
  Widget _buildQuickActionsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'QUICK ACTIONS',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.6,
            color: AppColors.textMuted,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            Expanded(
              child: _buildQuickActionItem(
                icon: Icons.calendar_month_rounded,
                iconColor: AppColors.primary,
                bgColor: const Color(0xFFEFF6FF),
                borderColor: const Color(0xFFDBEAFE),
                title: 'Bookings',
                badgeText: '14',
                onTap: () {
                  if (widget.onNavigateToBookings != null) {
                    widget.onNavigateToBookings!();
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Opening Bookings...'),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  }
                },
              ),
            ),
            Expanded(
              child: _buildQuickActionItem(
                icon: Icons.monitor_heart_outlined,
                iconColor: const Color(0xFF0284C7),
                bgColor: const Color(0xFFF0F9FF),
                borderColor: const Color(0xFFBAE6FD),
                title: 'Live OT',
                badgeText: 'LIVE',
                badgeBg: const Color(0xFFEF4444),
                badgeColor: Colors.white,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const SurgeonOtControlScreen(),
                    ),
                  );
                },
              ),
            ),
            Expanded(
              child: _buildQuickActionItem(
                icon: Icons.document_scanner_outlined,
                iconColor: const Color(0xFF10B981),
                bgColor: const Color(0xFFECFDF5),
                borderColor: const Color(0xFFA7F3D0),
                title: 'AI Triage',
                badgeText: '3',
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const DoctorAiTriageScreen(),
                    ),
                  );
                },
              ),
            ),
            Expanded(
              child: _buildQuickActionItem(
                icon: Icons.schedule_rounded,
                iconColor: const Color(0xFF8B5CF6),
                bgColor: const Color(0xFFF5F3FF),
                borderColor: const Color(0xFFDDD6FE),
                title: 'Schedule',
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const DoctorScheduleScreen(),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildQuickActionItem({
    required IconData icon,
    required Color iconColor,
    required Color bgColor,
    required Color borderColor,
    required String title,
    String? badgeText,
    Color? badgeBg,
    Color? badgeColor,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: bgColor,
                  shape: BoxShape.circle,
                  border: Border.all(color: borderColor, width: 1.2),
                  boxShadow: [
                    BoxShadow(
                      color: iconColor.withValues(alpha: 0.12),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Center(
                  child: Icon(
                    icon,
                    size: 26,
                    color: iconColor,
                  ),
                ),
              ),
              if (badgeText != null)
                Positioned(
                  top: -2,
                  right: -4,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                    decoration: BoxDecoration(
                      color: badgeBg ?? iconColor,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.white, width: 1.5),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.08),
                          blurRadius: 4,
                        ),
                      ],
                    ),
                    child: Text(
                      badgeText,
                      style: TextStyle(
                        fontSize: 8.5,
                        fontWeight: FontWeight.w600,
                        color: badgeColor ?? Colors.white,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // LIVE QUEUE SECTION (SUPABASE + FALLBACK)
  // ==========================================
  Widget _buildLiveQueueSection() {
    return ListenableBuilder(
      listenable: _registry,
      builder: (context, _) {
        final docId = (_registry.activeDoctor['id'] ?? '').toString();
        final isLiveDoctor = SupabaseService.instance.isReady &&
            SupabaseService.instance.isUuid(docId);

        if (!isLiveDoctor) {
          return _buildQueueContent(
            upcoming: const [],
            isDemoMode: true,
          );
        }

        return StreamBuilder<List<Appointment>>(
          stream: SupabaseService.instance.streamDoctorAppointments(docId),
          builder: (context, snapshot) {
            final all = snapshot.data ?? const <Appointment>[];
            final upcoming = all.where((a) => a.status == 'Upcoming').toList();
            return _buildQueueContent(
              upcoming: upcoming,
              isDemoMode: false,
              isLoading: snapshot.connectionState == ConnectionState.waiting &&
                  !snapshot.hasData,
            );
          },
        );
      },
    );
  }

  Widget _buildQueueContent({
    required List<Appointment> upcoming,
    required bool isDemoMode,
    bool isLoading = false,
  }) {
    if (isLoading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    final heroAppt = isDemoMode
        ? const Appointment(
            id: 'demo_3',
            doctorName: 'Doctor',
            specialty: 'General Surgery',
            hospital: 'CareSpectrum',
            date: 'Today',
            time: '02:30 PM',
            status: 'Upcoming',
            type: 'Teleconsult',
            fee: 'PKR 2,500',
            tokenNumber: '#03',
            patientName: 'Junaid Tariq',
            patientAge: '24',
            reasonForVisit: 'Post-Cholecystectomy Review (Day 3)',
          )
        : (upcoming.isNotEmpty ? upcoming.first : null);

    final restQueue = isDemoMode
        ? const [
            Appointment(
              id: 'demo_4',
              doctorName: 'Doctor',
              specialty: 'Surgery',
              hospital: 'CareSpectrum',
              date: 'Today',
              time: '03:15 PM',
              status: 'Upcoming',
              type: 'Teleconsult',
              fee: 'PKR 2,500',
              tokenNumber: '#04',
              patientName: 'Amina Bibi',
            ),
            Appointment(
              id: 'demo_5',
              doctorName: 'Doctor',
              specialty: 'Surgery',
              hospital: 'CareSpectrum',
              date: 'Today',
              time: '03:45 PM',
              status: 'Upcoming',
              type: 'In-Person',
              fee: 'PKR 2,500',
              tokenNumber: '#05',
              patientName: 'Usman Farooq',
            ),
            Appointment(
              id: 'demo_6',
              doctorName: 'Doctor',
              specialty: 'Surgery',
              hospital: 'CareSpectrum',
              date: 'Today',
              time: '04:15 PM',
              status: 'Upcoming',
              type: 'Surgical',
              fee: 'PKR 2,500',
              tokenNumber: '#06',
              patientName: 'Zainab Fatima',
            ),
          ]
        : (upcoming.length > 1 ? upcoming.skip(1).take(4).toList() : const <Appointment>[]);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildNextPatientHero(heroAppt),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              isDemoMode
                  ? 'TODAY\'S APPOINTMENTS'
                  : 'UPCOMING QUEUE (${upcoming.length})',
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.6,
                color: AppColors.textMuted,
              ),
            ),
            InkWell(
              onTap: () {
                if (widget.onNavigateToBookings != null) {
                  widget.onNavigateToBookings!();
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Opening full patient roster...'),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                }
              },
              child: const Text(
                'View All ➔',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: AppColors.primary,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (restQueue.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            child: Text(
              heroAppt == null
                  ? 'No upcoming patient bookings scheduled yet.'
                  : 'No additional patients waiting after the current appointment.',
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
          )
        else
          ...restQueue.map((appt) {
            final typeColor = appt.type == 'Teleconsult'
                ? const Color(0xFF0284C7)
                : (appt.type == 'Surgical'
                    ? const Color(0xFFD97706)
                    : const Color(0xFF10B981));
            return _buildQueueItem(
              token: appt.tokenNumber ?? '#01',
              name: appt.patientName ?? 'Patient',
              time: '${appt.date} • ${appt.time}',
              type: appt.type,
              typeColor: typeColor,
            );
          }),
      ],
    );
  }

  String _initialsFor(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return (name.length >= 2 ? name.substring(0, 2) : name).toUpperCase();
  }

  void _openPatientChart(Appointment appt) {
    final name = appt.patientName ?? 'Patient';
    final ageLabel =
        appt.patientAge != null && appt.patientAge!.isNotEmpty
            ? '${appt.patientAge} Y'
            : 'Adult';
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => DoctorPatientChartScreen(
          patientName: name,
          patientAgeGender: '$ageLabel • CareSpectrum',
          mrn: appt.id.length >= 6
              ? '#CS-${appt.id.substring(0, 6).toUpperCase()}'
              : '#CS-89241',
          diagnosis: appt.reasonForVisit ?? 'Clinical Consultation',
          bloodGroup: 'On File',
          allergyWarning: 'Check intake history',
        ),
      ),
    );
  }

  void _openVideoCall(Appointment appt) {
    final name = appt.patientName ?? 'Patient';
    final ageLabel =
        appt.patientAge != null && appt.patientAge!.isNotEmpty
            ? '${appt.patientAge} Y'
            : 'Adult';
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => DoctorVideoConsultationScreen(
          patientName: name,
          patientAgeGender: '$ageLabel • ${appt.patientPhone ?? "Patient"}',
          clinicalNote: appt.reasonForVisit ?? 'Scheduled Consultation',
          tokenNumber: 'Token ${appt.tokenNumber ?? "#01"}',
          initials: _initialsFor(name),
        ),
      ),
    );
  }

  // ==========================================
  // NEXT PATIENT HERO CARD
  // ==========================================
  Widget _buildNextPatientHero(Appointment? appt) {
    if (appt == null) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.border),
        ),
        child: const Row(
          children: [
            Icon(Icons.event_available_rounded, color: AppColors.primary, size: 22),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'All Caught Up',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'No patients currently waiting in your upcoming queue.',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    final pName = appt.patientName ?? 'Patient';
    final initials = _initialsFor(pName);
    final token = appt.tokenNumber ?? '#01';
    final agePart =
        appt.patientAge != null && appt.patientAge!.isNotEmpty
            ? '${appt.patientAge} Y'
            : 'Adult';
    final reasonPart = appt.reasonForVisit ?? 'Clinical Consultation';
    final isTele = appt.type == 'Teleconsult';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFBFDBFE)),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Waiting Pill & Token
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFECFDF5),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.circle, size: 6, color: Color(0xFF10B981)),
                    const SizedBox(width: 4),
                    Text(
                      'NEXT IN QUEUE • ${appt.date} ${appt.time}',
                      style: const TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF047857),
                        letterSpacing: 0.3,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  'Token $token',
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Patient Name & Clinical Reason
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Center(
                  child: Text(
                    initials,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primaryDark,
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
                      pName,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      '$agePart • ${appt.type} • $reasonPart',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w400,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 10),
          const Divider(height: 1, color: AppColors.border),
          const SizedBox(height: 10),

          // Action Buttons (Responsive: Right-aligned on laptop, Full-touch on mobile)
          Builder(
            builder: (context) {
              final bool isDesktop = MediaQuery.of(context).size.width >= 700;

              if (isDesktop) {
                return Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () => _openPatientChart(appt),
                      icon: const Icon(Icons.folder_shared_outlined, size: 13),
                      label: const Text('Chart'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.primary,
                        side: const BorderSide(color: AppColors.primary),
                        minimumSize: const Size(100, 32),
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        textStyle: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (isTele) ...[
                      const SizedBox(width: 8),
                      ElevatedButton.icon(
                        onPressed: () => _openVideoCall(appt),
                        icon: const Icon(Icons.videocam_rounded, size: 14),
                        label: const Text('Start Video Call'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF10B981),
                          foregroundColor: Colors.white,
                          minimumSize: const Size(150, 32),
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          elevation: 0,
                          textStyle: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ],
                );
              }

              // Mobile View
              return Row(
                children: [
                  if (isTele) ...[
                    Expanded(
                      flex: 3,
                      child: ElevatedButton.icon(
                        onPressed: () => _openVideoCall(appt),
                        icon: const Icon(Icons.videocam_rounded, size: 14),
                        label: const Text('Start Video Call'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF10B981),
                          foregroundColor: Colors.white,
                          minimumSize: const Size(0, 32),
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          elevation: 0,
                          textStyle: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  Expanded(
                    flex: 2,
                    child: OutlinedButton.icon(
                      onPressed: () => _openPatientChart(appt),
                      icon: const Icon(Icons.folder_shared_outlined, size: 13),
                      label: const Text('Chart'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.primary,
                        side: const BorderSide(color: AppColors.primary),
                        minimumSize: const Size(0, 32),
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        textStyle: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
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
  }



  // ==========================================
  // QUEUE ITEM (Clean & Simple)
  // ==========================================
  Widget _buildQueueItem({
    required String token,
    required String name,
    required String time,
    required String type,
    required Color typeColor,
  }) {
    final bool isVideo = type.toLowerCase().contains('teleconsult');

    return InkWell(
      onTap: () {
        if (isVideo) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => DoctorVideoConsultationScreen(
                patientName: name,
                patientAgeGender: '30 Y • Female',
                clinicalNote: 'Scheduled Teleconsultation',
                tokenNumber: 'Token $token',
                initials: name.split(' ').map((e) => e.isNotEmpty ? e[0] : '').take(2).join(),
              ),
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Opening $name ($token) clinical profile...'),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      },
      borderRadius: BorderRadius.circular(14),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: AppColors.border),
              ),
              child: Text(
                token,
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    type,
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w500,
                      color: typeColor,
                    ),
                  ),
                ],
              ),
            ),
            if (isVideo) ...[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.videocam_rounded, size: 12, color: Color(0xFF0284C7)),
                    SizedBox(width: 3),
                    Text(
                      'Video',
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w500,
                        color: Color(0xFF0284C7),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
            ],
            Text(
              time,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
