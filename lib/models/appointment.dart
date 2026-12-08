import 'doctor.dart';

class Appointment {
  final String id;
  final String? patientId;
  final String? doctorId;
  final String doctorName;
  final String specialty;
  final String hospital;
  final String date;
  final DateTime? rawDate;
  final String time;
  final String status; // 'Upcoming', 'Completed', 'Cancelled'
  final String type; // 'Teleconsult', 'In-Person', 'Surgical'
  final String fee;
  final String? doctorImageUrl;
  final String? tokenNumber;
  final bool isLiveNow;
  final String? cancelReason;
  final double? patientRating;
  final String? patientReview;
  final String? reviewDate;
  final String? patientName;
  final String? patientAge;
  final String? patientCnic;
  final String? patientPhone;
  final String? reasonForVisit;
  final String? paymentMethod;
  final String? paymentStatus;

  const Appointment({
    required this.id,
    this.patientId,
    this.doctorId,
    required this.doctorName,
    required this.specialty,
    required this.hospital,
    required this.date,
    this.rawDate,
    required this.time,
    required this.status,
    required this.type,
    required this.fee,
    this.doctorImageUrl,
    this.tokenNumber,
    this.isLiveNow = false,
    this.cancelReason,
    this.patientRating,
    this.patientReview,
    this.reviewDate,
    this.patientName,
    this.patientAge,
    this.patientCnic,
    this.patientPhone,
    this.reasonForVisit,
    this.paymentMethod,
    this.paymentStatus,
  });

  bool get hasReviewed => patientRating != null && patientRating! > 0;

  /// Builds an [Appointment] from a Supabase `appointments` table row.
  factory Appointment.fromSupabase(Map<String, dynamic> row) {
    final dateStr = (row['appointment_date'] as String? ?? '').trim();
    final parsedDate = DateTime.tryParse(dateStr);
    final rawMode = (row['consult_mode'] as String? ?? 'Teleconsultation').trim();
    final mappedType = rawMode.toLowerCase().contains('tele')
        ? 'Teleconsult'
        : (rawMode.toLowerCase().contains('surg') ? 'Surgical' : 'In-Person');
    final feePkr = (row['fee_pkr'] as num?)?.toInt() ?? 0;
    final reviewTs = row['review_date'] as String?;
    final parsedReviewDate =
        reviewTs != null ? DateTime.tryParse(reviewTs) : null;

    return Appointment(
      id: (row['id'] ?? '').toString(),
      patientId: row['patient_id']?.toString(),
      doctorId: row['doctor_id']?.toString(),
      doctorName: (row['doctor_name'] as String? ?? 'Doctor').trim(),
      specialty: (row['specialty'] as String? ?? 'Specialist').trim(),
      hospital: (row['hospital'] as String? ?? 'CareSpectrum Clinic').trim(),
      date: parsedDate != null ? formatDisplayDate(parsedDate) : dateStr,
      rawDate: parsedDate,
      time: (row['time_slot'] as String? ?? '').trim(),
      status: (row['status'] as String? ?? 'Upcoming').trim(),
      type: mappedType,
      fee: Doctor.formatFeePkr(feePkr),
      doctorImageUrl: (row['doctor_image_url'] as String?)?.trim(),
      tokenNumber: (row['token_number'] as String?)?.trim(),
      isLiveNow: row['is_live_now'] == true,
      cancelReason: (row['cancel_reason'] as String?)?.trim(),
      patientRating: (row['patient_rating'] as num?)?.toDouble(),
      patientReview: (row['patient_review'] as String?)?.trim(),
      reviewDate: parsedReviewDate != null
          ? formatDisplayDate(parsedReviewDate)
          : reviewTs,
      patientName: (row['patient_name'] as String?)?.trim(),
      patientAge: row['patient_age']?.toString(),
      patientCnic: (row['patient_cnic'] as String?)?.trim(),
      patientPhone: (row['patient_phone'] as String?)?.trim(),
      reasonForVisit: (row['reason'] as String?)?.trim(),
      paymentMethod: (row['payment_method'] as String?)?.trim(),
      paymentStatus: (row['payment_status'] as String?)?.trim(),
    );
  }

  /// Formats [date] as `Today, 6 Dec` / `Tomorrow, 7 Dec` / `Mon, 8 Dec`.
  static String formatDisplayDate(DateTime date) {
    const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(date.year, date.month, date.day);
    final diff = target.difference(today).inDays;
    final prefix = diff == 0
        ? 'Today'
        : (diff == 1 ? 'Tomorrow' : weekdays[date.weekday - 1]);
    return '$prefix, ${date.day} ${months[date.month - 1]}';
  }

  Appointment copyWith({
    String? id,
    String? patientId,
    String? doctorId,
    String? doctorName,
    String? specialty,
    String? hospital,
    String? date,
    DateTime? rawDate,
    String? time,
    String? status,
    String? type,
    String? fee,
    String? doctorImageUrl,
    String? tokenNumber,
    bool? isLiveNow,
    String? cancelReason,
    double? patientRating,
    String? patientReview,
    String? reviewDate,
    String? patientName,
    String? patientAge,
    String? patientCnic,
    String? patientPhone,
    String? reasonForVisit,
    String? paymentMethod,
    String? paymentStatus,
  }) {
    return Appointment(
      id: id ?? this.id,
      patientId: patientId ?? this.patientId,
      doctorId: doctorId ?? this.doctorId,
      doctorName: doctorName ?? this.doctorName,
      specialty: specialty ?? this.specialty,
      hospital: hospital ?? this.hospital,
      date: date ?? this.date,
      rawDate: rawDate ?? this.rawDate,
      time: time ?? this.time,
      status: status ?? this.status,
      type: type ?? this.type,
      fee: fee ?? this.fee,
      doctorImageUrl: doctorImageUrl ?? this.doctorImageUrl,
      tokenNumber: tokenNumber ?? this.tokenNumber,
      isLiveNow: isLiveNow ?? this.isLiveNow,
      cancelReason: cancelReason ?? this.cancelReason,
      patientRating: patientRating ?? this.patientRating,
      patientReview: patientReview ?? this.patientReview,
      reviewDate: reviewDate ?? this.reviewDate,
      patientName: patientName ?? this.patientName,
      patientAge: patientAge ?? this.patientAge,
      patientCnic: patientCnic ?? this.patientCnic,
      patientPhone: patientPhone ?? this.patientPhone,
      reasonForVisit: reasonForVisit ?? this.reasonForVisit,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      paymentStatus: paymentStatus ?? this.paymentStatus,
    );
  }
}
