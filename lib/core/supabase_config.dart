import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Central Supabase configuration & initialization helper.
/// Provide SUPABASE_URL and SUPABASE_ANON_KEY via --dart-define or paste them below.
class SupabaseConfig {
  static const String url = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://owbnzorwgpuhtnafxchp.supabase.co',
  );

  static const String anonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue:
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Im93Ym56b3J3Z3B1aHRuYWZ4Y2hwIiwicm9sZSI6ImFub24iLCJpYXQiOjE3ODM2MTIzMzgsImV4cCI6MjA5OTE4ODMzOH0.XIweCPX0FvFnMQh04hzn_PRkv1ahqEl4UVwFJPUZiK4',
  );

  static bool _initialized = false;

  static bool get isConfigured =>
      url.startsWith('https://') &&
      !url.contains('YOUR_SUPABASE_PROJECT_URL') &&
      anonKey.isNotEmpty &&
      !anonKey.contains('YOUR_SUPABASE_ANON_KEY');

  static bool get isReady => _initialized && isConfigured;

  static SupabaseClient? get client =>
      isReady ? Supabase.instance.client : null;

  static Future<void> initialize() async {
    if (!isConfigured) {
      debugPrint(
        'CareSpectrum: Supabase keys not set yet; running in local demo mode.',
      );
      return;
    }

    await Supabase.initialize(
      url: url,
      publishableKey: anonKey,
    );
    _initialized = true;
  }
}
