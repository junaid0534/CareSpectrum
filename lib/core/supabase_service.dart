import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/appointment.dart';
import '../models/doctor.dart';
import '../models/doctor_schedule.dart';
import '../models/medical_record.dart';
import '../models/medication_reminder_model.dart';
import '../screens/doctor/prescription/rx_models.dart';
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
      final byEmail = await client
          .from('doctors')
          .select('*, doctor_documents(*)')
          .eq('email', email.trim().toLowerCase())
          .maybeSingle();
      if (byEmail != null && byEmail['user_id'] == null && userId != null) {
        try {
          await client
              .from('doctors')
              .update({'user_id': userId})
              .eq('id', byEmail['id']);
          byEmail['user_id'] = userId;
        } catch (_) {}
      }
      return byEmail;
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

  /// Toggles `appointments.is_live_now` for real-time Doctor <-> Patient call sync.
  Future<void> setAppointmentCallLive({
    required String appointmentId,
    required bool isLive,
  }) async {
    final client = _client;
    if (client == null || !isUuid(appointmentId)) return;
    await client
        .from('appointments')
        .update({'is_live_now': isLive}).eq('id', appointmentId);
  }

  /// Streams a single appointment row for live call status monitoring.
  Stream<Appointment?> streamAppointmentById(String appointmentId) {
    final client = _client;
    if (client == null || !isUuid(appointmentId)) {
      return Stream.value(null);
    }
    return client
        .from('appointments')
        .stream(primaryKey: ['id'])
        .eq('id', appointmentId)
        .map((rows) =>
            rows.isEmpty ? null : Appointment.fromSupabase(rows.first));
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

  static String formatRecordDate(DateTime date) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${date.day} ${months[date.month - 1]}, ${date.year}';
  }

  /// Fetches the signed-in patient's medical records & e-prescriptions via REST.
  Future<List<MedicalRecord>> fetchPatientMedicalRecords() async {
    final client = _client;
    final user = client?.auth.currentUser;
    if (client == null || user == null) return const <MedicalRecord>[];
    final rows = await client
        .from('medical_records')
        .select()
        .eq('patient_id', user.id)
        .order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(rows)
        .map(MedicalRecord.fromSupabase)
        .toList();
  }

  /// Streams real-time medical records & e-prescriptions for the signed-in patient.
  Stream<List<MedicalRecord>> streamPatientMedicalRecords() {
    final client = _client;
    final user = client?.auth.currentUser;
    if (client == null || user == null) {
      return Stream.value(const <MedicalRecord>[]);
    }
    return client
        .from('medical_records')
        .stream(primaryKey: ['id'])
        .eq('patient_id', user.id)
        .order('created_at', ascending: false)
        .map((rows) => rows.map(MedicalRecord.fromSupabase).toList());
  }

  /// Saves a patient-uploaded/manual medical record into `medical_records`.
  Future<void> createPatientMedicalRecord({
    required String title,
    required String category,
    required String doctorOrLab,
    required String summary,
    required List<String> details,
    String fileSize = 'Patient Upload',
  }) async {
    final client = _client;
    final user = client?.auth.currentUser;
    if (client == null || user == null) return;

    await client.from('medical_records').insert({
      'patient_id': user.id,
      'title': title.trim(),
      'category': category.trim(),
      'doctor_or_lab': doctorOrLab.trim(),
      'record_date': formatRecordDate(DateTime.now()),
      'file_size': fileSize,
      'summary': summary.trim(),
      'details': details,
    });
  }

  /// Fetches recent booked patients for a doctor so the Rx builder can pick a real patient.
  Future<List<Appointment>> fetchDoctorPatientsForRx(String doctorId) async {
    final client = _client;
    if (client == null || !isUuid(doctorId)) return [];
    final rows = await client
        .from('appointments')
        .select()
        .eq('doctor_id', doctorId)
        .neq('status', 'Cancelled')
        .order('created_at', ascending: false)
        .limit(20);
    return List<Map<String, dynamic>>.from(rows)
        .map(Appointment.fromSupabase)
        .toList();
  }

  Future<({String? patientId, String? doctorId})> _resolveRxContextIds({
    String? appointmentId,
    String? patientId,
    String? doctorId,
  }) async {
    final client = _client;
    if (client == null) return (patientId: null, doctorId: null);

    String? resolvedPatientId =
        (patientId != null && isUuid(patientId)) ? patientId : null;
    String? resolvedDoctorId =
        (doctorId != null && isUuid(doctorId)) ? doctorId : null;

    if ((resolvedPatientId == null || resolvedDoctorId == null) &&
        appointmentId != null &&
        isUuid(appointmentId)) {
      final apptRow = await client
          .from('appointments')
          .select('patient_id, doctor_id')
          .eq('id', appointmentId)
          .maybeSingle();
      resolvedPatientId ??= apptRow?['patient_id']?.toString();
      resolvedDoctorId ??= apptRow?['doctor_id']?.toString();
    }

    if (resolvedDoctorId == null || !isUuid(resolvedDoctorId)) {
      final user = client.auth.currentUser;
      if (user != null) {
        final byUser = await client
            .from('doctors')
            .select('id')
            .eq('user_id', user.id)
            .maybeSingle();
        resolvedDoctorId = byUser?['id']?.toString();
        if ((resolvedDoctorId == null || !isUuid(resolvedDoctorId)) &&
            user.email != null) {
          final byEmail = await client
              .from('doctors')
              .select('id')
              .eq('email', user.email!.trim().toLowerCase())
              .maybeSingle();
          resolvedDoctorId = byEmail?['id']?.toString();
        }
      }
    }

    return (patientId: resolvedPatientId, doctorId: resolvedDoctorId);
  }

  /// Fetches the most recent E-Prescription issued by this doctor to this patient.
  Future<MedicalRecord?> fetchLatestDoctorRxForPatient({
    String? appointmentId,
    String? patientId,
    String? doctorId,
  }) async {
    final client = _client;
    if (client == null) return null;

    final ctx = await _resolveRxContextIds(
      appointmentId: appointmentId,
      patientId: patientId,
      doctorId: doctorId,
    );
    if (ctx.patientId == null ||
        !isUuid(ctx.patientId!) ||
        ctx.doctorId == null ||
        !isUuid(ctx.doctorId!)) {
      return null;
    }

    final row = await client
        .from('medical_records')
        .select()
        .eq('patient_id', ctx.patientId!)
        .eq('doctor_id', ctx.doctorId!)
        .eq('category', 'Prescriptions')
        .order('created_at', ascending: false)
        .limit(1)
        .maybeSingle();

    if (row == null) return null;
    return MedicalRecord.fromSupabase(Map<String, dynamic>.from(row));
  }

  /// Issues an E-Prescription from the doctor to the patient's `medical_records` table.
  Future<void> issuePrescription({
    String? appointmentId,
    String? patientId,
    String? doctorId,
    required String doctorName,
    required String hospitalName,
    required String title,
    required String summary,
    required List<String> medicationDetails,
  }) async {
    final client = _client;
    if (client == null) {
      throw Exception('Supabase client is not initialized.');
    }

    final ctx = await _resolveRxContextIds(
      appointmentId: appointmentId,
      patientId: patientId,
      doctorId: doctorId,
    );
    final resolvedPatientId = ctx.patientId;
    final resolvedDoctorId = ctx.doctorId;

    if (resolvedPatientId == null || !isUuid(resolvedPatientId)) {
      throw Exception('Valid patient booking not found for this prescription.');
    }
    if (resolvedDoctorId == null || !isUuid(resolvedDoctorId)) {
      throw Exception('Verified doctor profile ID not found.');
    }

    final formattedDoctor = doctorName.toLowerCase().startsWith('dr.')
        ? doctorName
        : 'Dr. $doctorName';

    final inserted = await client
        .from('medical_records')
        .insert({
          'patient_id': resolvedPatientId,
          'doctor_id': resolvedDoctorId,
          if (appointmentId != null && isUuid(appointmentId))
            'appointment_id': appointmentId,
          'title': title.trim(),
          'category': 'Prescriptions',
          'doctor_or_lab': '$formattedDoctor • ${hospitalName.trim()}',
          'record_date': formatRecordDate(DateTime.now()),
          'file_size': 'E-Rx Verified',
          'summary': summary.trim(),
          'details': medicationDetails,
        })
        .select('id')
        .single();

    final recordId = inserted['id']?.toString();
    try {
      await _insertRemindersForDetails(
        patientId: resolvedPatientId,
        sourceRecordId: recordId,
        medicationDetails: medicationDetails,
      );
    } catch (e) {
      debugPrint('Auto medication reminder sync skipped: $e');
    }
  }

  static String _typeForForm(String form) {
    switch (form.toLowerCase()) {
      case 'cap':
        return 'Capsule';
      case 'syr':
        return 'Syrup';
      case 'inj':
        return 'Injection';
      default:
        return 'Tablet';
    }
  }

  static String _mealForTiming(String timing) {
    switch (timing.toLowerCase()) {
      case 'before meals':
        return 'Before Food';
      case 'with meals':
        return 'With Food';
      case 'at bedtime':
        return 'At Bedtime';
      default:
        return 'After Food';
    }
  }

  static int _daysFromDuration(String duration) {
    final m = RegExp(r'(\d+)').firstMatch(duration);
    final days = int.tryParse(m?.group(1) ?? '') ?? 7;
    return days.clamp(1, 90);
  }

  static List<({String period, String time, int color})> _slotsForMedicine(
    PrescribedMedicine med,
  ) {
    final freq = med.frequency.toUpperCase();
    if (freq.contains('QID')) {
      return const [
        (period: 'Morning', time: '08:00 AM', color: 0xFF0284C7),
        (period: 'Afternoon', time: '01:30 PM', color: 0xFFF59E0B),
        (period: 'Evening', time: '06:00 PM', color: 0xFF10B981),
        (period: 'Night', time: '09:30 PM', color: 0xFF8B5CF6),
      ];
    }
    if (freq.contains('TDS')) {
      return const [
        (period: 'Morning', time: '08:00 AM', color: 0xFF0284C7),
        (period: 'Afternoon', time: '01:30 PM', color: 0xFFF59E0B),
        (period: 'Night', time: '09:30 PM', color: 0xFF8B5CF6),
      ];
    }
    if (freq.contains('BD')) {
      return const [
        (period: 'Morning', time: '08:00 AM', color: 0xFF0284C7),
        (period: 'Night', time: '09:30 PM', color: 0xFF8B5CF6),
      ];
    }
    if (freq.contains('SOS')) {
      return const [
        (period: 'Afternoon', time: 'As Needed', color: 0xFFF59E0B),
      ];
    }
    if (med.timing.toLowerCase().contains('bedtime')) {
      return const [
        (period: 'Night', time: '09:30 PM', color: 0xFF8B5CF6),
      ];
    }
    return const [
      (period: 'Morning', time: '08:00 AM', color: 0xFF0284C7),
    ];
  }

  Future<int> _insertRemindersForDetails({
    required String patientId,
    String? sourceRecordId,
    required List<String> medicationDetails,
  }) async {
    final client = _client;
    if (client == null || !isUuid(patientId)) return 0;

    final rowsToInsert = <Map<String, dynamic>>[];
    for (var i = 0; i < medicationDetails.length; i++) {
      final med = PrescribedMedicine.tryParse(medicationDetails[i], index: i);
      if (med == null) continue;

      final slots = _slotsForMedicine(med);
      final days = _daysFromDuration(med.duration);
      final totalDoses = days * slots.length;
      final type = _typeForForm(med.form);
      final meal = _mealForTiming(med.timing);

      for (final slot in slots) {
        rowsToInsert.add({
          'patient_id': patientId,
          if (sourceRecordId != null && isUuid(sourceRecordId))
            'source_record_id': sourceRecordId,
          'name': med.name,
          'type': type,
          'dosage': med.dosage,
          'dose_time': slot.time,
          'time_of_day': slot.period,
          'meal_instruction': meal,
          'color_value': slot.color,
          'stock_left': totalDoses,
          'total_stock': totalDoses,
          'is_taken': false,
        });
      }
    }

    if (rowsToInsert.isEmpty) return 0;
    await client.from('medication_reminders').insert(rowsToInsert);
    return rowsToInsert.length;
  }

  /// Checks whether reminders have already been synced for a given [recordId].
  Future<bool> hasRemindersForRecord(String recordId) async {
    final client = _client;
    final user = client?.auth.currentUser;
    if (client == null || user == null || !isUuid(recordId)) return false;
    final rows = await client
        .from('medication_reminders')
        .select('id')
        .eq('patient_id', user.id)
        .eq('source_record_id', recordId)
        .limit(1);
    return (rows as List).isNotEmpty;
  }

  /// Syncs a patient's E-Prescription into `medication_reminders` (idempotent by record ID).
  Future<int> syncPrescriptionToReminders(MedicalRecord record) async {
    final client = _client;
    final user = client?.auth.currentUser;
    if (client == null || user == null) {
      throw Exception('Please sign in to sync medication reminders.');
    }

    if (isUuid(record.id) && await hasRemindersForRecord(record.id)) {
      return 0;
    }

    return _insertRemindersForDetails(
      patientId: user.id,
      sourceRecordId: isUuid(record.id) ? record.id : null,
      medicationDetails: record.details,
    );
  }

  /// Fetches the signed-in patient's medication reminders via REST.
  Future<List<MedicationReminder>> fetchPatientMedicationReminders() async {
    final client = _client;
    final user = client?.auth.currentUser;
    if (client == null || user == null) return const <MedicationReminder>[];
    final rows = await client
        .from('medication_reminders')
        .select()
        .eq('patient_id', user.id)
        .order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(rows)
        .map(MedicationReminder.fromSupabase)
        .toList();
  }

  /// Streams the signed-in patient's medication reminders in real time.
  Stream<List<MedicationReminder>> streamPatientMedicationReminders() {
    final client = _client;
    final user = client?.auth.currentUser;
    if (client == null || user == null) {
      return Stream.value(const <MedicationReminder>[]);
    }
    return client
        .from('medication_reminders')
        .stream(primaryKey: ['id'])
        .eq('patient_id', user.id)
        .order('created_at', ascending: false)
        .map((rows) => rows.map(MedicationReminder.fromSupabase).toList());
  }

  Future<void> createMedicationReminder({
    required String name,
    required String type,
    required String dosage,
    required String doseTime,
    required String timeOfDay,
    required String mealInstruction,
    int colorValue = 0xFF0284C7,
    int totalStock = 14,
  }) async {
    final client = _client;
    final user = client?.auth.currentUser;
    if (client == null || user == null) return;
    await client.from('medication_reminders').insert({
      'patient_id': user.id,
      'name': name.trim(),
      'type': type,
      'dosage': dosage.trim(),
      'dose_time': doseTime,
      'time_of_day': timeOfDay,
      'meal_instruction': mealInstruction,
      'color_value': colorValue,
      'stock_left': totalStock,
      'total_stock': totalStock,
      'is_taken': false,
    });
  }

  Future<void> toggleMedicationReminderTaken({
    required String reminderId,
    required bool isTaken,
    required int stockLeft,
    String? takenTime,
  }) async {
    final client = _client;
    if (client == null || !isUuid(reminderId)) return;
    await client.from('medication_reminders').update({
      'is_taken': isTaken,
      'stock_left': stockLeft,
      'taken_time': takenTime,
    }).eq('id', reminderId);
  }

  Future<void> deleteMedicationReminder(String reminderId) async {
    final client = _client;
    if (client == null || !isUuid(reminderId)) return;
    await client.from('medication_reminders').delete().eq('id', reminderId);
  }
}
