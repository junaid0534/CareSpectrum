/// Agora RTC configuration for CareSpectrum real-time video consultations.
class AgoraConfig {
  AgoraConfig._();

  /// Agora Project App ID from console.agora.io (`CareSpectrum` project).
  static const String appId = '8b3b4a0d879e4baab7dc9fcd65dbb822';

  /// Optional temporary token if your Agora project enforces token auth.
  /// Leave empty when using Agora App ID-only (Testing) mode.
  static const String tempToken =
      '007eJxTYNAzv5XNJOjkeofr6+XvnkUvZxVp7jr3J9ucuf7dhSnWDLIKDBZJxkkmiQYpFuaWqSZJiYlJ5inJlmnJKWamKUlJFkZGJ0TEsxsCGRlW/b/OwsTACIYgPg9DSmpuvm5yRmJeXmoOAwMTXIaFwdDAwBAAoiYk5Q==';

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
