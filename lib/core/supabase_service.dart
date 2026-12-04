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
        .from('profiles')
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

    await client.from('doctors').update({
      'status': status,
      'is_active': isActive,
    }).eq('pmdc_number', pmdcNumber);
  }
}
