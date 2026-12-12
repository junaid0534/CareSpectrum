import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../screens/admin/admin_shell.dart';
import '../screens/doctor/doctor_shell.dart';
import '../screens/doctor/onboarding/doctor_pending_verification_screen.dart';
import '../screens/doctor/onboarding/doctor_verification_upload_screen.dart';
import '../screens/hospital_admin/hospital_admin_shell.dart';
import '../screens/login_screen.dart';
import '../screens/patient/patient_shell.dart';
import 'biometric_service.dart';
import 'chat_service.dart';
import 'portal_registry.dart';
import 'supabase_config.dart';
import 'supabase_service.dart';

class SessionRestoreResult {
  final Widget? screen;
  final bool expired;

  const SessionRestoreResult({
    this.screen,
    this.expired = false,
  });
}

/// Persists the active user session and enforces a 30-minute away timeout.
/// Leaving the app for < 30 min restores the last logged-in dashboard;
/// >= 30 min away automatically clears the session and returns to LoginScreen.
class SessionManager {
  SessionManager._();
  static final SessionManager instance = SessionManager._();

  static const Duration awayTimeout = Duration(minutes: 30);

  static const String _kActive = 'cs_session_active';
  static const String _kRole = 'cs_session_role';
  static const String _kEmail = 'cs_session_email';
  static const String _kName = 'cs_session_name';
  static const String _kHospitalJson = 'cs_session_hospital_json';
  static const String _kIsLocalFallback = 'cs_session_local_fallback';
  static const String _kLastAwayAtMs = 'cs_last_away_at_ms';
  static const String _kLastSeenMs = 'cs_last_seen_ms';
  static const String _kRememberEmail = 'cs_remember_email';
  static const String _kRememberFlag = 'cs_remember_flag';

  bool _awayMarked = false;
  bool _isCheckingResume = false;

  Future<SharedPreferences> get _prefs => SharedPreferences.getInstance();

  Future<void> saveLoginSession({
    required String role,
    required String email,
    String? fullName,
    Map<String, dynamic>? hospital,
    bool isLocalFallback = false,
  }) async {
    final prefs = await _prefs;
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    await prefs.setBool(_kActive, true);
    await prefs.setString(_kRole, role);
    await prefs.setString(_kEmail, email.trim().toLowerCase());
    await prefs.setString(_kName, (fullName ?? '').trim());
    await prefs.setBool(_kIsLocalFallback, isLocalFallback);
    await prefs.setInt(_kLastSeenMs, nowMs);
    await prefs.remove(_kLastAwayAtMs);
    if (hospital != null) {
      await prefs.setString(_kHospitalJson, jsonEncode(hospital));
    } else {
      await prefs.remove(_kHospitalJson);
    }
    _awayMarked = false;
  }

  Future<void> saveRememberedEmail({
    required String email,
    required bool remember,
  }) async {
    final prefs = await _prefs;
    await prefs.setBool(_kRememberFlag, remember);
    if (remember && email.trim().isNotEmpty) {
      await prefs.setString(_kRememberEmail, email.trim().toLowerCase());
    } else if (!remember) {
      await prefs.remove(_kRememberEmail);
    }
  }

  Future<({String? email, bool remember})> loadRememberedCredentials() async {
    final prefs = await _prefs;
    final remember = prefs.getBool(_kRememberFlag) ?? true;
    final email = remember ? prefs.getString(_kRememberEmail) : null;
    return (email: email, remember: remember);
  }

  Future<bool> hasActiveSession() async {
    final prefs = await _prefs;
    return prefs.getBool(_kActive) ?? false;
  }

  Future<String?> getActiveEmail() async {
    final supaEmail = SupabaseConfig.client?.auth.currentUser?.email;
    if (supaEmail != null && supaEmail.isNotEmpty) return supaEmail;
    final prefs = await _prefs;
    return prefs.getString(_kEmail);
  }

  Future<void> markAppBackgrounded() async {
    if (_awayMarked) return;
    _awayMarked = true;
    final prefs = await _prefs;
    if (!(prefs.getBool(_kActive) ?? false)) return;
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    await prefs.setInt(_kLastAwayAtMs, nowMs);
    await prefs.setInt(_kLastSeenMs, nowMs);
  }

  Future<void> markAppForegrounded() async {
    _awayMarked = false;
    final prefs = await _prefs;
    if (!(prefs.getBool(_kActive) ?? false)) return;
    await prefs.setInt(_kLastSeenMs, DateTime.now().millisecondsSinceEpoch);
    await prefs.remove(_kLastAwayAtMs);
  }

  Future<bool> hasTimedOut() async {
    final prefs = await _prefs;
    if (!(prefs.getBool(_kActive) ?? false)) return false;
    final awayMs = prefs.getInt(_kLastAwayAtMs);
    final seenMs = prefs.getInt(_kLastSeenMs);
    final refMs = awayMs ?? seenMs;
    if (refMs == null) return false;
    final elapsed = DateTime.now().difference(
      DateTime.fromMillisecondsSinceEpoch(refMs),
    );
    return elapsed >= awayTimeout;
  }

  Future<void> clearSession({bool signOutSupabase = true}) async {
    _awayMarked = false;
    BiometricService.instance.clearMemoryCredentials();
    try {
      await ChatService.instance.stopPresenceLoop();
    } catch (_) {}
    if (signOutSupabase) {
      try {
        await SupabaseService.instance.signOut();
      } catch (_) {}
    }
    final prefs = await _prefs;
    await prefs.remove(_kActive);
    await prefs.remove(_kRole);
    await prefs.remove(_kEmail);
    await prefs.remove(_kName);
    await prefs.remove(_kHospitalJson);
    await prefs.remove(_kIsLocalFallback);
    await prefs.remove(_kLastAwayAtMs);
    await prefs.remove(_kLastSeenMs);
  }

  Future<void> signOutAndNavigate(BuildContext context) async {
    await clearSession();
    if (!context.mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  Future<void> handleAppResumed(GlobalKey<NavigatorState> navigatorKey) async {
    if (_isCheckingResume) return;
    _isCheckingResume = true;
    try {
      final active = await hasActiveSession();
      if (!active) {
        _awayMarked = false;
        return;
      }

      if (await hasTimedOut()) {
        await clearSession();
        navigatorKey.currentState?.pushAndRemoveUntil(
          MaterialPageRoute(
            builder: (_) => const LoginScreen(sessionExpired: true),
          ),
          (route) => false,
        );
      } else {
        await markAppForegrounded();
      }
    } finally {
      _isCheckingResume = false;
    }
  }

  /// Resolves a doctor account through Verification Upload -> Pending Review -> DoctorShell.
  Future<Widget> resolveDoctorScreen({
    required String email,
    required String fullName,
  }) async {
    String? status;
    String resolvedName = fullName.isEmpty ? 'Doctor' : fullName;

    if (SupabaseService.instance.isReady &&
        email != 'dr.salman@carespectrum.com') {
      try {
        final remote =
            await SupabaseService.instance.fetchDoctorVerification(email: email);
        if (remote != null) {
          final hydrated =
              PortalRegistry.instance.upsertDoctorFromSupabase(remote);
          status = hydrated['status'] as String?;
          resolvedName = (hydrated['name'] as String?) ?? resolvedName;
        }
      } catch (_) {}
    }

    final local = PortalRegistry.instance.findDoctorByEmail(email);
    status ??= local?['status'] as String?;
    if (local != null && local['name'] != null) {
      resolvedName = local['name'] as String;
    }

    if (status == null) {
      return DoctorVerificationUploadScreen(
        fullName: resolvedName,
        email: email,
      );
    }

    if (status != 'Verified') {
      return DoctorPendingVerificationScreen(
        email: email,
        doctorName: resolvedName,
      );
    }

    if (local != null) {
      PortalRegistry.instance.setActiveDoctor(local);
    }
    return const DoctorShell();
  }

  /// Restores the last logged-in dashboard on cold start if < 30 min away.
  Future<SessionRestoreResult> resolveRestoreDestination() async {
    final prefs = await _prefs;
    final isActive = prefs.getBool(_kActive) ?? false;
    if (!isActive) {
      return const SessionRestoreResult();
    }

    if (await hasTimedOut()) {
      await clearSession();
      return const SessionRestoreResult(expired: true);
    }

    final role = prefs.getString(_kRole) ?? 'patient';
    final email = (prefs.getString(_kEmail) ?? '').trim().toLowerCase();
    final fullName = (prefs.getString(_kName) ?? '').trim();
    final isLocalFallback = prefs.getBool(_kIsLocalFallback) ?? false;

    if (email.isEmpty) {
      await clearSession(signOutSupabase: false);
      return const SessionRestoreResult();
    }

    if (!isLocalFallback &&
        SupabaseService.instance.isReady &&
        SupabaseConfig.client?.auth.currentUser == null) {
      await clearSession(signOutSupabase: false);
      return const SessionRestoreResult();
    }

    await markAppForegrounded();

    switch (role) {
      case 'superadmin':
        return const SessionRestoreResult(screen: AdminShell());
      case 'hospital_admin':
        Map<String, dynamic>? hospital;
        final rawJson = prefs.getString(_kHospitalJson);
        if (rawJson != null && rawJson.isNotEmpty) {
          try {
            hospital = Map<String, dynamic>.from(
              jsonDecode(rawJson) as Map,
            );
          } catch (_) {}
        }
        hospital ??= PortalRegistry.instance.findHospitalByEmail(email);
        if (hospital == null || hospital['status'] != 'Active') {
          await clearSession();
          return const SessionRestoreResult();
        }
        return SessionRestoreResult(
          screen: HospitalAdminShell(hospital: hospital),
        );
      case 'doctor':
        final doctorScreen = await resolveDoctorScreen(
          email: email,
          fullName: fullName,
        );
        return SessionRestoreResult(screen: doctorScreen);
      default:
        return const SessionRestoreResult(screen: PatientShell());
    }
  }
}
