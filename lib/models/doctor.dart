import 'doctor_schedule.dart';

class Doctor {
  final String id;
  final String name;
  final String specialty;
  final String hospital;
  final double rating;
  final int reviews;
  final String experience;
  final String fee;
  final String imageUrl;
  final String? qualification;
  final DoctorScheduleConfig? scheduleConfig;

  const Doctor({
    required this.id,
    required this.name,
    required this.specialty,
    required this.hospital,
    required this.rating,
    required this.reviews,
    required this.experience,
    required this.fee,
    required this.imageUrl,
    this.qualification,
    this.scheduleConfig,
  });

  Doctor copyWith({
    String? fee,
    DoctorScheduleConfig? scheduleConfig,
  }) {
    return Doctor(
      id: id,
      name: name,
      specialty: specialty,
      hospital: hospital,
      rating: rating,
      reviews: reviews,
      experience: experience,
      fee: fee ?? this.fee,
      imageUrl: imageUrl,
      qualification: qualification,
      scheduleConfig: scheduleConfig ?? this.scheduleConfig,
    );
  }

  /// Builds a [Doctor] model from a Supabase `doctors` table row.
  factory Doctor.fromSupabase(Map<String, dynamic> row) {
    final rawFee = (row['consultation_fee_pkr'] as num?)?.toInt() ?? 2500;
    final expYears = (row['experience_years'] as num?)?.toInt() ?? 5;
    final rawName = (row['full_name'] as String? ?? 'Doctor').trim();
    final formattedName =
        rawName.toLowerCase().startsWith('dr.') ? rawName : 'Dr. $rawName';
    final avatar = (row['avatar_url'] as String?)?.trim() ?? '';
    final scheduleRaw = row['schedule_config'];

    return Doctor(
      id: (row['id'] ?? '').toString(),
      name: formattedName,
      specialty: (row['specialty'] as String? ?? 'General Surgery').trim(),
      hospital:
          (row['primary_hospital_name'] as String? ?? 'CareSpectrum Clinic')
              .trim(),
      rating: (row['rating'] as num?)?.toDouble() ?? 5.0,
      reviews: (row['reviews_count'] as num?)?.toInt() ?? 0,
      experience: '$expYears Years',
      fee: formatFeePkr(rawFee),
      imageUrl: avatar.isNotEmpty
          ? avatar
          : 'https://images.unsplash.com/photo-1612349317150-e413f6a5b16d?w=400&auto=format&fit=crop&q=80',
      qualification: (row['qualification'] as String?)?.trim(),
      scheduleConfig: scheduleRaw != null
          ? DoctorScheduleConfig.fromJson(scheduleRaw, fallbackFee: rawFee)
          : null,
    );
  }

  /// Formats integer PKR amount as `PKR 3,000`.
  static String formatFeePkr(int amount) {
    final digits = amount.toString();
    final buffer = StringBuffer();
    for (int i = 0; i < digits.length; i++) {
      final posFromEnd = digits.length - i;
      buffer.write(digits[i]);
      if (posFromEnd > 1 && posFromEnd % 3 == 1) {
        buffer.write(',');
      }
    }
    return 'PKR $buffer';
  }
}
