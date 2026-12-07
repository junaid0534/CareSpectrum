import 'dart:typed_data';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/appointment.dart';
import '../models/doctor.dart';
import '../models/doctor_schedule.dart';
import 'supabase_config.dart';

class SupabaseService {
  SupabaseService._();
  static final SupabaseService instance = SupabaseService._();

  SupabaseClient? get _client => SupabaseConfig.client;
  bool get isReady => SupabaseConfig.isReady;

  Future<AuthResponse?> signUp({
    required String email,
    required String password,
    required String fullName,
    required String phone,
    required String role,
  }) async {
    final client = _client;
    if (client == null) return null;

    return client.auth.signUp(
      email: email.trim().toLowerCase(),
      password: password,
      data: {
        'full_name': fullName.trim(),
        'phone': phone.trim(),
        'role': role,
      },
    );
  }

  Future<void> resendConfirmationEmail(String email) async {
    final client = _client;
    if (client == null) return;

    await client.auth.resend(
      type: OtpType.signup,
      email: email.trim().toLowerCase(),
    );
  }

  Future<Map<String, dynamic>?> signInAndFetchProfile({
    required String email,
    required String password,
  }) async {
    final client = _client;
    if (client == null) return null;

    final authRes = await client.auth.signInWithPassword(
      email: email.trim().toLowerCase(),
      password: password,
    );

    final user = authRes.user;
    if (user == null) return null;

    final profile = await client
        .from('users')
        .select()
        .eq('id', user.id)
        .maybeSingle();

    return profile;
  }

  Future<void> signOut() async {
    final client = _client;
    if (client == null) return;
    await client.auth.signOut();
  }

  /// Signs into the configured SuperAdmin Supabase account when using admin login.
  Future<bool> signInSuperAdminSession({
    String superAdminEmail = 'superadmin@carespectrum.com',
    String superAdminPassword = 'admin123',
  }) async {
    final client = _client;
    if (client == null) return false;
    try {
      await client.auth.signInWithPassword(
        email: superAdminEmail,
        password: superAdminPassword,
      );
      return client.auth.currentUser != null;
    } catch (_) {
      return false;
    }
  }

  Future<List<Map<String, dynamic>>> fetchAllDoctorsWithDocs() async {
    final client = _client;
    if (client == null) return [];
    final rows = await client
        .from('doctors')
        .select('*, doctor_documents(*)')
        .order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(rows);
  }

  Future<List<Map<String, dynamic>>> fetchHospitals() async {
    final client = _client;
    if (client == null) return [];
    final rows = await client
        .from('hospitals')
        .select()
        .order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(rows);
  }

  Future<void> submitHospitalPartnership({
    required String code,
    required String name,
    required String city,
    required int otCount,
    required String sponsoredByName,
    required String adminEmail,
    required String regNo,
  }) async {
    final client = _client;
    if (client == null) return;

    await client.from('hospitals').insert({
      'code': code,
      'name': name.trim(),
      'city': city.trim(),
      'ot_count': otCount,
      'sponsored_by_name': sponsoredByName,
      'admin_email': adminEmail.trim().toLowerCase(),
      'reg_no': regNo,
      'status': 'Pending',
      'admin_login_enabled': false,
    });
  }

  Future<void> updateHospitalStatus({
    required String adminEmail,
    required String status,
  }) async {
    final client = _client;
    if (client == null) return;

    await client.from('hospitals').update({
      'status': status,
      'admin_login_enabled': status == 'Active',
      if (status == 'Active') 'approved_at': DateTime.now().toIso8601String(),
    }).eq('admin_email', adminEmail.trim().toLowerCase());
  }

  Future<void> updateDoctorStatus({
    required String pmdcNumber,
    required String status,
    required bool isActive,
  }) async {
    final client = _client;
    if (client == null) return;

    final reviewerId = client.auth.currentUser?.id;
    final nowIso = DateTime.now().toIso8601String();

    final updated = await client
        .from('doctors')
        .update({
          'status': status,
          'is_active': isActive,
          if (status == 'Verified') ...{
            'verified_by_user_id': reviewerId,
            'verified_at': nowIso,
          },
        })
        .eq('pmdc_number', pmdcNumber)
        .select('id')
        .maybeSingle();

    final doctorId = updated?['id'] as String?;
    if (doctorId != null) {
      await client.from('doctor_documents').update({
        'verification_status': status == 'Verified' ? 'Verified' : 'Rejected',
        'reviewed_by_user_id': reviewerId,
        'reviewed_at': nowIso,
      }).eq('doctor_id', doctorId);
    }
  }

  Future<void> deleteDoctorByPmdc(String pmdcNumber) async {
    final client = _client;
    if (client == null) return;
    await client.from('doctors').delete().eq('pmdc_number', pmdcNumber);
  }

  Future<Map<String, dynamic>?> fetchDoctorVerification({
    String? email,
  }) async {
    final client = _client;
    if (client == null) return null;

    final userId = client.auth.currentUser?.id;
    if (userId != null) {
      final byUser = await client
          .from('doctors')
          .select('*, doctor_documents(*)')
          .eq('user_id', userId)
          .maybeSingle();
      if (byUser != null) return byUser;
    }

    if (email != null && email.trim().isNotEmpty) {
      return client
          .from('doctors')
          .select('*, doctor_documents(*)')
          .eq('email', email.trim().toLowerCase())
          .maybeSingle();
    }
    return null;
  }

  Future<void> submitDoctorVerification({
    required String fullName,
    required String email,
    required String specialty,
    required String qualification,
    required int experienceYears,
    required String pmdcNumber,
    required String primaryHospitalName,
    required int consultationFeePkr,
    required List<Map<String, String>> documents,
  }) async {
    final client = _client;
    if (client == null) return;

    final user = client.auth.currentUser;
    if (user == null) return;

    final doctorRow = await client
        .from('doctors')
        .upsert(
          {
            'user_id': user.id,
            'full_name': fullName.trim(),
            'email': email.trim().toLowerCase(),
            'specialty': specialty.trim(),
            'qualification': qualification.trim(),
            'experience_years': experienceYears,
            'pmdc_number': pmdcNumber.trim(),
            'primary_hospital_name': primaryHospitalName.trim(),
            'consultation_fee_pkr': consultationFeePkr,
            'status': 'Pending',
            'is_active': false,
          },
          onConflict: 'user_id',
        )
        .select('id')
        .single();

    final doctorId = doctorRow['id'] as String;

    String? docFileFor(String type) {
      for (final d in documents) {
        if (d['document_type'] == type) return d['file_name'];
      }
      return null;
    }

    String? docPathFor(String type) {
      for (final d in documents) {
        if (d['document_type'] == type) return d['storage_path'];
      }
      return null;
    }

    await client.from('doctor_documents').upsert(
      {
        'doctor_id': doctorId,
        'pmdc_license_file': docFileFor('PMDC License') ?? 'pmdc_license.pdf',
        'pmdc_license_path': docPathFor('PMDC License'),
        'degree_certificate_file':
            docFileFor('Specialization Certificate') ?? 'degree_certificate.pdf',
        'degree_certificate_path': docPathFor('Specialization Certificate'),
        'cnic_document_file': docFileFor('CNIC') ?? 'cnic_document.jpg',
        'cnic_document_path': docPathFor('CNIC'),
        'verification_status': 'Pending',
      },
      onConflict: 'doctor_id',
    );
  }

  Future<String?> uploadDoctorDocumentBinary({
    required String documentType,
    required String fileName,
    required Uint8List bytes,
  }) async {
    final client = _client;
    final user = client?.auth.currentUser;
    if (client == null || user == null) return null;

    final ext = fileName.contains('.')
        ? fileName.split('.').last.toLowerCase()
        : 'pdf';
    final safeType =
        documentType.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_');
    final storagePath =
        '${user.id}/${safeType}_${DateTime.now().millisecondsSinceEpoch}.$ext';

    final contentType = switch (ext) {
      'pdf' => 'application/pdf',
      'png' => 'image/png',
      'jpg' || 'jpeg' => 'image/jpeg',
      _ => 'application/octet-stream',
    };

    await client.storage.from('doctor-documents').uploadBinary(
          storagePath,
          bytes,
          fileOptions: FileOptions(
            contentType: contentType,
            upsert: true,
          ),
        );

    return storagePath;
  }

  Future<String?> getDoctorDocumentSignedUrl(String storagePath) async {
    final client = _client;
    if (client == null || storagePath.trim().isEmpty) return null;
    return client.storage
        .from('doctor-documents')
        .createSignedUrl(storagePath, 300);
  }

  static final RegExp _uuidRegex = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );

  bool isUuid(String value) => _uuidRegex.hasMatch(value.trim());

  String formatDateOnly(DateTime d) {
    final y = d.year.toString().padLeft(4, '0');
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '$y-$m-$day';
  }

  /// Returns metadata defaults for the currently authenticated Supabase user.
  Map<String, String> currentUserDefaults() {
    final user = _client?.auth.currentUser;
    final meta = user?.userMetadata ?? const <String, dynamic>{};
    return {
      'fullName': (meta['full_name'] as String? ?? '').trim(),
      'phone': (meta['phone'] as String? ?? '').trim(),
      'email': (user?.email ?? '').trim(),
    };
  }

  /// Fetches verified & active doctors visible to patients.
  Future<List<Doctor>> fetchVerifiedDoctors() async {
    final client = _client;
    if (client == null) return [];
    final rows = await client
        .from('doctors')
        .select()
        .eq('status', 'Verified')
        .eq('is_active', true)
        .order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(rows)
        .map(Doctor.fromSupabase)
        .toList();
  }

  /// Calls `get_booked_slots` RPC to fetch unavailable time slots without exposing patient PII.
  Future<Set<String>> fetchBookedSlots({
    required String doctorId,
    required DateTime date,
  }) async {
    final client = _client;
    if (client == null || !isUuid(doctorId)) return {};
    final res = await client.rpc(
      'get_booked_slots',
      params: {
        'p_doctor_id': doctorId,
        'p_date': formatDateOnly(date),
      },
    );
    if (res is List) {
      return res
          .map((e) => (e is Map ? e['time_slot'] : e)?.toString().trim() ?? '')
          .where((s) => s.isNotEmpty)
          .toSet();
    }
    return {};
  }

  /// Inserts a real appointment into Supabase and returns the hydrated [Appointment].
  Future<Appointment?> createAppointment({
    required Doctor doctor,
    required String consultMode,
    required DateTime selectedDate,
    required String selectedSlot,
    required bool isForSelf,
    required String patientName,
    required String patientAge,
    required String patientCnic,
    required String patientPhone,
    required String reasonForVisit,
    required String paymentMethod,
  }) async {
    final client = _client;
    final user = client?.auth.currentUser;
    if (client == null || user == null || !isUuid(doctor.id)) return null;

    final booked = await fetchBookedSlots(
      doctorId: doctor.id,
      date: selectedDate,
    );
    final tokenNumber = '#${(booked.length + 1).toString().padLeft(2, '0')}';
    final feeDigits = doctor.fee.replaceAll(RegExp(r'[^0-9]'), '');
    final feePkr = int.tryParse(feeDigits) ?? 0;

    final inserted = await client
        .from('appointments')
        .insert({
          'patient_id': user.id,
          'doctor_id': doctor.id,
          'doctor_name': doctor.name,
          'specialty': doctor.specialty,
          'hospital': doctor.hospital,
          'doctor_image_url': doctor.imageUrl,
          'appointment_date': formatDateOnly(selectedDate),
          'time_slot': selectedSlot,
          'consult_mode': consultMode,
          'fee_pkr': feePkr,
          'token_number': tokenNumber,
          'is_for_self': isForSelf,
          'patient_name': patientName.trim(),
          'patient_age': int.tryParse(patientAge.trim()),
          'patient_cnic': patientCnic.trim(),
          'patient_phone': patientPhone.trim(),
          'reason': reasonForVisit.trim().isEmpty
              ? 'Routine Clinical Consultation'
              : reasonForVisit.trim(),
          'payment_method': paymentMethod,
          'payment_status':
              paymentMethod.toLowerCase().contains('cash') ? 'Pending' : 'Paid',
          'status': 'Upcoming',
        })
        .select()
        .single();

    return Appointment.fromSupabase(Map<String, dynamic>.from(inserted));
  }

  /// Streams the signed-in patient's appointments in real time.
  Stream<List<Appointment>> streamPatientAppointments() {
    final client = _client;
    final user = client?.auth.currentUser;
    if (client == null || user == null) {
      return Stream.value(const <Appointment>[]);
    }
    return client
        .from('appointments')
        .stream(primaryKey: ['id'])
        .eq('patient_id', user.id)
        .order('appointment_date', ascending: true)
        .map((rows) => rows.map(Appointment.fromSupabase).toList());
  }

  /// Streams appointments for a specific doctor row ID in real time.
  Stream<List<Appointment>> streamDoctorAppointments(String doctorId) {
    final client = _client;
    if (client == null || !isUuid(doctorId)) {
      return Stream.value(const <Appointment>[]);
    }
    return client
        .from('appointments')
        .stream(primaryKey: ['id'])
        .eq('doctor_id', doctorId)
        .order('appointment_date', ascending: true)
        .map((rows) => rows.map(Appointment.fromSupabase).toList());
  }

  Future<void> updateAppointmentStatus({
    required String appointmentId,
    required String status,
    String? cancelReason,
    bool? isLiveNow,
  }) async {
    final client = _client;
    if (client == null || !isUuid(appointmentId)) return;
    await client.from('appointments').update({
      'status': status,
      if (cancelReason != null) 'cancel_reason': cancelReason,
      if (isLiveNow != null) 'is_live_now': isLiveNow,
    }).eq('id', appointmentId);
  }

  Future<void> submitAppointmentReview({
    required String appointmentId,
    required double rating,
    required String review,
  }) async {
    final client = _client;
    if (client == null || !isUuid(appointmentId)) return;
    await client.from('appointments').update({
      'patient_rating': rating,
      'patient_review': review.trim(),
      'review_date': DateTime.now().toIso8601String(),
    }).eq('id', appointmentId);
  }

  /// Fetches verified reviews for a doctor via `get_doctor_reviews` RPC without exposing patient PII.
  Future<List<Map<String, dynamic>>> fetchDoctorReviews(String doctorId) async {
    final client = _client;
    if (client == null || !isUuid(doctorId)) return [];
    final res = await client.rpc(
      'get_doctor_reviews',
      params: {'p_doctor_id': doctorId},
    );
    if (res is List) {
      return res
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    return [];
  }

  /// Fetches the schedule_config + fallback fee for a doctor row from Supabase.
  Future<DoctorScheduleConfig?> fetchDoctorScheduleConfig(
    String doctorId, {
    int fallbackFee = 2500,
  }) async {
    final client = _client;
    if (client == null || !isUuid(doctorId)) return null;
    final row = await client
        .from('doctors')
        .select('schedule_config, consultation_fee_pkr')
        .eq('id', doctorId)
        .maybeSingle();
    if (row == null) return null;
    final fee = (row['consultation_fee_pkr'] as num?)?.toInt() ?? fallbackFee;
    return DoctorScheduleConfig.fromJson(
      row['schedule_config'],
      fallbackFee: fee,
    );
  }

  /// Saves the doctor's custom working days, timings, blocked slots, and fees to Supabase.
  Future<void> saveDoctorSchedule({
    required String doctorId,
    required DoctorScheduleConfig config,
  }) async {
    final client = _client;
    final user = client?.auth.currentUser;
    if (client == null || user == null) return;

    final payload = {
      'schedule_config': config.toJson(),
      'consultation_fee_pkr': config.inPersonFee,
    };

    if (isUuid(doctorId)) {
      await client.from('doctors').update(payload).eq('id', doctorId);
    } else {
      await client.from('doctors').update(payload).eq('user_id', user.id);
    }
  }
}
