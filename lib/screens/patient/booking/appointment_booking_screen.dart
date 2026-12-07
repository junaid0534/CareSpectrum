import 'package:flutter/material.dart';
import '../../../core/app_colors.dart';
import '../../../core/supabase_service.dart';
import '../../../models/doctor.dart';
import '../../../models/doctor_schedule.dart';
import 'booking_details_screen.dart';

class AppointmentBookingScreen extends StatefulWidget {
  final Doctor doctor;
  final String initialMode;
  final DateTime? initialDate;
  final String? initialSlot;

  const AppointmentBookingScreen({
    super.key,
    required this.doctor,
    this.initialMode = 'Teleconsultation',
    this.initialDate,
    this.initialSlot,
  });

  @override
  State<AppointmentBookingScreen> createState() =>
      _AppointmentBookingScreenState();
}

class _AppointmentBookingScreenState extends State<AppointmentBookingScreen> {
  late String _consultMode;
  late DateTime _selectedDate;
  String _selectedSlot = '';
  Set<String> _bookedSlots = {};
  bool _isLoadingSlots = false;
  late DoctorScheduleConfig _scheduleConfig;

  // Next 14 days generated dynamically
  late final List<DateTime> _daysList;

  DoctorModeSchedule get _activeModeSchedule =>
      _scheduleConfig.forMode(_consultMode);

  String get _effectiveFeeText {
    if (widget.doctor.scheduleConfig == null &&
        !SupabaseService.instance.isUuid(widget.doctor.id)) {
      return widget.doctor.fee;
    }
    final fee = _scheduleConfig.feeForMode(_consultMode);
    return fee > 0 ? Doctor.formatFeePkr(fee) : widget.doctor.fee;
  }

  int _parseDoctorDefaultFee() {
    final digits = widget.doctor.fee.replaceAll(RegExp(r'[^0-9]'), '');
    return int.tryParse(digits) ?? 2500;
  }

  @override
  void initState() {
    super.initState();
    _consultMode = widget.initialMode;
    _scheduleConfig = widget.doctor.scheduleConfig ??
        DoctorScheduleConfig.defaults(defaultFee: _parseDoctorDefaultFee());
    final now = DateTime.now();
    _daysList = List.generate(14, (i) => now.add(Duration(days: i)));
    if (widget.initialDate != null) {
      _selectedDate = _daysList.firstWhere(
        (d) =>
            d.year == widget.initialDate!.year &&
            d.month == widget.initialDate!.month &&
            d.day == widget.initialDate!.day,
        orElse: () => _daysList.first,
      );
    } else {
      _selectedDate = _daysList.firstWhere(
        (d) => _activeModeSchedule.isWorkingDay(d),
        orElse: () => _daysList.first,
      );
    }
    final initialPref = widget.initialSlot;
    final visible = _visibleSessionsFor(_selectedDate).values.expand((s) => s);
    if (initialPref != null && visible.contains(initialPref)) {
      _selectedSlot = initialPref;
    } else {
      _selectedSlot = _firstAvailableSlotFor(_selectedDate, _bookedSlots);
    }
    _loadBookedSlotsForDate(_selectedDate, refreshSchedule: true);
  }

  Map<String, List<String>> _visibleSessionsFor(DateTime date) {
    return _activeModeSchedule.visibleGroupedOpenSlots(date);
  }

  String _firstAvailableSlotFor(DateTime date, Set<String> booked) {
    final sessions = _visibleSessionsFor(date);
    for (final slots in sessions.values) {
      for (final t in slots) {
        if (!booked.contains(t)) {
          return t;
        }
      }
    }
    return '';
  }

  Future<void> _loadBookedSlotsForDate(
    DateTime date, {
    bool refreshSchedule = false,
  }) async {
    if (!SupabaseService.instance.isReady ||
        !SupabaseService.instance.isUuid(widget.doctor.id)) {
      return;
    }
    setState(() => _isLoadingSlots = true);
    try {
      final scheduleFuture = refreshSchedule
          ? SupabaseService.instance.fetchDoctorScheduleConfig(
              widget.doctor.id,
              fallbackFee: _parseDoctorDefaultFee(),
            )
          : Future<DoctorScheduleConfig?>.value(null);
      final bookedFuture = SupabaseService.instance.fetchBookedSlots(
        doctorId: widget.doctor.id,
        date: date,
      );

      final remoteSchedule = await scheduleFuture;
      final booked = await bookedFuture;
      if (!mounted) return;
      setState(() {
        if (remoteSchedule != null) {
          _scheduleConfig = remoteSchedule;
        }
        _bookedSlots = booked;
        final visibleAll = _visibleSessionsFor(date).values.expand((s) => s);
        final currentValid = visibleAll.contains(_selectedSlot) &&
            !_bookedSlots.contains(_selectedSlot);
        if (!currentValid) {
          _selectedSlot = _firstAvailableSlotFor(date, _bookedSlots);
        }
      });
    } catch (_) {
      // Keep current slots selectable if transient network check fails
    } finally {
      if (mounted) {
        setState(() => _isLoadingSlots = false);
      }
    }
  }

  String _getWeekdayName(DateTime date) {
    final now = DateTime.now();
    if (date.year == now.year && date.month == now.month && date.day == now.day) {
      return 'Today';
    }
    final tomorrow = now.add(const Duration(days: 1));
    if (date.year == tomorrow.year &&
        date.month == tomorrow.month &&
        date.day == tomorrow.day) {
      return 'Tomorrow';
    }
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return days[date.weekday - 1];
  }

  String _getMonthAbbr(int month) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec'
    ];
    return months[month - 1];
  }

  String _getMonthFullName(int month) {
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December'
    ];
    return months[month - 1];
  }

  void _navigateToBookingDetails() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BookingDetailsScreen(
          doctor: widget.doctor.copyWith(fee: _effectiveFeeText),
          consultMode: _consultMode,
          selectedDate: _selectedDate,
          selectedSlot: _selectedSlot,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      // ==========================================
      // COMPACT ROUNDED APPBAR HEADER
      // ==========================================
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
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(
                      Icons.arrow_back_ios_new_rounded,
                      size: 18,
                      color: AppColors.textPrimary,
                    ),
                    onPressed: () => Navigator.pop(context),
                  ),
                  const Expanded(
                    child: Center(
                      child: Text(
                        'Select Date & Time',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 48), // Balance leading back button
                ],
              ),
            ),
          ),
        ),
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ==========================================
            // 1. DOCTOR CARD (Name, Spec & Fee on Right - No Subtexts)
            // ==========================================
            _buildDoctorHeaderCard(),
            const SizedBox(height: 16),

            // ==========================================
            // 2. CONSULTATION MODE TOGGLE
            // ==========================================
            _buildConsultationModeToggle(),
            const SizedBox(height: 18),

            // ==========================================
            // 3. HORIZONTAL DATE SELECTOR
            // ==========================================
            _buildDateSelector(),
            const SizedBox(height: 20),

            // ==========================================
            // 4. TIME SLOTS (4 in 1 Row)
            // ==========================================
            _buildSlotsSection(),
            const SizedBox(height: 24),

            // ==========================================
            // 5. CONTINUE BUTTON IN FLOW (No fixed footer)
            // ==========================================
            _buildContinueButton(),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // 1. DOCTOR CARD (Name + Spec only, Fee on Right)
  // ==========================================
  Widget _buildDoctorHeaderCard() {
    final doc = widget.doctor;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          // Doctor Image with Verified Badge
          Stack(
            clipBehavior: Clip.none,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.network(
                  doc.imageUrl,
                  width: 46,
                  height: 46,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    width: 46,
                    height: 46,
                    color: AppColors.primaryLight,
                    child: const Icon(Icons.person, color: AppColors.primary),
                  ),
                ),
              ),
              Positioned(
                bottom: -2,
                right: -2,
                child: Container(
                  padding: const EdgeInsets.all(2),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.verified_rounded,
                    color: AppColors.primary,
                    size: 14,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(width: 12),

          // Name and Specialty only (no small texts)
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  doc.name,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 3),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    doc.specialty,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: AppColors.primaryDark,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),

          // Right: Fee Badge (Replacing Rating)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
            ),
            child: Text(
              _effectiveFeeText,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: AppColors.primaryDark,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // 2. CONSULTATION MODE TOGGLE
  // ==========================================
  Widget _buildConsultationModeToggle() {
    final modes = [
      {
        'label': 'Teleconsultation',
        'icon': Icons.videocam_rounded,
      },
      {
        'label': 'Hospital Visit',
        'icon': Icons.local_hospital_rounded,
      },
    ];

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.border.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: modes.map((m) {
          final isSelected = _consultMode == m['label'];
          return Expanded(
            child: InkWell(
              onTap: () {
                setState(() {
                  _consultMode = m['label'] as String;
                  _selectedSlot =
                      _firstAvailableSlotFor(_selectedDate, _bookedSlots);
                });
              },
              borderRadius: BorderRadius.circular(10),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  color: isSelected ? AppColors.surface : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.05),
                            blurRadius: 4,
                            offset: const Offset(0, 2),
                          ),
                        ]
                      : null,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      m['icon'] as IconData,
                      size: 16,
                      color: isSelected
                          ? AppColors.primary
                          : AppColors.textSecondary,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      m['label'] as String,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight:
                            isSelected ? FontWeight.w600 : FontWeight.w400,
                        color: isSelected
                            ? AppColors.textPrimary
                            : AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  // ==========================================
  // 3. HORIZONTAL DATE SELECTOR
  // ==========================================
  Widget _buildDateSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Select Date',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            Row(
              children: [
                const Icon(Icons.calendar_month_rounded,
                    size: 14, color: AppColors.primary),
                const SizedBox(width: 4),
                Text(
                  '${_getMonthFullName(_selectedDate.month)} ${_selectedDate.year}',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 76,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: _daysList.length,
            itemBuilder: (context, index) {
              final date = _daysList[index];
              final isSelected = date.year == _selectedDate.year &&
                  date.month == _selectedDate.month &&
                  date.day == _selectedDate.day;

              return InkWell(
                onTap: () {
                  setState(() {
                    _selectedDate = date;
                    _bookedSlots = {};
                    _selectedSlot = _firstAvailableSlotFor(date, _bookedSlots);
                  });
                  _loadBookedSlotsForDate(date);
                },
                borderRadius: BorderRadius.circular(14),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 56,
                  margin: const EdgeInsets.only(right: 8),
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: isSelected ? AppColors.primary : AppColors.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isSelected ? AppColors.primary : AppColors.border,
                      width: 1.2,
                    ),
                    boxShadow: isSelected
                        ? [
                            BoxShadow(
                              color: AppColors.primary.withValues(alpha: 0.28),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ]
                        : null,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        _getWeekdayName(date),
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight:
                              isSelected ? FontWeight.w600 : FontWeight.w400,
                          color: isSelected
                              ? Colors.white.withValues(alpha: 0.9)
                              : AppColors.textMuted,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${date.day}',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: isSelected ? Colors.white : AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        _getMonthAbbr(date.month),
                        style: TextStyle(
                          fontSize: 9.5,
                          color: isSelected
                              ? Colors.white.withValues(alpha: 0.8)
                              : AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  // ==========================================
  // 4. TIME SLOTS (4 in 1 Row)
  // ==========================================
  Widget _buildSlotsSection() {
    final isWorkingDay = _activeModeSchedule.isWorkingDay(_selectedDate);
    final visibleSessions = _visibleSessionsFor(_selectedDate).entries.toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Select Time Slot',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            if (_isLoadingSlots)
              const SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            else
              Text(
                '${_activeModeSchedule.slotDuration} min per slot',
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textMuted,
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),

        if (visibleSessions.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.schedule_rounded,
                  size: 18,
                  color: AppColors.textMuted,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    isWorkingDay
                        ? 'All slots for this date have passed. Please choose another date.'
                        : 'Doctor is not scheduled for $_consultMode on this day. Please pick another working day.',
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          )
        else
          // Session slots with 4 in 1 row grid
          ...visibleSessions.map((entry) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.key,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),

                // 4 IN 1 ROW GRID
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 4,
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 8,
                    childAspectRatio: 2.1,
                  ),
                  itemCount: entry.value.length,
                  itemBuilder: (context, idx) {
                    final String time = entry.value[idx];
                    final bool isAvailable = !_bookedSlots.contains(time);
                    final isSelected = _selectedSlot == time && isAvailable;

                    return InkWell(
                      onTap: isAvailable
                          ? () => setState(() => _selectedSlot = time)
                          : null,
                      borderRadius: BorderRadius.circular(10),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppColors.primary
                              : (isAvailable
                                  ? AppColors.surface
                                  : AppColors.border.withValues(alpha: 0.3)),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: isSelected
                                ? AppColors.primary
                                : (isAvailable
                                    ? AppColors.border
                                    : Colors.transparent),
                            width: 1.2,
                          ),
                        ),
                        child: Center(
                          child: Text(
                            time,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight:
                                  isSelected ? FontWeight.w600 : FontWeight.w500,
                              color: isSelected
                                  ? Colors.white
                                  : (isAvailable
                                      ? AppColors.textPrimary
                                      : AppColors.textMuted),
                              decoration:
                                  isAvailable ? null : TextDecoration.lineThrough,
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  // ==========================================
  // 5. CONTINUE BUTTON IN FLOW (No fixed footer)
  // ==========================================
  Widget _buildContinueButton() {
    final dateStr =
        '${_getWeekdayName(_selectedDate)}, ${_selectedDate.day} ${_getMonthAbbr(_selectedDate.month)}';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Selected Slot',
                      style: TextStyle(fontSize: 11, color: AppColors.textMuted),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _selectedSlot.isEmpty
                          ? '$dateStr • No slots open'
                          : '$dateStr • $_selectedSlot',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Text(
                    'Fee',
                    style: TextStyle(fontSize: 11, color: AppColors.textMuted),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _effectiveFeeText,
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton.icon(
              onPressed:
                  _selectedSlot.isEmpty ? null : _navigateToBookingDetails,
              icon: const Icon(Icons.arrow_forward_rounded, size: 18),
              label: const Text(
                'Continue to Patient Details',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                elevation: 0,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
