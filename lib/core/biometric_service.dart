import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'app_colors.dart';

/// Manages native fingerprint / biometric login and encrypted credential storage.
/// Enabled or disabled explicitly from the user's Profile settings.
class BiometricService {
  BiometricService._();
  static final BiometricService instance = BiometricService._();

  static const String _kPrefEnabled = 'cs_biometric_enabled';
  static const String _kSecEmail = 'cs_bio_email';
  static const String _kSecPassword = 'cs_bio_password';

  final LocalAuthentication _localAuth = LocalAuthentication();
  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage();

  String? _memoryEmail;
  String? _memoryPassword;

  /// Keeps credentials only in RAM for the current launch so enabling biometrics
  /// from Profile works seamlessly without re-typing the password.
  void cacheLoginCredentialsInMemory({
    required String email,
    required String password,
  }) {
    _memoryEmail = email.trim().toLowerCase();
    _memoryPassword = password;
  }

  void clearMemoryCredentials() {
    _memoryEmail = null;
    _memoryPassword = null;
  }

  Future<bool> isDeviceBiometricAvailable() async {
    if (kIsWeb) return false;
    try {
      final canCheck = await _localAuth.canCheckBiometrics;
      final isSupported = await _localAuth.isDeviceSupported();
      if (!canCheck || !isSupported) return false;
      final enrolled = await _localAuth.getAvailableBiometrics();
      return enrolled.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  Future<bool> isBiometricEnabled() async {
    if (kIsWeb) return false;
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_kPrefEnabled) ?? false;
  }

  Future<String?> getLinkedEmail() async {
    if (kIsWeb) return null;
    try {
      return await _secureStorage.read(key: _kSecEmail);
    } catch (_) {
      return null;
    }
  }

  Future<bool> canSignInWithBiometrics() async {
    if (kIsWeb) return false;
    try {
      final enabled = await isBiometricEnabled();
      if (!enabled) return false;
      final available = await isDeviceBiometricAvailable();
      if (!available) return false;
      final email = await _secureStorage.read(key: _kSecEmail);
      final password = await _secureStorage.read(key: _kSecPassword);
      return email != null &&
          email.isNotEmpty &&
          password != null &&
          password.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  /// Keeps stored biometric password in sync when signing in manually with the linked email.
  Future<void> syncIfLinkedEmail({
    required String email,
    required String password,
  }) async {
    if (kIsWeb) return;
    try {
      if (!(await isBiometricEnabled())) return;
      final linked = await _secureStorage.read(key: _kSecEmail);
      if (linked != null && linked == email.trim().toLowerCase()) {
        await _secureStorage.write(key: _kSecPassword, value: password);
      }
    } catch (_) {}
  }

  Future<({bool success, bool canceled, String? error})> enableBiometrics({
    required String email,
    String? passwordOverride,
  }) async {
    if (kIsWeb) {
      return (
        success: false,
        canceled: false,
        error: 'Fingerprint login is only available on mobile devices.',
      );
    }

    final available = await isDeviceBiometricAvailable();
    if (!available) {
      return (
        success: false,
        canceled: false,
        error: 'No fingerprint or biometric unlock is set up on this device.',
      );
    }

    final normalized = email.trim().toLowerCase();
    final pwd = (passwordOverride != null && passwordOverride.isNotEmpty)
        ? passwordOverride
        : (_memoryEmail == normalized ? _memoryPassword : null);

    if (pwd == null || pwd.isEmpty) {
      return (success: false, canceled: false, error: 'NEEDS_PASSWORD');
    }

    try {
      final ok = await _localAuth.authenticate(
        localizedReason: 'Scan your fingerprint to enable quick CareSpectrum sign-in',
        biometricOnly: true,
        persistAcrossBackgrounding: true,
      );
      if (!ok) {
        return (success: false, canceled: true, error: null);
      }

      await _secureStorage.write(key: _kSecEmail, value: normalized);
      await _secureStorage.write(key: _kSecPassword, value: pwd);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_kPrefEnabled, true);
      cacheLoginCredentialsInMemory(email: normalized, password: pwd);

      return (success: true, canceled: false, error: null);
    } on LocalAuthException catch (e) {
      final canceled = e.code == LocalAuthExceptionCode.userCanceled ||
          e.code == LocalAuthExceptionCode.systemCanceled;
      return (
        success: false,
        canceled: canceled,
        error: canceled ? null : (e.description ?? 'Biometric verification failed.'),
      );
    } on PlatformException catch (e) {
      return (
        success: false,
        canceled: false,
        error: e.message ?? 'Biometric verification failed.',
      );
    } catch (e) {
      return (success: false, canceled: false, error: e.toString());
    }
  }

  Future<void> disableBiometrics() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kPrefEnabled, false);
    if (kIsWeb) return;
    try {
      await _secureStorage.delete(key: _kSecEmail);
      await _secureStorage.delete(key: _kSecPassword);
    } catch (_) {}
  }

  Future<({bool authenticated, bool canceled, String? email, String? password, String? error})>
      authenticateAndGetCredentials() async {
    if (!await canSignInWithBiometrics()) {
      return (
        authenticated: false,
        canceled: false,
        email: null,
        password: null,
        error: 'Fingerprint login is not enabled on this device.',
      );
    }

    try {
      final ok = await _localAuth.authenticate(
        localizedReason: 'Verify your fingerprint to sign in to CareSpectrum',
        biometricOnly: true,
        persistAcrossBackgrounding: true,
      );
      if (!ok) {
        return (
          authenticated: false,
          canceled: true,
          email: null,
          password: null,
          error: null,
        );
      }

      final email = await _secureStorage.read(key: _kSecEmail);
      final password = await _secureStorage.read(key: _kSecPassword);
      if (email == null || email.isEmpty || password == null || password.isEmpty) {
        return (
          authenticated: false,
          canceled: false,
          email: null,
          password: null,
          error: 'Saved fingerprint credentials were not found. Sign in with password.',
        );
      }
      return (
        authenticated: true,
        canceled: false,
        email: email,
        password: password,
        error: null,
      );
    } on LocalAuthException catch (e) {
      final canceled = e.code == LocalAuthExceptionCode.userCanceled ||
          e.code == LocalAuthExceptionCode.systemCanceled;
      return (
        authenticated: false,
        canceled: canceled,
        email: null,
        password: null,
        error: canceled ? null : (e.description ?? 'Fingerprint authentication failed.'),
      );
    } on PlatformException catch (e) {
      return (
        authenticated: false,
        canceled: false,
        email: null,
        password: null,
        error: e.message ?? 'Fingerprint authentication failed.',
      );
    } catch (e) {
      return (
        authenticated: false,
        canceled: false,
        email: null,
        password: null,
        error: e.toString(),
      );
    }
  }

  /// Shared UI flow for toggling Fingerprint Login ON/OFF from Profile screens.
  /// Returns the resulting enabled state.
  Future<bool> toggleFromProfile(
    BuildContext context, {
    required bool enable,
    required String email,
  }) async {
    if (!enable) {
      await disableBiometrics();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Fingerprint login disabled'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      return false;
    }

    final available = await isDeviceBiometricAvailable();
    if (!available) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'No fingerprint or biometric lock is available on this device.',
            ),
            behavior: SnackBarBehavior.floating,
            backgroundColor: AppColors.warning,
          ),
        );
      }
      return false;
    }

    var res = await enableBiometrics(email: email);
    if (res.error == 'NEEDS_PASSWORD') {
      if (!context.mounted) return false;
      final password = await _promptPasswordForLinking(context, email);
      if (password == null || password.isEmpty) {
        return false;
      }
      res = await enableBiometrics(
        email: email,
        passwordOverride: password,
      );
    }

    if (!context.mounted) return res.success;

    if (res.success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Fingerprint login enabled for $email'),
          behavior: SnackBarBehavior.floating,
          backgroundColor: const Color(0xFF10B981),
        ),
      );
      return true;
    }

    if (!res.canceled && res.error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(res.error!),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.error,
        ),
      );
    }
    return false;
  }

  Future<String?> _promptPasswordForLinking(
    BuildContext context,
    String email,
  ) async {
    final pwdCtrl = TextEditingController();
    bool obscure = true;
    try {
      return await showDialog<String>(
        context: context,
        builder: (dialogCtx) => StatefulBuilder(
          builder: (ctx, setDialogState) => AlertDialog(
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
            title: const Row(
              children: [
                Icon(
                  Icons.fingerprint_rounded,
                  color: AppColors.primary,
                  size: 22,
                ),
                SizedBox(width: 8),
                Text(
                  'Enable Fingerprint',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Confirm your password for $email to link fingerprint login.',
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: pwdCtrl,
                  obscureText: obscure,
                  autofocus: true,
                  decoration: InputDecoration(
                    hintText: 'Enter account password',
                    prefixIcon: const Icon(Icons.lock_outline_rounded, size: 18),
                    suffixIcon: IconButton(
                      icon: Icon(
                        obscure
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                        size: 18,
                      ),
                      onPressed: () =>
                          setDialogState(() => obscure = !obscure),
                    ),
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogCtx),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () {
                  final val = pwdCtrl.text;
                  if (val.isEmpty) return;
                  Navigator.pop(dialogCtx, val);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                ),
                child: const Text('Verify'),
              ),
            ],
          ),
        ),
      );
    } finally {
      pwdCtrl.dispose();
    }
  }
}
