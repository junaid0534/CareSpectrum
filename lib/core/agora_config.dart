/// Agora RTC configuration for CareSpectrum real-time video consultations.
class AgoraConfig {
  AgoraConfig._();

  /// Agora Project App ID from console.agora.io (`CareSpectrum` project).
  static const String appId = '8b3b4a0d879e4baab7dc9fcd65dbb822';

  /// Temporary tokens generated for channel `demo-channel`.
  static const int doctorUid = 1001;
  static const String doctorTempToken =
      '007eJxTYMgQTI2/XbX40lnWVx0r5hWonOINeKKs8EPkz9l/qRuu8yopMFgkGSeZJBqkWJhbppokJSYmmackW6Ylp5iZpiQlWRgZ5QhIZzcEMjLkyE1lYGJgBEMQn4chJTU3Xzc5IzEvLzWHASoHkmFhMDQwMAQA2EskcQ==';

  static const int patientUid = 1002;
  static const String patientTempToken =
      '007eJxTYPgfOp+DZcnCgNwKjyep+f/Zu5wFjN6u/8z559beaAaV68IKDBZJxkkmiQYpFuaWqSZJiYlJ5inJlmnJKWamKUlJFkZGGwSlsxsCGRn628KZmRgYwRDE52FISc3N103OSMzLS81hYGCCy7AwGBoYGAEAda0jyA==';

  /// Default fallback token (Doctor UID 1001).
  static const String tempToken = doctorTempToken;

  /// When testing with a single-channel Temp Token, set the matching channel name here.
  /// Leave empty to isolate every appointment into its own room (`cs_appt_<id>`).
  static const String fixedChannelOverride = 'demo-channel';

  /// Builds a deterministic Agora-safe channel ID (<= 64 ASCII chars) for an appointment.
  static String channelNameFor({
    String? appointmentId,
    String fallback = 'demo',
  }) {
    if (fixedChannelOverride.trim().isNotEmpty) {
      return fixedChannelOverride.trim();
    }
    final raw = (appointmentId != null && appointmentId.trim().isNotEmpty)
        ? appointmentId.trim()
        : fallback.trim();
    final safe = raw.replaceAll(RegExp(r'[^a-zA-Z0-9_]'), '');
    final suffix = safe.isEmpty ? 'room' : safe;
    final full = 'cs_appt_$suffix';
    return full.length > 64 ? full.substring(0, 64) : full;
  }
}
