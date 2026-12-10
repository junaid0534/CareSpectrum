import 'package:flutter/material.dart';
import '../../../core/app_colors.dart';
import '../../../core/chat_service.dart';
import '../../../core/mock_data.dart';
import '../../../core/portal_registry.dart';
import '../../../core/supabase_config.dart';
import '../../../core/supabase_service.dart';
import '../../../models/appointment.dart';
import '../../../models/doctor.dart';
import '../../../widgets/shimmer_skeleton.dart';
import '../../chat/chat_room_screen.dart';
import '../booking/appointment_booking_screen.dart';
import '../booking/booking_slip_screen.dart';
import '../consultation/patient_video_consultation_screen.dart';
import '../doctors/doctor_profile_screen.dart';
import 'doctor_review_screen.dart';

class PatientAppointmentsScreen extends StatefulWidget {
  const PatientAppointmentsScreen({super.key});

  @override
  State<PatientAppointmentsScreen> createState() =>
      _PatientAppointmentsScreenState();
}

class _PatientAppointmentsScreenState extends State<PatientAppointmentsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late List<Appointment> _appointmentList;
  Stream<List<Appointment>>? _appointmentsStream;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        setState(() {});
      }
    });
    _appointmentList = List.from(MockData.appointments);
    if (SupabaseService.instance.isReady &&
        SupabaseConfig.client?.auth.currentUser != null) {
      _appointmentsStream =
          SupabaseService.instance.streamPatientAppointments();
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Doctor _findDoctorForAppointment(Appointment appt) {
    final pool = [
      ...PortalRegistry.instance.verifiedDoctors,
      ...MockData.doctors,
    ];
    return pool.firstWhere(
      (d) =>
          (appt.doctorId != null && d.id == appt.doctorId) ||
          d.name.toLowerCase() == appt.doctorName.toLowerCase() ||
          d.specialty.toLowerCase() == appt.specialty.toLowerCase(),
      orElse: () => Doctor(
        id: appt.doctorId ?? appt.id,
        name: appt.doctorName,
        specialty: appt.specialty,
        hospital: appt.hospital,
        rating: 4.9,
        reviews: 120,
        experience: '12 Years',
        fee: appt.fee,
        imageUrl: appt.doctorImageUrl ??
            'https://images.unsplash.com/photo-1622253692010-333f2da6031d?w=400&auto=format&fit=crop&q=80',
      ),
    );
  }

  void _openAppointmentSlip(Appointment appt) {
    final doctor = _findDoctorForAppointment(appt);
    final defaults = SupabaseService.instance.currentUserDefaults();
    final refId = appt.id.length >= 6
        ? 'CS-${appt.id.substring(0, 6).toUpperCase()}'
        : null;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BookingSlipScreen(
          doctor: doctor,
          consultMode: appt.type == 'Teleconsult'
              ? 'Teleconsultation (Video Call)'
              : 'Hospital Visit',
          selectedDate: appt.rawDate ?? DateTime.now(),
          selectedSlot: appt.time,
          patientName: appt.patientName ??
              (defaults['fullName']!.isNotEmpty
                  ? defaults['fullName']!
                  : 'Patient'),
          patientAge: appt.patientAge ?? '24',
          patientCnic: appt.patientCnic ?? '—',
          patientPhone: appt.patientPhone ??
              (defaults['phone']!.isNotEmpty ? defaults['phone']! : '—'),
          reasonForVisit:
              appt.reasonForVisit ?? 'Routine Clinical Follow-up & Review',
          paymentMethod: appt.paymentMethod ?? 'EasyPaisa',
          bookingRef: refId,
          tokenNumber: appt.tokenNumber,
          status: appt.status,
        ),
      ),
    );
  }

  Future<void> _openDoctorChat(Appointment appt) async {
    final docId = appt.doctorId;
    if (!SupabaseService.instance.isReady ||
        docId == null ||
        !SupabaseService.instance.isUuid(docId)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Sign in and book a verified doctor to start live chat.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final peerUid = await ChatService.instance.resolveDoctorUserId(docId);
    if (!mounted) return;
    if (peerUid == null || !SupabaseService.instance.isUuid(peerUid)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Doctor account is not linked for messaging yet.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChatRoomScreen(
          peerUserId: peerUid,
          peerName: appt.doctorName,
          peerSubtitle: '${appt.specialty} • ${appt.hospital}',
          peerRole: 'doctor',
        ),
      ),
    );
  }

  Future<void> _openReviewScreen(Appointment appt) async {
    final updatedAppt = await Navigator.push<Appointment>(
      context,
      MaterialPageRoute(
        builder: (_) => DoctorReviewScreen(appointment: appt),
      ),
    );

    if (updatedAppt != null) {
      if (SupabaseService.instance.isReady &&
          SupabaseService.instance.isUuid(appt.id)) {
        try {
          await SupabaseService.instance.submitAppointmentReview(
            appointmentId: appt.id,
            rating: updatedAppt.patientRating ?? 5.0,
            review: updatedAppt.patientReview ?? '',
          );
        } catch (e) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to submit review: $e'),
              backgroundColor: AppColors.error,
              behavior: SnackBarBehavior.floating,
            ),
          );
          return;
        }
      } else {
        setState(() {
          final idx = _appointmentList.indexWhere((a) => a.id == updatedAppt.id);
          if (idx != -1) {
            _appointmentList[idx] = updatedAppt;
          }
        });
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.check_circle_rounded,
                  color: Colors.white, size: 16),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Verified review published for ${updatedAppt.doctorName}!',
                ),
              ),
            ],
          ),
          backgroundColor: const Color(0xFF059669),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _showDoctorCallNotice(Appointment appt) {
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
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 20),
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  shape: BoxShape.circle,
                  border: Border.all(color: const Color(0xFFBFDBFE)),
                ),
                child: const Icon(
                  Icons.videocam_outlined,
                  color: AppColors.primary,
                  size: 28,
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Teleconsultation Security Policy',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'To prevent doctor disruptions during live clinical operations, patients cannot dial in advance.\n\n${appt.doctorName} will initiate your encrypted video consultation precisely at ${appt.time}.\n\nPlease ensure your device internet is active and stay in this app.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppColors.textSecondary,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(ctx),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 0,
                  ),
                  child: const Text(
                    'Understood',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showCancelDialog(Appointment appt) {
    String selectedReason = 'Schedule Conflict';
    final reasons = [
      'Schedule Conflict',
      'Recovered / Feeling Better',
      'Prefer in-person doctor visit',
      'Emergency personal circumstances',
    ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setSheetState) => Container(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          decoration: const BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(24),
              topRight: Radius.circular(24),
            ),
          ),
          child: SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 44,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Cancel Appointment',
                  style: TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Appointment with ${appt.doctorName} on ${appt.date} (${appt.time}) will be cancelled.',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Reason for cancellation:',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                Column(
                  children: reasons.map((r) {
                    final isSel = selectedReason == r;
                    return InkWell(
                      onTap: () => setSheetState(() => selectedReason = r),
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 6),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 10),
                        decoration: BoxDecoration(
                          color: isSel
                              ? AppColors.primaryLight
                              : AppColors.background,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: isSel ? AppColors.primary : AppColors.border,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              isSel
                                  ? Icons.radio_button_checked_rounded
                                  : Icons.radio_button_unchecked_rounded,
                              size: 18,
                              color: isSel
                                  ? AppColors.primary
                                  : AppColors.textMuted,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                r,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight:
                                      isSel ? FontWeight.w600 : FontWeight.w400,
                                  color: isSel
                                      ? AppColors.primaryDark
                                      : AppColors.textPrimary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(ctx),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(double.infinity, 44),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text('Keep Booking'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () async {
                          if (SupabaseService.instance.isReady &&
                              SupabaseService.instance.isUuid(appt.id)) {
                            try {
                              await SupabaseService.instance
                                  .updateAppointmentStatus(
                                appointmentId: appt.id,
                                status: 'Cancelled',
                                cancelReason: selectedReason,
                                isLiveNow: false,
                              );
                            } catch (e) {
                              if (!mounted) return;
                              ScaffoldMessenger.of(this.context).showSnackBar(
                                SnackBar(
                                  content: Text('Cancel failed: $e'),
                                  backgroundColor: AppColors.error,
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                              return;
                            }
                          } else {
                            setState(() {
                              final idx = _appointmentList
                                  .indexWhere((a) => a.id == appt.id);
                              if (idx != -1) {
                                _appointmentList[idx] = appt.copyWith(
                                  status: 'Cancelled',
                                  isLiveNow: false,
                                  cancelReason: selectedReason,
                                );
                              }
                            });
                          }
                          if (!ctx.mounted) return;
                          Navigator.pop(ctx);
                          if (!mounted) return;
                          ScaffoldMessenger.of(this.context).showSnackBar(
                            const SnackBar(
                              content: Text('Appointment has been cancelled.'),
                              backgroundColor: Color(0xFFEF4444),
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFEF4444),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          minimumSize: const Size(double.infinity, 44),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text(
                          'Confirm Cancel',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _rescheduleAppointment(Appointment appt) {
    final doctor = _findDoctorForAppointment(appt);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AppointmentBookingScreen(
          doctor: doctor,
          initialMode: appt.type == 'Teleconsult'
              ? 'Teleconsultation'
              : 'Hospital Visit',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool hasLiveAuth = SupabaseService.instance.isReady &&
        SupabaseConfig.client?.auth.currentUser != null;

    if (!hasLiveAuth) {
      return _buildScaffold(
        appointments: _appointmentList,
        isLoading: false,
      );
    }

    return StreamBuilder<List<Appointment>>(
      stream: _appointmentsStream ??
          SupabaseService.instance.streamPatientAppointments(),
      builder: (context, snapshot) {
        final list = snapshot.data ?? const <Appointment>[];
        final isLoading =
            snapshot.connectionState == ConnectionState.waiting &&
                !snapshot.hasData;
        return _buildScaffold(appointments: list, isLoading: isLoading);
      },
    );
  }

  Widget _buildScaffold({
    required List<Appointment> appointments,
    required bool isLoading,
  }) {
    final upcomingCount =
        appointments.where((a) => a.status == 'Upcoming').length;
    final completedCount =
        appointments.where((a) => a.status == 'Completed').length;
    final cancelledCount =
        appointments.where((a) => a.status == 'Cancelled').length;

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
          child: const SafeArea(
            bottom: false,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 2),
              child: Center(
                child: Text(
                  'My Appointments',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      body: isLoading
          ? _buildAppointmentsShimmer()
          : Column(
              children: [
                const SizedBox(height: 12),
                // Clean Simple Filter Tabs (No Card Wrapper)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      _buildFilterTab(0, 'Upcoming ($upcomingCount)'),
                      const SizedBox(width: 8),
                      _buildFilterTab(1, 'Completed ($completedCount)'),
                      const SizedBox(width: 8),
                      _buildFilterTab(2, 'Cancelled ($cancelledCount)'),
                    ],
                  ),
                ),
                const SizedBox(height: 10),

                // Tab views
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      _buildAppointmentList('Upcoming', appointments),
                      _buildAppointmentList('Completed', appointments),
                      _buildAppointmentList('Cancelled', appointments),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildAppointmentsShimmer() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      child: Column(
        children: [
          const Row(
            children: [
              Expanded(child: ShimmerBox(width: double.infinity, height: 36, borderRadius: 10)),
              SizedBox(width: 8),
              Expanded(child: ShimmerBox(width: double.infinity, height: 36, borderRadius: 10)),
              SizedBox(width: 8),
              Expanded(child: ShimmerBox(width: double.infinity, height: 36, borderRadius: 10)),
            ],
          ),
          const SizedBox(height: 14),
          Expanded(
            child: ListView.separated(
              physics: const NeverScrollableScrollPhysics(),
              itemCount: 3,
              separatorBuilder: (_, __) => const SizedBox(height: 14),
              itemBuilder: (_, __) {
                return Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              ShimmerBox(width: 74, height: 22, borderRadius: 7),
                              SizedBox(width: 6),
                              ShimmerBox(width: 62, height: 22, borderRadius: 7),
                            ],
                          ),
                          ShimmerBox(width: 70, height: 22, borderRadius: 7),
                        ],
                      ),
                      SizedBox(height: 12),
                      Row(
                        children: [
                          ShimmerBox(width: 48, height: 48, borderRadius: 12),
                          SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                ShimmerBox(width: 140, height: 14, borderRadius: 6),
                                SizedBox(height: 6),
                                ShimmerBox(width: 170, height: 11, borderRadius: 6),
                              ],
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 12),
                      ShimmerBox(width: double.infinity, height: 38, borderRadius: 10),
                      SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(child: ShimmerBox(width: double.infinity, height: 32, borderRadius: 8)),
                          SizedBox(width: 8),
                          Expanded(child: ShimmerBox(width: double.infinity, height: 32, borderRadius: 8)),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterTab(int tabIndex, String label) {
    final isSelected = _tabController.index == tabIndex;
    return Expanded(
      child: InkWell(
        onTap: () {
          setState(() {
            _tabController.animateTo(tabIndex);
          });
        },
        borderRadius: BorderRadius.circular(10),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          height: 36,
          decoration: BoxDecoration(
            color: isSelected ? AppColors.primary : AppColors.surface,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isSelected ? AppColors.primary : AppColors.border,
            ),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.22),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Center(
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
      ),
    );
  }

  Widget _buildAppointmentList(String status, List<Appointment> appointments) {
    final list = appointments.where((a) => a.status == status).toList();

    if (list.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.border),
                ),
                child: const Icon(
                  Icons.calendar_today_rounded,
                  size: 28,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'No $status Appointments',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Book consultations with top surgeons & specialists.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      itemCount: list.length,
      itemBuilder: (context, index) {
        final appt = list[index];
        return Column(
          children: [
            _buildAppointmentCard(appt),
            _buildDottedLine(),
            const SizedBox(height: 8),
          ],
        );
      },
    );
  }

  Widget _buildDottedLine() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      child: LayoutBuilder(
        builder: (context, constraints) {
          const dashWidth = 5.0;
          const dashSpace = 4.0;
          final dashCount =
              (constraints.constrainWidth() / (dashWidth + dashSpace)).floor();
          return Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(dashCount, (_) {
              return const SizedBox(
                width: dashWidth,
                height: 1.2,
                child: DecoratedBox(
                  decoration: BoxDecoration(color: AppColors.border),
                ),
              );
            }),
          );
        },
      ),
    );
  }

  Widget _buildAppointmentCard(Appointment appt) {
    final isUpcoming = appt.status == 'Upcoming';
    final isCompleted = appt.status == 'Completed';
    final isCancelled = appt.status == 'Cancelled';
    final isTeleconsult = appt.type.toLowerCase().contains('tele');
    final doctorImage = appt.doctorImageUrl ??
        'https://images.unsplash.com/photo-1622253692010-333f2da6031d?w=400&auto=format&fit=crop&q=80';

    return InkWell(
      onTap: () => _openAppointmentSlip(appt),
      borderRadius: BorderRadius.circular(18),
      child: Container(
        margin: const EdgeInsets.only(bottom: 2),
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.border),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.02),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Row 1: Mode Badge + Token + Status Badge (Zero-overflow responsive layout)
            Row(
              children: [
                // Mode Badge
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                  decoration: BoxDecoration(
                    color: isTeleconsult
                        ? const Color(0xFFEFF6FF)
                        : const Color(0xFFF0FDF4),
                    borderRadius: BorderRadius.circular(7),
                    border: Border.all(
                      color: isTeleconsult
                          ? const Color(0xFFBFDBFE)
                          : const Color(0xFFBBF7D0),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isTeleconsult
                            ? Icons.videocam_rounded
                            : Icons.local_hospital_rounded,
                        size: 12,
                        color: isTeleconsult
                            ? const Color(0xFF0284C7)
                            : const Color(0xFF16A34A),
                      ),
                      const SizedBox(width: 3.5),
                      Text(
                        isTeleconsult ? 'Video Call' : 'Hospital Visit',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w500,
                          color: isTeleconsult
                              ? const Color(0xFF0369A1)
                              : const Color(0xFF15803D),
                        ),
                      ),
                    ],
                  ),
                ),
                if (appt.tokenNumber != null &&
                    appt.tokenNumber!.isNotEmpty) ...[
                  const SizedBox(width: 6),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(7),
                    ),
                    child: Text(
                      'Token ${appt.tokenNumber}',
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ],
                const Spacer(),

                // Status Badge
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                  decoration: BoxDecoration(
                    color: isUpcoming
                        ? const Color(0xFFECFDF5)
                        : isCompleted
                            ? const Color(0xFFF1F5F9)
                            : const Color(0xFFFEF2F2),
                    borderRadius: BorderRadius.circular(7),
                    border: Border.all(
                      color: isUpcoming
                          ? const Color(0xFFA7F3D0)
                          : isCompleted
                              ? const Color(0xFFE2E8F0)
                              : const Color(0xFFFECACA),
                    ),
                  ),
                  child: Text(
                    isUpcoming
                        ? 'CONFIRMED'
                        : isCompleted
                            ? 'COMPLETED'
                            : 'CANCELLED',
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w600,
                      color: isUpcoming
                          ? const Color(0xFF047857)
                          : isCompleted
                              ? const Color(0xFF475569)
                              : const Color(0xFFDC2626),
                      letterSpacing: 0.2,
                    ),
                  ),
                ),

                if (isUpcoming) ...[
                  const SizedBox(width: 2),
                  SizedBox(
                    width: 22,
                    height: 22,
                    child: PopupMenuButton<String>(
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                      iconSize: 16,
                      icon: const Icon(
                        Icons.more_vert_rounded,
                        size: 16,
                        color: AppColors.textMuted,
                      ),
                      onSelected: (val) {
                        if (val == 'cancel') {
                          _showCancelDialog(appt);
                        } else if (val == 'reschedule') {
                          _rescheduleAppointment(appt);
                        }
                      },
                      itemBuilder: (_) => [
                        const PopupMenuItem(
                          value: 'reschedule',
                          child: Row(
                            children: [
                              Icon(Icons.edit_calendar_rounded,
                                  size: 16, color: AppColors.primary),
                              SizedBox(width: 8),
                              Text('Reschedule Slot',
                                  style: TextStyle(fontSize: 12.5)),
                            ],
                          ),
                        ),
                        const PopupMenuItem(
                          value: 'cancel',
                          child: Row(
                            children: [
                              Icon(Icons.cancel_outlined,
                                  size: 16, color: Color(0xFFEF4444)),
                              SizedBox(width: 8),
                              Text('Cancel Booking',
                                  style: TextStyle(
                                      fontSize: 12.5,
                                      color: Color(0xFFEF4444))),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 12),

            // Row 2: Doctor Profile Row
            Row(
              children: [
                Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.network(
                        doctorImage,
                        width: 44,
                        height: 44,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                          width: 44,
                          height: 44,
                          color: AppColors.primaryLight,
                          child: const Icon(Icons.person,
                              color: AppColors.primary, size: 24),
                        ),
                      ),
                    ),
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: Container(
                        padding: const EdgeInsets.all(2),
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.verified_rounded,
                          size: 12,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        appt.doctorName,
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        appt.specialty,
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w500,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        appt.hospital,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Row 3: Schedule, Fee & Payment Strip
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.calendar_today_rounded,
                        size: 12,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        appt.date,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Icon(
                        Icons.access_time_rounded,
                        size: 12,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        appt.time,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: AppColors.primary,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        appt.fee,
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                  if ((appt.paymentMethod != null &&
                          appt.paymentMethod!.isNotEmpty) ||
                      (appt.reasonForVisit != null &&
                          appt.reasonForVisit!.isNotEmpty)) ...[
                    const SizedBox(height: 6),
                    const Divider(height: 1, color: AppColors.border),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        if (appt.reasonForVisit != null &&
                            appt.reasonForVisit!.isNotEmpty)
                          Expanded(
                            child: Text(
                              'Note: ${appt.reasonForVisit}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 10.5,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          )
                        else
                          const Spacer(),
                        if (appt.paymentMethod != null &&
                            appt.paymentMethod!.isNotEmpty) ...[
                          const SizedBox(width: 8),
                          Text(
                            '${appt.paymentMethod} • ${appt.paymentStatus ?? 'Paid'}',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: (appt.paymentStatus ?? 'Paid') == 'Paid'
                                  ? const Color(0xFF047857)
                                  : const Color(0xFFB45309),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ],
              ),
            ),

            // Row 4: Teleconsultation Doctor Call Guard Notice
            if (isUpcoming && isTeleconsult) ...[
              const SizedBox(height: 10),
              if (appt.isLiveNow)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                  decoration: BoxDecoration(
                    color: const Color(0xFFECFDF5),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFA7F3D0)),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: Color(0xFF10B981),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${appt.doctorName} is online & ready for session!',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            color: Color(0xFF047857),
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              else
                InkWell(
                  onTap: () => _showDoctorCallNotice(appt),
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.lock_clock_rounded,
                          size: 14,
                          color: AppColors.textMuted,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Doctor will initiate call at ${appt.time} (Patient dial disabled)',
                            style: const TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                        const Icon(
                          Icons.info_outline_rounded,
                          size: 13,
                          color: AppColors.textMuted,
                        ),
                      ],
                    ),
                  ),
                ),
            ],

            // Row 5: Cancelled Reason (Doctor vs Patient)
            if (isCancelled && appt.cancelReason != null) ...[
              const SizedBox(height: 10),
              Builder(
                builder: (_) {
                  final rawReason = appt.cancelReason!;
                  final byDoctor =
                      rawReason.toLowerCase().startsWith('cancelled by doctor:');
                  final cleanReason = byDoctor
                      ? rawReason
                          .replaceFirst(
                            RegExp(r'^cancelled by doctor:\s*', caseSensitive: false),
                            '',
                          )
                          .trim()
                      : rawReason;
                  return Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF2F2),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFFECACA)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(
                          padding: EdgeInsets.only(top: 1),
                          child: Icon(
                            Icons.info_rounded,
                            size: 14,
                            color: Color(0xFFDC2626),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                byDoctor
                                    ? 'Cancelled by Doctor'
                                    : 'Cancellation Reason',
                                style: const TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF991B1B),
                                ),
                              ),
                              const SizedBox(height: 1),
                              Text(
                                cleanReason,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                  color: Color(0xFFB91C1C),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ],

            const SizedBox(height: 12),

            // Row 6: Primary Actions
            if (isUpcoming)
              Row(
                children: [
                  // Direct Cancel Button
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _showCancelDialog(appt),
                      icon: const Icon(Icons.close_rounded, size: 13),
                      label: const Text('Cancel'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFFDC2626),
                        side: const BorderSide(color: Color(0xFFFCA5A5)),
                        minimumSize: const Size(0, 32),
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 0),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  // E-Slip Button
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _openAppointmentSlip(appt),
                      icon: const Icon(Icons.receipt_long_rounded, size: 13),
                      label: const Text('View E-Slip'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(0, 32),
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 0),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        elevation: 0,
                        textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Tooltip(
                    message: 'Chat with Doctor',
                    child: InkWell(
                      onTap: () => _openDoctorChat(appt),
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        width: 34,
                        height: 32,
                        decoration: BoxDecoration(
                          color: AppColors.primaryLight,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(
                          Icons.chat_bubble_outline_rounded,
                          size: 16,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ),
                  if (appt.isLiveNow) ...[
                    const SizedBox(width: 8),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => PatientVideoConsultationScreen(
                                appointment: appt,
                              ),
                            ),
                          );
                        },
                        icon: const Icon(Icons.videocam_rounded, size: 14),
                        label: const Text('Join Now'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF10B981),
                          foregroundColor: Colors.white,
                          minimumSize: const Size(0, 32),
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 0),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          elevation: 0,
                          textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                  ],
                ],
              )
            else if (isCompleted) ...[
              if (appt.hasReviewed) ...[
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFFBEB),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFFFDE68A)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.star_rounded, size: 15, color: Color(0xFFF59E0B)),
                      const SizedBox(width: 4),
                      Text(
                        '${appt.patientRating!.toStringAsFixed(1)} ★ Rated',
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFFB45309),
                        ),
                      ),
                      const SizedBox(width: 6),
                      const Text(
                        '• Verified Review',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFFD97706),
                        ),
                      ),
                      const Spacer(),
                      InkWell(
                        onTap: () => _openReviewScreen(appt),
                        child: const Text(
                          'Edit Review',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
              ] else ...[
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () => _openReviewScreen(appt),
                    icon: const Icon(Icons.star_rounded, size: 14, color: Color(0xFFF59E0B)),
                    label: const Text('Rate Consultation (Verified)'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFFFFBEB),
                      foregroundColor: const Color(0xFFB45309),
                      side: const BorderSide(color: Color(0xFFFDE68A)),
                      minimumSize: const Size(double.infinity, 30),
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 0),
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
                const SizedBox(height: 6),
              ],
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _openAppointmentSlip(appt),
                      icon: const Icon(Icons.receipt_long_rounded, size: 13),
                      label: const Text('View Slip'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 32),
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 0),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        final doctor = _findDoctorForAppointment(appt);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => DoctorProfileScreen(doctor: doctor),
                          ),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(0, 32),
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 0),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        elevation: 0,
                        textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                      ),
                      child: const Text('Book Follow-up'),
                    ),
                  ),
                ],
              ),
            ]
            else
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _openAppointmentSlip(appt),
                      icon: const Icon(Icons.receipt_long_rounded, size: 13),
                      label: const Text('View Details'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 32),
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 0),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () {
                        final doctor = _findDoctorForAppointment(appt);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => DoctorProfileScreen(doctor: doctor),
                          ),
                        );
                      },
                      icon: const Icon(Icons.refresh_rounded, size: 14),
                      label: const Text('Re-Book Slot'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(0, 32),
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 0),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        elevation: 0,
                        textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Tooltip(
                    message: 'Chat with Doctor',
                    child: InkWell(
                      onTap: () => _openDoctorChat(appt),
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        width: 34,
                        height: 32,
                        decoration: BoxDecoration(
                          color: AppColors.primaryLight,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(
                          Icons.chat_bubble_outline_rounded,
                          size: 16,
                          color: AppColors.primary,
                        ),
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
}