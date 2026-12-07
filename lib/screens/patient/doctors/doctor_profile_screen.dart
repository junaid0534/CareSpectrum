import 'package:flutter/material.dart';
import '../../../core/app_colors.dart';
import '../../../core/supabase_service.dart';
import '../../../models/appointment.dart';
import '../../../models/doctor.dart';
import '../../../models/doctor_schedule.dart';
import '../booking/appointment_booking_screen.dart';

class DoctorProfileScreen extends StatefulWidget {
  final Doctor doctor;

  const DoctorProfileScreen({
    super.key,
    required this.doctor,
  });

  @override
  State<DoctorProfileScreen> createState() => _DoctorProfileScreenState();
}

class _DoctorProfileScreenState extends State<DoctorProfileScreen> {
  bool _isFavorite = true;
  int _selectedDayIndex = 0;
  int _selectedSlotIndex = 0;
  String _selectedConsultType = 'Teleconsultation';

  late DoctorScheduleConfig _scheduleConfig;
  late final List<DateTime> _daysList;
  Set<String> _bookedSlots = {};
  bool _isLoadingSlots = false;

  List<Map<String, dynamic>> _remoteReviews = [];
  bool _hasLoadedReviews = false;
  bool _isLoadingReviews = false;

  DoctorModeSchedule get _activeModeSchedule =>
      _scheduleConfig.forMode(_selectedConsultType);

  String _feeForMode(String mode) {
    if (widget.doctor.scheduleConfig == null &&
        !SupabaseService.instance.isUuid(widget.doctor.id)) {
      return widget.doctor.fee;
    }
    final fee = _scheduleConfig.feeForMode(mode);
    return fee > 0 ? Doctor.formatFeePkr(fee) : widget.doctor.fee;
  }

  int _parseDefaultFee() {
    final digits = widget.doctor.fee.replaceAll(RegExp(r'[^0-9]'), '');
    return int.tryParse(digits) ?? 2500;
  }

  @override
  void initState() {
    super.initState();
    _scheduleConfig = widget.doctor.scheduleConfig ??
        DoctorScheduleConfig.defaults(defaultFee: _parseDefaultFee());
    final now = DateTime.now();
    _daysList = List.generate(7, (i) => now.add(Duration(days: i)));
    _loadLiveProfileData();
  }

  Future<void> _loadLiveProfileData() async {
    final docId = widget.doctor.id;
    if (!SupabaseService.instance.isReady ||
        !SupabaseService.instance.isUuid(docId)) {
      return;
    }
    setState(() {
      _isLoadingSlots = true;
      _isLoadingReviews = true;
    });
    try {
      final results = await Future.wait([
        SupabaseService.instance.fetchDoctorScheduleConfig(
          docId,
          fallbackFee: _parseDefaultFee(),
        ),
        SupabaseService.instance.fetchBookedSlots(
          doctorId: docId,
          date: _daysList[_selectedDayIndex],
        ),
        SupabaseService.instance.fetchDoctorReviews(docId),
      ]);
      if (!mounted) return;
      final remoteSchedule = results[0] as DoctorScheduleConfig?;
      final booked = results[1] as Set<String>;
      final reviews = results[2] as List<Map<String, dynamic>>;

      setState(() {
        if (remoteSchedule != null) {
          _scheduleConfig = remoteSchedule;
        }
        _bookedSlots = booked;
        _remoteReviews = reviews;
        _hasLoadedReviews = true;
        _selectedSlotIndex = 0;
      });
    } catch (_) {
      if (mounted) {
        setState(() => _hasLoadedReviews = true);
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingSlots = false;
          _isLoadingReviews = false;
        });
      }
    }
  }

  Future<void> _loadBookedSlotsForDay(int dayIndex) async {
    setState(() {
      _selectedDayIndex = dayIndex;
      _selectedSlotIndex = 0;
      _bookedSlots = {};
    });
    final docId = widget.doctor.id;
    if (!SupabaseService.instance.isReady ||
        !SupabaseService.instance.isUuid(docId)) {
      return;
    }
    setState(() => _isLoadingSlots = true);
    try {
      final booked = await SupabaseService.instance.fetchBookedSlots(
        doctorId: docId,
        date: _daysList[dayIndex],
      );
      if (!mounted) return;
      setState(() => _bookedSlots = booked);
    } catch (_) {
      // ignore transient error
    } finally {
      if (mounted) setState(() => _isLoadingSlots = false);
    }
  }

  List<String> _openSlotsForSelectedDay() {
    final grouped =
        _activeModeSchedule.visibleGroupedOpenSlots(_daysList[_selectedDayIndex]);
    return grouped.values
        .expand((s) => s)
        .where((t) => !_bookedSlots.contains(t))
        .toList();
  }

  // Areas of expertise according to specialty
  List<String> _getExpertiseList(String specialty) {
    if (specialty.toLowerCase().contains('cardio')) {
      return [
        'Coronary Artery Bypass',
        'Heart Valve Repair',
        'Cardiac Catheterization',
        'Pre-Op Cardiac Triage',
        'Post-Surgical Rehab',
      ];
    } else if (specialty.toLowerCase().contains('neuro')) {
      return [
        'Cranial Microsurgery',
        'Spinal Cord Decompression',
        'Cerebrovascular Care',
        'Neuro-Endoscopy',
        'Post-Op Neuro Tracking',
      ];
    } else if (specialty.toLowerCase().contains('ortho')) {
      return [
        'Joint Replacement',
        'Arthroscopic Surgery',
        'Spine Alignment',
        'Fracture Reconstruction',
        'Sports Injury Trauma',
      ];
    } else if (specialty.toLowerCase().contains('pediatric')) {
      return [
        'Pediatric Surgery',
        'Neonatal Critical Care',
        'Congenital Anomalies',
        'Child Nutrition & Growth',
        'Post-Op Pediatric Monitoring',
      ];
    } else {
      return [
        'Laparoscopic Procedures',
        'Abdominal Surgery',
        'Pre-Operative Assessment',
        'Tele-Surgical Advisory',
        'Emergency Surgical Triage',
      ];
    }
  }

  // Patient reviews for this doctor
  List<Map<String, dynamic>> _getReviews(Doctor doc) {
    if (SupabaseService.instance.isUuid(doc.id)) {
      if (_hasLoadedReviews) {
        return _remoteReviews.map((r) {
          final ts = r['review_date']?.toString();
          final parsed = ts != null ? DateTime.tryParse(ts) : null;
          return {
            'patient': (r['patient_name'] as String? ?? 'Verified Patient').trim(),
            'rating': (r['patient_rating'] as num?)?.toDouble() ?? 5.0,
            'date': parsed != null ? Appointment.formatDisplayDate(parsed) : 'Recent',
            'comment': (r['patient_review'] as String? ?? '').trim(),
          };
        }).toList();
      }
      return const [];
    }

    return [
      {
        'patient': 'Muhammad Bilal',
        'rating': 5.0,
        'date': 'Yesterday',
        'comment':
            '${doc.name} explained the pre-surgery procedure with great detail and empathy. Highly recommended!',
      },
      {
        'patient': 'Zainab Fatima',
        'rating': 5.0,
        'date': '3 days ago',
        'comment':
            'Excellent teleconsultation experience. Dr. joined promptly on video and gave very clear prescriptions.',
      },
      {
        'patient': 'Hamza Tariq',
        'rating': 4.8,
        'date': '1 week ago',
        'comment':
            'Very knowledgeable surgeon. Answered all post-operative recovery questions patiently.',
      },
    ];
  }

  double _effectiveRating(Doctor doc, List<Map<String, dynamic>> reviews) {
    if (SupabaseService.instance.isUuid(doc.id) && reviews.isNotEmpty) {
      final sum = reviews.fold<double>(
        0,
        (acc, r) => acc + ((r['rating'] as num?)?.toDouble() ?? 5.0),
      );
      return double.parse((sum / reviews.length).toStringAsFixed(1));
    }
    return doc.rating;
  }

  int _effectiveReviewsCount(Doctor doc, List<Map<String, dynamic>> reviews) {
    if (SupabaseService.instance.isUuid(doc.id) && _hasLoadedReviews) {
      return reviews.length;
    }
    return doc.reviews;
  }



  @override
  Widget build(BuildContext context) {
    final doc = widget.doctor;
    final expertise = _getExpertiseList(doc.specialty);
    final reviews = _getReviews(doc);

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
                        'Doctor Profile',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    icon: Icon(
                      _isFavorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                      color: _isFavorite ? const Color(0xFFEF4444) : AppColors.textSecondary,
                      size: 21,
                    ),
                    onPressed: () {
                      setState(() => _isFavorite = !_isFavorite);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            _isFavorite
                                ? '${doc.name} added to your favorites.'
                                : '${doc.name} removed from your favorites.',
                          ),
                          duration: const Duration(seconds: 2),
                          behavior: SnackBarBehavior.floating,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ==========================================
            // 1. DOCTOR MAIN HEADER CARD
            // ==========================================
            _buildMainInfoCard(doc),
            const SizedBox(height: 16),

            // ==========================================
            // 2. 4 METRICS TILES (Experience, Fee, Rating, Patients)
            // ==========================================
            _buildMetricsGrid(
              doc,
              rating: _effectiveRating(doc, reviews),
              reviewsCount: _effectiveReviewsCount(doc, reviews),
            ),
            const SizedBox(height: 20),

            // ==========================================
            // 3. CONSULTATION TYPE SELECTION (Centered Icons, Fee, Auto-Navigate)
            // ==========================================
            _buildConsultationTypeSelector(doc),
            const SizedBox(height: 20),

            // ==========================================
            // 4. BIOGRAPHY & ABOUT SECTION
            // ==========================================
            _buildAboutSection(doc),
            const SizedBox(height: 20),

            // ==========================================
            // 5. AREAS OF EXPERTISE (Lighter w500 Fonts)
            // ==========================================
            _buildExpertiseSection(expertise),
            const SizedBox(height: 20),

            // ==========================================
            // 6. CERTIFICATION BADGE (PMDC / CPSP)
            // ==========================================
            _buildCertificationBadge(),
            const SizedBox(height: 20),

            // ==========================================
            // 7. UPCOMING AVAILABILITY & SLOTS
            // ==========================================
            _buildScheduleSection(),
            const SizedBox(height: 20),

            // ==========================================
            // 8. PATIENT REVIEWS & RATINGS
            // ==========================================
            _buildReviewsSection(reviews, doc),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // 1. DOCTOR MAIN HEADER CARD
  // ==========================================
  Widget _buildMainInfoCard(Doctor doc) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Doctor Image with Verified Badge
          Stack(
            clipBehavior: Clip.none,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: Image.network(
                  doc.imageUrl,
                  width: 86,
                  height: 86,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    width: 86,
                    height: 86,
                    color: AppColors.primaryLight,
                    child: const Icon(
                      Icons.person,
                      size: 40,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ),
              Positioned(
                bottom: -4,
                right: -4,
                child: Container(
                  padding: const EdgeInsets.all(3),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.verified_rounded,
                    color: AppColors.primary,
                    size: 20,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(width: 14),

          // Doctor Text Meta
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  doc.name,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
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
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(
                      Icons.apartment_rounded,
                      size: 14,
                      color: AppColors.textMuted,
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        doc.hospital,
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppColors.textSecondary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                const Row(
                  children: [
                    Icon(
                      Icons.location_on_outlined,
                      size: 14,
                      color: AppColors.textMuted,
                    ),
                    SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        'Clinic Suite 4B · Tele & In-Person',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // 2. 4 METRICS TILES
  // ==========================================
  Widget _buildMetricsGrid(
    Doctor doc, {
    required double rating,
    required int reviewsCount,
  }) {
    return Row(
      children: [
        _buildMetricItem(
          icon: Icons.work_outline_rounded,
          value: doc.experience,
          label: 'Experience',
          color: const Color(0xFF0284C7),
          bg: const Color(0xFFEFF6FF),
        ),
        const SizedBox(width: 8),
        _buildMetricItem(
          icon: Icons.payments_outlined,
          value: _feeForMode(_selectedConsultType),
          label: 'Consult Fee',
          color: const Color(0xFF10B981),
          bg: const Color(0xFFECFDF5),
        ),
        const SizedBox(width: 8),
        _buildMetricItem(
          icon: Icons.star_rounded,
          value: rating.toString(),
          label: 'Rating',
          color: const Color(0xFFF59E0B),
          bg: const Color(0xFFFFFBEB),
        ),
        const SizedBox(width: 8),
        _buildMetricItem(
          icon: Icons.people_outline_rounded,
          value: '$reviewsCount+',
          label: 'Reviews',
          color: const Color(0xFF8B5CF6),
          bg: const Color(0xFFF5F3FF),
        ),
      ],
    );
  }

  Widget _buildMetricItem({
    required IconData icon,
    required String value,
    required String label,
    required Color color,
    required Color bg,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: bg,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 16),
            ),
            const SizedBox(height: 6),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            const SizedBox(height: 1),
            Text(
              label,
              style: const TextStyle(
                fontSize: 10,
                color: AppColors.textMuted,
              ),
              maxLines: 1,
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // 3. CONSULTATION TYPE SELECTOR (Centered Icons, Fee, Auto-Navigate)
  // ==========================================
  Widget _buildConsultationTypeSelector(Doctor doc) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Select Consultation Mode to Book',
          style: TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            // Teleconsultation (Video Call Icon)
            Expanded(
              child: _buildConsultModeTile(
                title: 'Teleconsultation',
                fee: _feeForMode('Teleconsultation'),
                icon: Icons.videocam_rounded,
                type: 'Teleconsultation',
                iconColor: const Color(0xFF0284C7),
                iconBg: const Color(0xFFEFF6FF),
              ),
            ),
            const SizedBox(width: 10),
            // Hospital Visit (Hospital Icon)
            Expanded(
              child: _buildConsultModeTile(
                title: 'Hospital Visit',
                fee: _feeForMode('Hospital Visit'),
                icon: Icons.local_hospital_rounded,
                type: 'Hospital Visit',
                iconColor: const Color(0xFF10B981),
                iconBg: const Color(0xFFECFDF5),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildConsultModeTile({
    required String title,
    required String fee,
    required IconData icon,
    required String type,
    required Color iconColor,
    required Color iconBg,
  }) {
    final isSelected = _selectedConsultType == type;
    return InkWell(
      onTap: () {
        setState(() => _selectedConsultType = type);
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => AppointmentBookingScreen(
              doctor: widget.doctor.copyWith(
                scheduleConfig: _scheduleConfig,
              ),
              initialMode: type,
            ),
          ),
        );
      },
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primaryLight : AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.border,
            width: isSelected ? 1.4 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.02),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Centered icon container (compact)
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: iconBg,
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Icon(
                  icon,
                  size: 18,
                  color: iconColor,
                ),
              ),
            ),
            const SizedBox(height: 6),

            // Centered Title
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: isSelected ? AppColors.primaryDark : AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),

            // Centered Fee Pill
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: isSelected ? Colors.white : AppColors.background,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                fee,
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // 4. BIOGRAPHY & ABOUT SECTION
  // ==========================================
  Widget _buildAboutSection(Doctor doc) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'About Doctor',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: Text(
            '${doc.name} is a senior consultant in ${doc.specialty} with over ${doc.experience} of dedicated clinical practice. Attached with ${doc.hospital}, they specialize in patient-centric surgical triage, pre-operative evaluations, and advanced laparoscopic & clinical procedures. Providing secure encrypted teleconsultations and priority hospital appointments.',
            style: const TextStyle(
              fontSize: 12.5,
              color: AppColors.textSecondary,
              height: 1.5,
            ),
          ),
        ),
      ],
    );
  }

  // ==========================================
  // 5. AREAS OF EXPERTISE (Lighter w500 Fonts)
  // ==========================================
  Widget _buildExpertiseSection(List<String> expertise) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Clinical Specializations',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: expertise.map((item) {
            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.check_circle_outline_rounded,
                    size: 14,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    item,
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500, // Balanced, not overly bold
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  // ==========================================
  // 6. CERTIFICATION BADGE
  // ==========================================
  Widget _buildCertificationBadge() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFEFF6FF),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFBFDBFE)),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.military_tech_rounded,
              color: AppColors.primary,
              size: 24,
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'PMDC & CPSP Certified Specialist',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'Licensed medical registration verified for CareSpectrum.',
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const Icon(
            Icons.verified_user_rounded,
            color: AppColors.primary,
            size: 20,
          ),
        ],
      ),
    );
  }

  // ==========================================
  // 7. UPCOMING AVAILABILITY & SLOTS
  // ==========================================
  Widget _buildScheduleSection() {
    final openSlots = _openSlotsForSelectedDay();
    final selectedDay = _daysList[_selectedDayIndex];
    final isWorking = _activeModeSchedule.isWorkingDay(selectedDay);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Select Schedule Slot',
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
              ),
          ],
        ),
        const SizedBox(height: 10),

        // Day Chips
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          child: Row(
            children: List.generate(_daysList.length, (idx) {
              final d = _daysList[idx];
              final isSel = _selectedDayIndex == idx;
              final label = idx <= 1
                  ? Appointment.formatDisplayDate(d).split(',').first
                  : Appointment.formatDisplayDate(d);
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(label),
                  selected: isSel,
                  selectedColor: AppColors.primary,
                  backgroundColor: AppColors.surface,
                  labelStyle: TextStyle(
                    fontSize: 12,
                    fontWeight: isSel ? FontWeight.w600 : FontWeight.w400,
                    color: isSel ? Colors.white : AppColors.textSecondary,
                  ),
                  side: BorderSide(
                    color: isSel ? AppColors.primary : AppColors.border,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  onSelected: (_) => _loadBookedSlotsForDay(idx),
                ),
              );
            }),
          ),
        ),
        const SizedBox(height: 10),

        // Time Chips
        if (openSlots.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: Text(
              isWorking
                  ? 'No open slots remaining for this date.'
                  : 'Doctor is off on this day for $_selectedConsultType.',
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
          )
        else
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: List.generate(openSlots.length, (idx) {
              final slotTime = openSlots[idx];
              final isSel = _selectedSlotIndex == idx;
              return InkWell(
                onTap: () {
                  setState(() => _selectedSlotIndex = idx);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => AppointmentBookingScreen(
                        doctor: widget.doctor.copyWith(
                          scheduleConfig: _scheduleConfig,
                        ),
                        initialMode: _selectedConsultType,
                        initialDate: selectedDay,
                        initialSlot: slotTime,
                      ),
                    ),
                  );
                },
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: isSel ? AppColors.primaryLight : AppColors.surface,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: isSel ? AppColors.primary : AppColors.border,
                      width: isSel ? 1.5 : 1,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.access_time_rounded,
                        size: 13,
                        color: isSel ? AppColors.primaryDark : AppColors.textMuted,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        slotTime,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: isSel ? FontWeight.w600 : FontWeight.w400,
                          color: isSel ? AppColors.primaryDark : AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
      ],
    );
  }

  // ==========================================
  // 8. PATIENT REVIEWS & RATINGS
  // ==========================================
  Widget _buildReviewsSection(List<Map<String, dynamic>> reviews, Doctor doc) {
    final avgRating = _effectiveRating(doc, reviews);
    final count = _effectiveReviewsCount(doc, reviews);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Patient Reviews',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            Row(
              children: [
                const Icon(Icons.star_rounded, color: Color(0xFFF59E0B), size: 16),
                const SizedBox(width: 3),
                Text(
                  '$avgRating ($count reviews)',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 8),

        // Anti-Fake Review Verification Banner
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            color: const Color(0xFFECFDF5),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFFA7F3D0)),
          ),
          child: const Row(
            children: [
              Icon(Icons.verified_user_rounded, size: 14, color: Color(0xFF059669)),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Anti-Fraud Verification: Reviews are restricted to patients with a completed booking.',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF047857),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        if (_isLoadingReviews)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (reviews.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            child: const Text(
              'No verified patient reviews yet.',
              style: TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
          )
        else
          Column(
          children: reviews.map((r) {
            final starCount = ((r['rating'] as num?)?.toDouble() ?? 5.0).round();
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            Flexible(
                              child: Text(
                                r['patient'] as String,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimary,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                              decoration: BoxDecoration(
                                color: const Color(0xFFECFDF5),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.check, size: 10, color: Color(0xFF10B981)),
                                  SizedBox(width: 2),
                                  Text(
                                    'Verified',
                                    style: TextStyle(
                                      fontSize: 8.5,
                                      fontWeight: FontWeight.w500,
                                      color: Color(0xFF047857),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        r['date'] as String,
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: List.generate(5, (starIdx) {
                      return Icon(
                        starIdx < starCount
                            ? Icons.star_rounded
                            : Icons.star_border_rounded,
                        size: 14,
                        color: const Color(0xFFF59E0B),
                      );
                    }),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    r['comment'] as String,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppColors.textSecondary,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}
