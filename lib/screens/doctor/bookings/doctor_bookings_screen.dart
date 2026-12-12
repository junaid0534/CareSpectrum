import 'dart:async';
import 'package:flutter/material.dart';
import '../../../core/app_colors.dart';
import '../../../core/portal_registry.dart';
import '../../../core/supabase_service.dart';
import '../../../models/appointment.dart';
import '../../../widgets/shimmer_skeleton.dart';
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
  bool _isSearchFocused = false;
  bool _showTopFilters = true;
  Timer? _scrollStopTimer;
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();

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
      'age': '24 Y',
      'phone': '0300-4521890',
      'ageGender': '24 Y • Male',
      'token': 'Token #03',
      'date': 'Today',
      'timeOnly': '02:30 PM',
      'time': 'Today • 02:30 PM',
      'type': 'Teleconsult',
      'case': 'Cholecystectomy Post-Op Review',
      'status': 'Upcoming',
      'initials': 'JT',
      'isTeleconsult': true,
    },
    {
      'id': 'BK-102',
      'name': 'Amina Bibi',
      'age': '32 Y',
      'phone': '0321-8841209',
      'ageGender': '32 Y • Female',
      'token': 'Token #04',
      'date': 'Today',
      'timeOnly': '03:15 PM',
      'time': 'Today • 03:15 PM',
      'type': 'Teleconsult',
      'case': 'Appendectomy Incision Check',
      'status': 'Upcoming',
      'initials': 'AB',
      'isTeleconsult': true,
    },
    {
      'id': 'BK-103',
      'name': 'Usman Farooq',
      'age': '45 Y',
      'phone': '0333-9102345',
      'ageGender': '45 Y • Male',
      'token': 'Token #05',
      'date': 'Today',
      'timeOnly': '03:45 PM',
      'time': 'Today • 03:45 PM',
      'type': 'In-Clinic',
      'case': 'Hernia Surgical Follow-up',
      'status': 'Upcoming',
      'initials': 'UF',
      'isTeleconsult': false,
    },
    {
      'id': 'BK-104',
      'name': 'Zainab Fatima',
      'age': '28 Y',
      'phone': '0345-6671234',
      'ageGender': '28 Y • Female',
      'token': 'Token #06',
      'date': 'Today',
      'timeOnly': '04:15 PM',
      'time': 'Today • 04:15 PM',
      'type': 'In-Clinic',
      'case': 'Thyroidectomy Stitch Removal',
      'status': 'Upcoming',
      'initials': 'ZF',
      'isTeleconsult': false,
    },
    {
      'id': 'BK-105',
      'name': 'Bilal Ahmed',
      'age': '38 Y',
      'phone': '0312-7745120',
      'ageGender': '38 Y • Male',
      'token': 'Token #01',
      'date': 'Today',
      'timeOnly': '11:00 AM',
      'time': 'Today • 11:00 AM',
      'type': 'In-Clinic',
      'case': 'Laparoscopy Pre-Op Consultation',
      'status': 'Completed',
      'initials': 'BA',
      'isTeleconsult': false,
    },
    {
      'id': 'BK-106',
      'name': 'Sadia Noor',
      'age': '29 Y',
      'phone': '0301-9981245',
      'ageGender': '29 Y • Female',
      'token': 'Token #02',
      'date': 'Today',
      'timeOnly': '11:30 AM',
      'time': 'Today • 11:30 AM',
      'type': 'Teleconsult',
      'case': 'Wound AI Scan Consultation',
      'status': 'Completed',
      'initials': 'SN',
      'isTeleconsult': true,
    },
  ];

  @override
  void initState() {
    super.initState();
    _searchFocusNode.addListener(() {
      if (mounted) {
        setState(() => _isSearchFocused = _searchFocusNode.hasFocus);
      }
    });
  }

  @override
  void dispose() {
    _scrollStopTimer?.cancel();
    _searchFocusNode.dispose();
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
        'age': ageStr,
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
        'date': appt.date,
        'timeOnly': appt.time,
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
        final name = (b['name'] ?? '').toString().toLowerCase();
        final phone = (b['phone'] ?? '').toString().toLowerCase();
        final token = (b['token'] ?? '').toString().toLowerCase();
        final caseTitle = (b['case'] ?? '').toString().toLowerCase();
        if (!name.contains(q) &&
            !phone.contains(q) &&
            !token.contains(q) &&
            !caseTitle.contains(q)) {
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
            // 3 & 4. COLLAPSIBLE DATE STRIP + FILTER CAPSULES
            // ==========================================
            ClipRect(
              child: AnimatedAlign(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                alignment: Alignment.topCenter,
                heightFactor: _showTopFilters ? 1.0 : 0.0,
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 180),
                  opacity: _showTopFilters ? 1.0 : 0.0,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _buildDayStrip(),
                      const SizedBox(height: 6),
                      _buildFilterRow(),
                      const SizedBox(height: 8),
                    ],
                  ),
                ),
              ),
            ),

            // ==========================================
            // 5. BOOKINGS LIST (Hides top filters while scrolling)
            // ==========================================
            Expanded(
              child: NotificationListener<ScrollNotification>(
                onNotification: _handleListScrollNotification,
                child: _buildBookingsList(),
              ),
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
  // 2. SEARCH BAR (Clean Rounded Pill)
  // =========================================================================
  Widget _buildSearchBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
      color: AppColors.surface,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        height: 44,
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: _isSearchFocused
                ? AppColors.primary.withValues(alpha: 0.7)
                : AppColors.border,
            width: _isSearchFocused ? 1.4 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: (_isSearchFocused ? AppColors.primary : Colors.black)
                  .withValues(alpha: _isSearchFocused ? 0.08 : 0.025),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            const SizedBox(width: 14),
            Icon(
              Icons.search_rounded,
              size: 19,
              color: _isSearchFocused ? AppColors.primary : AppColors.textMuted,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                controller: _searchController,
                focusNode: _searchFocusNode,
                autofocus: true,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textPrimary,
                ),
                onChanged: (val) {
                  setState(() {
                    _searchQuery = val.trim();
                  });
                },
                decoration: const InputDecoration(
                  hintText: 'Search patient, phone, or reason...',
                  hintStyle: TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textMuted,
                  ),
                  filled: false,
                  isDense: true,
                  contentPadding: EdgeInsets.symmetric(vertical: 10),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  disabledBorder: InputBorder.none,
                  errorBorder: InputBorder.none,
                ),
              ),
            ),
            if (_searchQuery.isNotEmpty)
              IconButton(
                onPressed: () {
                  _searchController.clear();
                  setState(() => _searchQuery = '');
                },
                icon: const Icon(
                  Icons.close_rounded,
                  size: 17,
                  color: AppColors.textMuted,
                ),
                tooltip: 'Clear',
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
              )
            else
              const SizedBox(width: 12),
          ],
        ),
      ),
    );
  }

  bool _handleListScrollNotification(ScrollNotification notification) {
    if (notification.depth != 0 || notification.metrics.axis != Axis.vertical) {
      return false;
    }

    if (notification is ScrollStartNotification) {
      if (notification.dragDetails != null) {
        _scrollStopTimer?.cancel();
        if (_showTopFilters) {
          setState(() => _showTopFilters = false);
        }
      }
    } else if (notification is ScrollUpdateNotification) {
      if (notification.dragDetails != null ||
          (notification.scrollDelta?.abs() ?? 0) > 2.5) {
        _scrollStopTimer?.cancel();
        if (_showTopFilters) {
          setState(() => _showTopFilters = false);
        }
      }
    } else if (notification is ScrollEndNotification) {
      _scrollStopTimer?.cancel();
      _scrollStopTimer = Timer(const Duration(milliseconds: 240), () {
        if (mounted && !_showTopFilters) {
          setState(() => _showTopFilters = true);
        }
      });
    }
    return false;
  }

  // =========================================================================
  // 3. HORIZONTAL DAY STRIP (Compact Pills)
  // =========================================================================
  Widget _buildDayStrip() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 6),
      color: AppColors.surface,
      child: SizedBox(
        height: 44,
        child: ListView.separated(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          scrollDirection: Axis.horizontal,
          itemCount: _days.length,
          separatorBuilder: (_, __) => const SizedBox(width: 7),
          itemBuilder: (context, index) {
            final day = _days[index];
            final isSelected = _selectedDayIndex == index;

            return InkWell(
              onTap: () {
                setState(() {
                  _selectedDayIndex = index;
                });
              },
              borderRadius: BorderRadius.circular(10),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: 50,
                padding: const EdgeInsets.symmetric(vertical: 4),
                decoration: BoxDecoration(
                  color: isSelected ? AppColors.primary : AppColors.background,
                  borderRadius: BorderRadius.circular(10),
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
                        fontSize: 9.5,
                        fontWeight: FontWeight.w500,
                        color: isSelected ? Colors.white70 : AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      (day['date'] ?? '').toString(),
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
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
          return _buildBookingsShimmer();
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
      padding: EdgeInsets.fromLTRB(isDesktop ? 20 : 16, 10, isDesktop ? 20 : 16, 24),
      itemCount: list.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final b = list[index];
        final String status = (b['status'] ?? 'Upcoming').toString();
        final bool isUpcoming = status == 'Upcoming';
        final bool isCancelled = status == 'Cancelled';
        final bool isTeleconsult = b['isTeleconsult'] == true;
        final String phoneText = (b['phone'] ?? 'Not provided').toString();
        final String dateText = (b['date'] ?? 'Today').toString();
        final String timeOnly = (b['timeOnly'] ?? b['time'] ?? '').toString();

        return Container(
          padding: const EdgeInsets.all(14),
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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top Row: Mode & Status Pills (Larger, No Token Number)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 5.5,
                    ),
                    decoration: BoxDecoration(
                      color: isTeleconsult
                          ? const Color(0xFFEFF6FF)
                          : AppColors.background,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: isTeleconsult
                            ? const Color(0xFFBFDBFE)
                            : AppColors.border,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isTeleconsult
                              ? Icons.videocam_rounded
                              : Icons.local_hospital_rounded,
                          size: 14,
                          color: isTeleconsult
                              ? AppColors.primary
                              : AppColors.textSecondary,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          (b['type'] ?? 'In-Clinic').toString(),
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: isTeleconsult
                                ? AppColors.primaryDark
                                : AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 5.5,
                    ),
                    decoration: BoxDecoration(
                      color: isCancelled
                          ? const Color(0xFFFEF2F2)
                          : (isUpcoming
                              ? const Color(0xFFECFDF5)
                              : const Color(0xFFF1F5F9)),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: isCancelled
                            ? const Color(0xFFFECACA)
                            : (isUpcoming
                                ? const Color(0xFFA7F3D0)
                                : const Color(0xFFE2E8F0)),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 6.5,
                          height: 6.5,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: isCancelled
                                ? const Color(0xFFDC2626)
                                : (isUpcoming
                                    ? const Color(0xFF10B981)
                                    : const Color(0xFF64748B)),
                          ),
                        ),
                        const SizedBox(width: 5),
                        Text(
                          status,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: isCancelled
                                ? const Color(0xFFDC2626)
                                : (isUpcoming
                                    ? const Color(0xFF047857)
                                    : const Color(0xFF475569)),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Patient Avatar & Info (No Age: Name -> Phone -> Max 2-line Reason)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Center(
                      child: Text(
                        (b['initials'] ?? 'P').toString(),
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primaryDark,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          (b['name'] ?? 'Patient').toString(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Row(
                          children: [
                            const Icon(
                              Icons.phone_outlined,
                              size: 12.5,
                              color: AppColors.textMuted,
                            ),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                phoneText,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          (b['case'] ?? 'Clinical Consultation').toString(),
                          style: const TextStyle(
                            fontSize: 12,
                            height: 1.35,
                            fontWeight: FontWeight.w400,
                            color: AppColors.textSecondary,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 11),

              // Dedicated Date & Time Line
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.calendar_today_rounded,
                      size: 13,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      dateText,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 8),
                      child: Text(
                        '•',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ),
                    const Icon(
                      Icons.access_time_rounded,
                      size: 13.5,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 5),
                    Flexible(
                      child: Text(
                        timeOnly,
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
              ),

              const SizedBox(height: 12),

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
  // PATIENT BRIEF SHEET (Clean Modal Detail Card)
  // =========================================================================
  void _showPatientBriefSheet(Map<String, dynamic> b) {
    final String status = (b['status'] ?? 'Upcoming').toString();
    final bool isUpcoming = status == 'Upcoming';
    final bool isCancelled = status == 'Cancelled';
    final bool isTeleconsult = b['isTeleconsult'] == true;
    final String initials = (b['initials'] ?? 'P').toString();
    final String name = (b['name'] ?? 'Patient').toString();
    final String age = (b['age'] ?? 'Adult').toString();
    final String phone = (b['phone'] ?? 'Not provided').toString();
    final String cnic = (b['cnic'] ?? 'Not provided').toString();
    final String fee = (b['fee'] ?? 'PKR 2,500').toString();
    final String payMethod = (b['paymentMethod'] ?? 'Cash on Visit').toString();
    final String payStatus = (b['paymentStatus'] ?? 'Pending').toString();
    final String dateText = (b['date'] ?? 'Today').toString();
    final String timeOnly = (b['timeOnly'] ?? b['time'] ?? '').toString();
    final String typeText = (b['type'] ?? 'In-Clinic').toString();
    final String tokenText = (b['token'] ?? 'Token #01').toString();
    final String reason =
        (b['case'] ?? 'Routine Clinical Consultation').toString();
    final String? cancelReason = b['cancelReason'] as String?;

    final Color statusBg = isCancelled
        ? const Color(0xFFFEF2F2)
        : (isUpcoming ? const Color(0xFFECFDF5) : const Color(0xFFF1F5F9));
    final Color statusFg = isCancelled
        ? const Color(0xFFDC2626)
        : (isUpcoming ? const Color(0xFF047857) : const Color(0xFF475569));

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final maxH = MediaQuery.of(ctx).size.height * 0.85;
        return Align(
          alignment: Alignment.bottomCenter,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: 560, maxHeight: maxH),
            child: Container(
              decoration: const BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
              ),
              child: SafeArea(
                top: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Drag Handle
                    Padding(
                      padding: const EdgeInsets.only(top: 10, bottom: 6),
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: AppColors.border,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),

                    Flexible(
                      child: SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Header: Avatar + Name + Token & Status
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  width: 48,
                                  height: 48,
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: [
                                        Color(0xFFE0F2FE),
                                        Color(0xFFBAE6FD),
                                      ],
                                    ),
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Center(
                                    child: Text(
                                      initials,
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.primaryDark,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        name,
                                        style: const TextStyle(
                                          fontSize: 17,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.textPrimary,
                                          letterSpacing: -0.2,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Wrap(
                                        spacing: 6,
                                        runSpacing: 6,
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 9,
                                              vertical: 3.5,
                                            ),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFFEFF6FF),
                                              borderRadius:
                                                  BorderRadius.circular(20),
                                            ),
                                            child: Text(
                                              tokenText,
                                              style: const TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w600,
                                                color: AppColors.primary,
                                              ),
                                            ),
                                          ),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 9,
                                              vertical: 3.5,
                                            ),
                                            decoration: BoxDecoration(
                                              color: statusBg,
                                              borderRadius:
                                                  BorderRadius.circular(20),
                                            ),
                                            child: Text(
                                              status,
                                              style: TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w600,
                                                color: statusFg,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  onPressed: () => Navigator.pop(ctx),
                                  icon: const Icon(
                                    Icons.close_rounded,
                                    size: 20,
                                    color: AppColors.textMuted,
                                  ),
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(
                                    minWidth: 32,
                                    minHeight: 32,
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 14),

                            // Schedule & Mode Strip
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF0F9FF),
                                borderRadius: BorderRadius.circular(14),
                                border:
                                    Border.all(color: const Color(0xFFBAE6FD)),
                              ),
                              child: Wrap(
                                spacing: 14,
                                runSpacing: 6,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.calendar_today_rounded,
                                        size: 13.5,
                                        color: AppColors.primary,
                                      ),
                                      const SizedBox(width: 5),
                                      Text(
                                        dateText,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                    ],
                                  ),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.access_time_rounded,
                                        size: 14,
                                        color: AppColors.primary,
                                      ),
                                      const SizedBox(width: 5),
                                      Text(
                                        timeOnly,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                    ],
                                  ),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        isTeleconsult
                                            ? Icons.videocam_rounded
                                            : Icons.local_hospital_rounded,
                                        size: 14,
                                        color: AppColors.primaryDark,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        typeText,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.primaryDark,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(height: 14),

                            // Patient Metadata Card
                            Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: AppColors.background,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: AppColors.border),
                              ),
                              child: Column(
                                children: [
                                  _buildDetailMetaRow(
                                    Icons.cake_outlined,
                                    'Age',
                                    age,
                                  ),
                                  const Divider(
                                    height: 16,
                                    color: AppColors.border,
                                  ),
                                  _buildDetailMetaRow(
                                    Icons.phone_outlined,
                                    'Contact',
                                    phone,
                                  ),
                                  const Divider(
                                    height: 16,
                                    color: AppColors.border,
                                  ),
                                  _buildDetailMetaRow(
                                    Icons.badge_outlined,
                                    'CNIC',
                                    cnic,
                                  ),
                                  const Divider(
                                    height: 16,
                                    color: AppColors.border,
                                  ),
                                  _buildDetailMetaRow(
                                    Icons.payments_outlined,
                                    'Payment',
                                    '$fee • $payMethod ($payStatus)',
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(height: 14),
                            const Text(
                              'VISIT REASON & CLINICAL NOTE',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.5,
                                color: AppColors.textMuted,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(13),
                              decoration: BoxDecoration(
                                color: AppColors.background,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: AppColors.border),
                              ),
                              child: Text(
                                reason,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  height: 1.45,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ),

                            if (isCancelled &&
                                cancelReason != null &&
                                cancelReason.isNotEmpty) ...[
                              const SizedBox(height: 12),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFEF2F2),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: const Color(0xFFFECACA),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.info_rounded,
                                      size: 16,
                                      color: Color(0xFFDC2626),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        cancelReason,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w500,
                                          color: Color(0xFFB91C1C),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),

                    // Bottom Action Bar
                    Container(
                      padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        border: Border(
                          top: BorderSide(
                            color: AppColors.border.withValues(alpha: 0.7),
                          ),
                        ),
                      ),
                      child: Row(
                        children: [
                          if (isUpcoming) ...[
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () {
                                  Navigator.pop(ctx);
                                  _showCancelBookingDialog(b);
                                },
                                icon:
                                    const Icon(Icons.close_rounded, size: 16),
                                label: const Text('Cancel'),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: const Color(0xFFDC2626),
                                  side: const BorderSide(
                                    color: Color(0xFFFCA5A5),
                                  ),
                                  minimumSize: const Size(0, 44),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  textStyle: const TextStyle(
                                    fontSize: 12.5,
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
                                      patientName: name,
                                      patientAgeGender:
                                          (b['ageGender'] ?? 'Adult')
                                              .toString(),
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
                                size: 17,
                              ),
                              label: const Text('Open Clinical Chart'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                foregroundColor: Colors.white,
                                minimumSize: const Size(0, 44),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                elevation: 0,
                                textStyle: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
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

  Widget _buildBookingsShimmer() {
    final isDesktop = MediaQuery.of(context).size.width >= 700;
    return ListView.separated(
      padding: EdgeInsets.fromLTRB(isDesktop ? 20 : 16, 10, isDesktop ? 20 : 16, 24),
      itemCount: 3,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (_, __) => Container(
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
                ShimmerBox(width: 96, height: 26, borderRadius: 20),
                ShimmerBox(width: 82, height: 26, borderRadius: 20),
              ],
            ),
            SizedBox(height: 12),
            Row(
              children: [
                ShimmerBox(width: 44, height: 44, borderRadius: 12),
                SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ShimmerBox(width: 135, height: 14, borderRadius: 6),
                      SizedBox(height: 6),
                      ShimmerBox(width: 110, height: 11, borderRadius: 5),
                      SizedBox(height: 6),
                      ShimmerBox(width: 190, height: 11, borderRadius: 5),
                    ],
                  ),
                ),
              ],
            ),
            SizedBox(height: 12),
            ShimmerBox(width: double.infinity, height: 32, borderRadius: 10),
          ],
        ),
      ),
    );
  }
}
