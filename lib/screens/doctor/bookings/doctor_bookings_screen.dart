import 'package:flutter/material.dart';
import '../../../core/app_colors.dart';
import '../../../core/portal_registry.dart';
import '../../../core/supabase_service.dart';
import '../../../models/appointment.dart';
import '../../chat/chat_room_screen.dart';
import '../consultation/doctor_video_consultation_screen.dart';
import '../chart/doctor_patient_chart_screen.dart';

class DoctorBookingsScreen extends StatefulWidget {
  const DoctorBookingsScreen({super.key});

  @override
  State<DoctorBookingsScreen> createState() => _DoctorBookingsScreenState();
}

class _DoctorBookingsScreenState extends State<DoctorBookingsScreen> {
  int _selectedDayIndex = 0;
  String _activeFilter = 'All'; // 'All', 'Upcoming', 'Teleconsult', 'Completed'
  String _searchQuery = '';
  bool _isSearchVisible = false;
  final TextEditingController _searchController = TextEditingController();

  // Dynamic date strip: All + Today + next 4 days
  late final List<Map<String, dynamic>> _days = _buildDayStripItems();

  static List<Map<String, dynamic>> _buildDayStripItems() {
    const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final items = <Map<String, dynamic>>[
      {'day': 'All', 'date': '•', 'month': '', 'dateObj': null},
    ];
    for (int i = 0; i < 5; i++) {
      final d = today.add(Duration(days: i));
      items.add({
        'day': i == 0 ? 'Today' : weekdays[d.weekday - 1],
        'date': '${d.day}',
        'month': months[d.month - 1],
        'dateObj': d,
      });
    }
    return items;
  }

  // Sample Doctor Bookings
  final List<Map<String, dynamic>> _bookings = [
    {
      'id': 'BK-101',
      'name': 'Junaid Tariq',
      'ageGender': '24 Y • Male',
      'token': 'Token #03',
      'time': '02:30 PM',
      'type': 'Teleconsult',
      'case': 'Cholecystectomy Post-Op Review',
      'status': 'Upcoming',
      'initials': 'JT',
      'isTeleconsult': true,
    },
    {
      'id': 'BK-102',
      'name': 'Amina Bibi',
      'ageGender': '32 Y • Female',
      'token': 'Token #04',
      'time': '03:15 PM',
      'type': 'Teleconsult',
      'case': 'Appendectomy Incision Check',
      'status': 'Upcoming',
      'initials': 'AB',
      'isTeleconsult': true,
    },
    {
      'id': 'BK-103',
      'name': 'Usman Farooq',
      'ageGender': '45 Y • Male',
      'token': 'Token #05',
      'time': '03:45 PM',
      'type': 'In-Clinic',
      'case': 'Hernia Surgical Follow-up',
      'status': 'Upcoming',
      'initials': 'UF',
      'isTeleconsult': false,
    },
    {
      'id': 'BK-104',
      'name': 'Zainab Fatima',
      'ageGender': '28 Y • Female',
      'token': 'Token #06',
      'time': '04:15 PM',
      'type': 'In-Clinic',
      'case': 'Thyroidectomy Stitch Removal',
      'status': 'Upcoming',
      'initials': 'ZF',
      'isTeleconsult': false,
    },
    {
      'id': 'BK-105',
      'name': 'Bilal Ahmed',
      'ageGender': '38 Y • Male',
      'token': 'Token #01',
      'time': '11:00 AM',
      'type': 'In-Clinic',
      'case': 'Laparoscopy Pre-Op Consultation',
      'status': 'Completed',
      'initials': 'BA',
      'isTeleconsult': false,
    },
    {
      'id': 'BK-106',
      'name': 'Sadia Noor',
      'ageGender': '29 Y • Female',
      'token': 'Token #02',
      'time': '11:30 AM',
      'type': 'Teleconsult',
      'case': 'Wound AI Scan Consultation',
      'status': 'Completed',
      'initials': 'SN',
      'isTeleconsult': true,
    },
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<Map<String, dynamic>> _toBookingMaps(List<Appointment> rows) {
    return rows.map((appt) {
      final pName = (appt.patientName != null && appt.patientName!.isNotEmpty)
          ? appt.patientName!
          : 'Patient';
      final parts =
          pName.split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
      final initials = parts.length >= 2
          ? '${parts[0][0]}${parts[1][0]}'.toUpperCase()
          : (pName.length >= 2 ? pName.substring(0, 2) : pName).toUpperCase();
      final ageStr =
          appt.patientAge != null && appt.patientAge!.isNotEmpty
              ? '${appt.patientAge} Y'
              : 'Adult';
      final phoneStr =
          appt.patientPhone != null && appt.patientPhone!.isNotEmpty
              ? appt.patientPhone!
              : 'CareSpectrum Patient';
      return {
        'id': appt.id,
        'patientId': appt.patientId,
        'name': pName,
        'ageGender': '$ageStr • $phoneStr',
        'phone': (appt.patientPhone != null && appt.patientPhone!.isNotEmpty)
            ? appt.patientPhone!
            : 'Not provided',
        'cnic': (appt.patientCnic != null && appt.patientCnic!.isNotEmpty)
            ? appt.patientCnic!
            : 'Not provided',
        'fee': appt.fee,
        'paymentMethod':
            (appt.paymentMethod != null && appt.paymentMethod!.isNotEmpty)
                ? appt.paymentMethod!
                : 'Cash on Visit',
        'paymentStatus':
            (appt.paymentStatus != null && appt.paymentStatus!.isNotEmpty)
                ? appt.paymentStatus!
                : 'Pending',
        'cancelReason': appt.cancelReason,
        'token': (appt.tokenNumber != null && appt.tokenNumber!.isNotEmpty)
            ? 'Token ${appt.tokenNumber}'
            : 'Token #01',
        'time': '${appt.date} • ${appt.time}',
        'type': appt.type == 'Teleconsult' ? 'Teleconsult' : 'In-Clinic',
        'case': (appt.reasonForVisit != null && appt.reasonForVisit!.isNotEmpty)
            ? appt.reasonForVisit!
            : 'Clinical Consultation',
        'status': appt.status,
        'initials': initials,
        'isTeleconsult': appt.type == 'Teleconsult',
        'rawDate': appt.rawDate,
      };
    }).toList();
  }

  List<Map<String, dynamic>> _filterBookings(List<Map<String, dynamic>> source) {
    final selectedDate = _days[_selectedDayIndex]['dateObj'] as DateTime?;
    return source.where((b) {
      if (selectedDate != null && b['rawDate'] is DateTime) {
        final d = b['rawDate'] as DateTime;
        if (d.year != selectedDate.year ||
            d.month != selectedDate.month ||
            d.day != selectedDate.day) {
          return false;
        }
      }

      // 1. Tab Filter
      if (_activeFilter == 'Upcoming' && b['status'] != 'Upcoming') return false;
      if (_activeFilter == 'Completed' && b['status'] != 'Completed') return false;
      if (_activeFilter == 'Cancelled' && b['status'] != 'Cancelled') return false;
      if (_activeFilter == 'Teleconsult' && b['isTeleconsult'] != true) return false;

      // 2. Search Query
      if (_searchQuery.isNotEmpty) {
        final q = _searchQuery.toLowerCase();
        final name = (b['name'] as String).toLowerCase();
        final token = (b['token'] as String).toLowerCase();
        final caseTitle = (b['case'] as String).toLowerCase();
        if (!name.contains(q) && !token.contains(q) && !caseTitle.contains(q)) {
          return false;
        }
      }
      return true;
    }).toList();
  }

  Future<bool> _updateBookingStatus(
    Map<String, dynamic> b, {
    required String status,
    String? cancelReason,
    required String successMessage,
    Color snackbarColor = AppColors.primary,
  }) async {
    final id = (b['id'] ?? '').toString();
    if (SupabaseService.instance.isReady &&
        SupabaseService.instance.isUuid(id)) {
      try {
        await SupabaseService.instance.updateAppointmentStatus(
          appointmentId: id,
          status: status,
          cancelReason: cancelReason,
          isLiveNow: false,
        );
      } catch (e) {
        if (!mounted) return false;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to update appointment: $e'),
            behavior: SnackBarBehavior.floating,
            backgroundColor: AppColors.error,
          ),
        );
        return false;
      }
    } else {
      setState(() {
        b['status'] = status;
        if (cancelReason != null) b['cancelReason'] = cancelReason;
      });
    }
    if (!mounted) return true;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(successMessage),
        behavior: SnackBarBehavior.floating,
        backgroundColor: snackbarColor,
      ),
    );
    return true;
  }

  Future<void> _markBookingCompleted(Map<String, dynamic> b) {
    return _updateBookingStatus(
      b,
      status: 'Completed',
      successMessage: '${b['name']} marked as Completed.',
    );
  }

  void _showCancelBookingDialog(Map<String, dynamic> b) {
    String selectedReason = 'Doctor Emergency / OT Surgery';
    final reasons = [
      'Doctor Emergency / OT Surgery',
      'Clinic Schedule Adjusted',
      'Patient Requested Cancellation',
      'Doctor Unavailable Today',
    ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setSheetState) => Container(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
          decoration: const BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Cancel Patient Appointment',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${b['name']} (${b['time']}) will be notified and slot will reopen.',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Select reason:',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                ...reasons.map((r) {
                  final isSel = selectedReason == r;
                  return InkWell(
                    onTap: () => setSheetState(() => selectedReason = r),
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 6),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color:
                            isSel ? const Color(0xFFFEF2F2) : AppColors.background,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: isSel
                              ? const Color(0xFFEF4444)
                              : AppColors.border,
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
                                ? const Color(0xFFDC2626)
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
                                    ? const Color(0xFFB91C1C)
                                    : AppColors.textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
                const SizedBox(height: 14),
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
                          final ok = await _updateBookingStatus(
                            b,
                            status: 'Cancelled',
                            cancelReason: 'Cancelled by Doctor: $selectedReason',
                            successMessage:
                                'Appointment with ${b['name']} cancelled.',
                            snackbarColor: const Color(0xFFEF4444),
                          );
                          if (ok && ctx.mounted) {
                            Navigator.pop(ctx);
                          }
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
            if (_isSearchVisible) _buildSearchBar(),

            // ==========================================
            // 3. HORIZONTAL DAY CALENDAR STRIP
            // ==========================================
            _buildDayStrip(),

            const SizedBox(height: 6),

            // ==========================================
            // 4. FILTER CAPSULE ROW
            // ==========================================
            _buildFilterRow(),

            const SizedBox(height: 8),

            // ==========================================
            // 5. BOOKINGS LIST
            // ==========================================
            Expanded(
              child: _buildBookingsList(),
            ),
          ],
        ),
      ),
    );
  }

  // =========================================================================
  // 1. HEADER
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
          // Left: Balanced spacing (No drawer on bookings!)
          const SizedBox(width: 32),

          // Title
          const Text(
            'Patient Bookings',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
              letterSpacing: -0.2,
            ),
          ),

          // Search Toggle Button
          InkWell(
            onTap: () {
              setState(() {
                _isSearchVisible = !_isSearchVisible;
                if (!_isSearchVisible) {
                  _searchQuery = '';
                  _searchController.clear();
                }
              });
            },
            borderRadius: BorderRadius.circular(8),
            child: Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: _isSearchVisible ? AppColors.primaryLight : AppColors.background,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: _isSearchVisible ? AppColors.primary : AppColors.border),
              ),
              child: Icon(
                _isSearchVisible ? Icons.close_rounded : Icons.search_rounded,
                size: 18,
                color: _isSearchVisible ? AppColors.primary : AppColors.textPrimary,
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
          controller: _searchController,
          onChanged: (val) {
            setState(() {
              _searchQuery = val.trim();
            });
          },
          decoration: const InputDecoration(
            hintText: 'Search patient, token, or diagnosis...',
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
  // 3. HORIZONTAL DAY STRIP
  // =========================================================================
  Widget _buildDayStrip() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      color: AppColors.surface,
      child: SizedBox(
        height: 56,
        child: ListView.separated(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          scrollDirection: Axis.horizontal,
          itemCount: _days.length,
          separatorBuilder: (_, __) => const SizedBox(width: 8),
          itemBuilder: (context, index) {
            final day = _days[index];
            final isSelected = _selectedDayIndex == index;

            return InkWell(
              onTap: () {
                setState(() {
                  _selectedDayIndex = index;
                });
              },
              borderRadius: BorderRadius.circular(12),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: 62,
                padding: const EdgeInsets.symmetric(vertical: 6),
                decoration: BoxDecoration(
                  color: isSelected ? AppColors.primary : AppColors.background,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isSelected ? AppColors.primary : AppColors.border,
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      (day['day'] ?? '').toString(),
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w500,
                        color: isSelected ? Colors.white70 : AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      (day['date'] ?? '').toString(),
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: isSelected ? Colors.white : AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  // =========================================================================
  // 4. FILTER CAPSULE ROW
  // =========================================================================
  Widget _buildFilterRow() {
    final filters = ['All', 'Upcoming', 'Teleconsult', 'Completed', 'Cancelled'];

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      height: 32,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: filters.length,
        separatorBuilder: (_, __) => const SizedBox(width: 6),
        itemBuilder: (context, idx) {
          final f = filters[idx];
          final isSelected = _activeFilter == f;

          return InkWell(
            onTap: () {
              setState(() {
                _activeFilter = f;
              });
            },
            borderRadius: BorderRadius.circular(8),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: isSelected ? AppColors.primary : AppColors.surface,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: isSelected ? AppColors.primary : AppColors.border,
                ),
              ),
              child: Center(
                child: Text(
                  f,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                    color: isSelected ? Colors.white : AppColors.textSecondary,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // =========================================================================
  // 5. BOOKINGS LIST
  // =========================================================================
  Widget _buildBookingsList() {
    final activeDocId =
        (PortalRegistry.instance.activeDoctor['id'] ?? '').toString();
    final hasLiveDoctorId = SupabaseService.instance.isReady &&
        SupabaseService.instance.isUuid(activeDocId);

    if (!hasLiveDoctorId) {
      return _buildBookingsListView(_filterBookings(_bookings));
    }

    return StreamBuilder<List<Appointment>>(
      stream: SupabaseService.instance.streamDoctorAppointments(activeDocId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final mapped = _toBookingMaps(snapshot.data ?? const <Appointment>[]);
        return _buildBookingsListView(_filterBookings(mapped));
      },
    );
  }

  Widget _buildBookingsListView(List<Map<String, dynamic>> list) {

    if (list.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.calendar_month_outlined, size: 42, color: AppColors.textMuted.withValues(alpha: 0.6)),
            const SizedBox(height: 8),
            const Text(
              'No bookings found',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
            ),
          ],
        ),
      );
    }

    final bool isDesktop = MediaQuery.of(context).size.width >= 700;

    return ListView.separated(
      padding: EdgeInsets.fromLTRB(isDesktop ? 20 : 16, 8, isDesktop ? 20 : 16, 24),
      itemCount: list.length,
      separatorBuilder: (_, __) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: _buildDottedLine(color: const Color(0xFFCBD5E1), dotWidth: 5, spacing: 3.5),
      ),
      itemBuilder: (context, index) {
        final b = list[index];
        final String status = (b['status'] ?? 'Upcoming').toString();
        final bool isUpcoming = status == 'Upcoming';
        final bool isCancelled = status == 'Cancelled';
        final bool isTeleconsult = b['isTeleconsult'] == true;

        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top Token & Status Row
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
                          b['token'],
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2.5),
                        decoration: BoxDecoration(
                          color: isTeleconsult ? const Color(0xFFECFDF5) : AppColors.surface,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              isTeleconsult ? Icons.videocam_rounded : Icons.local_hospital_rounded,
                              size: 11,
                              color: isTeleconsult ? const Color(0xFF047857) : AppColors.textSecondary,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              b['type'],
                              style: TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w500,
                                color: isTeleconsult ? const Color(0xFF047857) : AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2.5),
                        decoration: BoxDecoration(
                          color: isCancelled
                              ? const Color(0xFFFEF2F2)
                              : (isUpcoming
                                  ? const Color(0xFFECFDF5)
                                  : const Color(0xFFF1F5F9)),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          status,
                          style: TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w600,
                            color: isCancelled
                                ? const Color(0xFFDC2626)
                                : (isUpcoming
                                    ? const Color(0xFF047857)
                                    : const Color(0xFF475569)),
                          ),
                        ),
                      ),
                    ],
                  ),
                  Flexible(
                    child: Text(
                      b['time'],
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              // Patient Avatar & Info Row
              Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Center(
                      child: Text(
                        b['initials'],
                        style: const TextStyle(
                          fontSize: 13,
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
                          b['name'],
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        Text(
                          '${b['ageGender']} • ${b['case']}',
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

              const SizedBox(height: 10),

              // Actions Row (Responsive: Right-aligned on laptop, Full-touch on mobile)
              Builder(
                builder: (context) {
                  final bool isDesktopMode = MediaQuery.of(context).size.width >= 700;

                  if (isDesktopMode) {
                    return Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        // Details / Chart Button
                        OutlinedButton(
                          onPressed: () => _showPatientBriefSheet(b),
                          style: OutlinedButton.styleFrom(
                            backgroundColor: AppColors.surface,
                            foregroundColor: AppColors.textSecondary,
                            side: const BorderSide(color: AppColors.border),
                            minimumSize: const Size(90, 32),
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            textStyle: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          child: const Text('Details'),
                        ),
                        if (b['patientId'] != null &&
                            SupabaseService.instance
                                .isUuid(b['patientId'].toString())) ...[
                          const SizedBox(width: 8),
                          OutlinedButton.icon(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => ChatRoomScreen(
                                    peerUserId: b['patientId'].toString(),
                                    peerName: b['name'].toString(),
                                    peerSubtitle:
                                        'Token ${b['token']} • ${b['case']}',
                                    peerRole: 'patient',
                                  ),
                                ),
                              );
                            },
                            icon: const Icon(
                              Icons.chat_bubble_outline_rounded,
                              size: 13,
                            ),
                            label: const Text('Chat'),
                            style: OutlinedButton.styleFrom(
                              backgroundColor: AppColors.primaryLight,
                              foregroundColor: AppColors.primary,
                              side: BorderSide.none,
                              minimumSize: const Size(74, 32),
                              padding: const EdgeInsets.symmetric(horizontal: 10),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                              textStyle: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                        if (isUpcoming) ...[
                          const SizedBox(width: 8),
                          OutlinedButton(
                            onPressed: () => _showCancelBookingDialog(b),
                            style: OutlinedButton.styleFrom(
                              backgroundColor: AppColors.surface,
                              foregroundColor: const Color(0xFFDC2626),
                              side: const BorderSide(color: Color(0xFFFCA5A5)),
                              minimumSize: const Size(86, 32),
                              padding: const EdgeInsets.symmetric(horizontal: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                              textStyle: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            child: const Text('Cancel'),
                          ),
                          const SizedBox(width: 8),
                          OutlinedButton(
                            onPressed: () => _markBookingCompleted(b),
                            style: OutlinedButton.styleFrom(
                              backgroundColor: AppColors.surface,
                              foregroundColor: AppColors.primary,
                              side: const BorderSide(color: AppColors.border),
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
                            child: const Text('Mark Done ✓'),
                          ),
                        ],
                        if (isUpcoming && isTeleconsult) ...[
                          const SizedBox(width: 8),
                          ElevatedButton.icon(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => DoctorVideoConsultationScreen(
                                    appointmentId: b['id']?.toString(),
                                    patientId: b['patientId']?.toString(),
                                    patientName: b['name'],
                                    patientAgeGender: b['ageGender'],
                                    clinicalNote: b['case'],
                                    tokenNumber: b['token'],
                                    initials: b['initials'],
                                  ),
                                ),
                              );
                            },
                            icon: const Icon(Icons.videocam_rounded, size: 14),
                            label: const Text('Start Call'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF10B981),
                              foregroundColor: Colors.white,
                              minimumSize: const Size(120, 32),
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

                  // Mobile View (Unchanged Original Full-Touch Width)
                  return Row(
                    children: [
                      if (isUpcoming && isTeleconsult) ...[
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => DoctorVideoConsultationScreen(
                                    appointmentId: b['id']?.toString(),
                                    patientId: b['patientId']?.toString(),
                                    patientName: b['name'],
                                    patientAgeGender: b['ageGender'],
                                    clinicalNote: b['case'],
                                    tokenNumber: b['token'],
                                    initials: b['initials'],
                                  ),
                                ),
                              );
                            },
                            icon: const Icon(Icons.videocam_rounded, size: 13),
                            label: const Text('Start Call'),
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
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                      ],

                      if (isUpcoming) ...[
                        OutlinedButton(
                          onPressed: () => _markBookingCompleted(b),
                          style: OutlinedButton.styleFrom(
                            backgroundColor: AppColors.surface,
                            foregroundColor: AppColors.primary,
                            side: const BorderSide(color: AppColors.border),
                            minimumSize: const Size(0, 30),
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            textStyle: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          child: const Text('Mark Done ✓'),
                        ),
                        const SizedBox(width: 8),
                      ],

                      // Details / Chart Button
                      OutlinedButton(
                        onPressed: () => _showPatientBriefSheet(b),
                        style: OutlinedButton.styleFrom(
                          backgroundColor: AppColors.surface,
                          foregroundColor: AppColors.textSecondary,
                          side: const BorderSide(color: AppColors.border),
                          minimumSize: const Size(0, 30),
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          textStyle: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        child: const Text('Details'),
                      ),
                      if (b['patientId'] != null &&
                          SupabaseService.instance
                              .isUuid(b['patientId'].toString())) ...[
                        const SizedBox(width: 6),
                        Tooltip(
                          message: 'Chat with Patient',
                          child: InkWell(
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => ChatRoomScreen(
                                    peerUserId: b['patientId'].toString(),
                                    peerName: b['name'].toString(),
                                    peerSubtitle:
                                        'Token ${b['token']} • ${b['case']}',
                                    peerRole: 'patient',
                                  ),
                                ),
                              );
                            },
                            borderRadius: BorderRadius.circular(8),
                            child: Container(
                              width: 32,
                              height: 30,
                              decoration: BoxDecoration(
                                color: AppColors.primaryLight,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(
                                Icons.chat_bubble_outline_rounded,
                                size: 15,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ),
                      ],
                      if (isUpcoming) ...[
                        const SizedBox(width: 6),
                        Tooltip(
                          message: 'Cancel Appointment',
                          child: InkWell(
                            onTap: () => _showCancelBookingDialog(b),
                            borderRadius: BorderRadius.circular(8),
                            child: Container(
                              width: 32,
                              height: 30,
                              decoration: BoxDecoration(
                                color: const Color(0xFFFEF2F2),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: const Color(0xFFFCA5A5),
                                ),
                              ),
                              child: const Icon(
                                Icons.close_rounded,
                                size: 15,
                                color: Color(0xFFDC2626),
                              ),
                            ),
                          ),
                        ),
                      ],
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
  // PATIENT BRIEF SHEET
  // =========================================================================
  void _showPatientBriefSheet(Map<String, dynamic> b) {
    final String status = (b['status'] ?? 'Upcoming').toString();
    final bool isUpcoming = status == 'Upcoming';
    final bool isCancelled = status == 'Cancelled';
    final String phone = (b['phone'] ?? 'Not provided').toString();
    final String cnic = (b['cnic'] ?? 'Not provided').toString();
    final String fee = (b['fee'] ?? 'PKR 2,500').toString();
    final String payMethod = (b['paymentMethod'] ?? 'Cash on Visit').toString();
    final String payStatus = (b['paymentStatus'] ?? 'Pending').toString();
    final String reason =
        (b['case'] ?? 'Routine Clinical Consultation').toString();
    final String? cancelReason = b['cancelReason'] as String?;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: Container(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 20),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
              ),
              child: SafeArea(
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
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                (b['name'] ?? 'Patient').toString(),
                                style: const TextStyle(
                                  fontSize: 16.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${b['time']} • ${b['type']}',
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEFF6FF),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            (b['token'] ?? 'Token #01').toString(),
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const Divider(height: 1, color: AppColors.border),
                    const SizedBox(height: 12),

                    // Real Patient Info Rows
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        children: [
                          _buildDetailMetaRow(
                            Icons.phone_outlined,
                            'Contact',
                            phone,
                          ),
                          const SizedBox(height: 8),
                          _buildDetailMetaRow(
                            Icons.badge_outlined,
                            'CNIC',
                            cnic,
                          ),
                          const SizedBox(height: 8),
                          _buildDetailMetaRow(
                            Icons.payments_outlined,
                            'Payment',
                            '$fee • $payMethod ($payStatus)',
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 12),
                    const Text(
                      'Visit Reason & Clinical Note',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(11),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Text(
                        reason,
                        style: const TextStyle(
                          fontSize: 12,
                          height: 1.4,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),

                    if (isCancelled &&
                        cancelReason != null &&
                        cancelReason.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF2F2),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0xFFFECACA)),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.info_rounded,
                              size: 14,
                              color: Color(0xFFDC2626),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                cancelReason,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w500,
                                  color: Color(0xFFB91C1C),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],

                    const SizedBox(height: 14),
                    Row(
                      children: [
                        if (isUpcoming) ...[
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () {
                                Navigator.pop(ctx);
                                _showCancelBookingDialog(b);
                              },
                              icon: const Icon(Icons.close_rounded, size: 15),
                              label: const Text('Cancel'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: const Color(0xFFDC2626),
                                side: const BorderSide(color: Color(0xFFFCA5A5)),
                                minimumSize: const Size(0, 42),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                textStyle: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                        ],
                        Expanded(
                          flex: 2,
                          child: ElevatedButton.icon(
                            onPressed: () {
                              Navigator.pop(ctx);
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => DoctorPatientChartScreen(
                                    appointmentId: b['id']?.toString(),
                                    patientId: b['patientId']?.toString(),
                                    patientName:
                                        (b['name'] ?? 'Patient').toString(),
                                    patientAgeGender:
                                        (b['ageGender'] ?? 'Adult').toString(),
                                    mrn: b['token'] != null
                                        ? '#CS-${b['token'].toString().replaceAll(RegExp(r'[^0-9]'), '').padLeft(2, '0')}'
                                        : '#CS-89241',
                                    diagnosis: reason,
                                  ),
                                ),
                              );
                            },
                            icon: const Icon(
                              Icons.folder_shared_outlined,
                              size: 16,
                            ),
                            label: const Text('Open Clinical Chart'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                              minimumSize: const Size(0, 42),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                              elevation: 0,
                              textStyle: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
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
      },
    );
  }

  Widget _buildDetailMetaRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 15, color: AppColors.primary),
        const SizedBox(width: 8),
        SizedBox(
          width: 68,
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 11.5,
              color: AppColors.textMuted,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  // =========================================================================
  // DOTTED LINE WIDGET
  // =========================================================================
  Widget _buildDottedLine({
    Color color = const Color(0xFFCBD5E1),
    double height = 1.0,
    double dotWidth = 4.0,
    double spacing = 3.0,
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
