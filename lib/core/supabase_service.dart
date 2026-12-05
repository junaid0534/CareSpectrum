import 'dart:typed_data';
import 'package:supabase_flutter/supabase_flutter.dart';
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
}
