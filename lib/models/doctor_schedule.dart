import 'package:flutter/material.dart';

/// Per-practice-mode ('Hospital OPD' or 'Telehealth') schedule settings.
class DoctorModeSchedule {
  final Set<String> workingDays;
  final bool morningEnabled;
  final int morningStartMinutes;
  final int morningEndMinutes;
  final bool eveningEnabled;
  final int eveningStartMinutes;
  final int eveningEndMinutes;
  final int slotDuration;
  final Set<String> blockedSlots;

  const DoctorModeSchedule({
    required this.workingDays,
    required this.morningEnabled,
    required this.morningStartMinutes,
    required this.morningEndMinutes,
    required this.eveningEnabled,
    required this.eveningStartMinutes,
    required this.eveningEndMinutes,
    required this.slotDuration,
    required this.blockedSlots,
  });

  static const List<String> allWeekdays = [
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  factory DoctorModeSchedule.defaults() {
    return const DoctorModeSchedule(
      workingDays: {'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'},
      morningEnabled: true,
      morningStartMinutes: 9 * 60,
      morningEndMinutes: 13 * 60,
      eveningEnabled: true,
      eveningStartMinutes: 17 * 60,
      eveningEndMinutes: 21 * 60,
      slotDuration: 30,
      blockedSlots: {},
    );
  }

  factory DoctorModeSchedule.fromJson(Map<String, dynamic>? json) {
    if (json == null) return DoctorModeSchedule.defaults();
    final rawDays = json['working_days'];
    final days = rawDays is List
        ? rawDays.map((e) => e.toString()).toSet()
        : {'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'};
    final rawBlocked = json['blocked_slots'];
    final blocked = rawBlocked is List
        ? rawBlocked.map((e) => e.toString().trim()).toSet()
        : <String>{};

    return DoctorModeSchedule(
      workingDays: days,
      morningEnabled: json['morning_enabled'] != false,
      morningStartMinutes:
          (json['morning_start_min'] as num?)?.toInt() ?? 9 * 60,
      morningEndMinutes:
          (json['morning_end_min'] as num?)?.toInt() ?? 13 * 60,
      eveningEnabled: json['evening_enabled'] != false,
      eveningStartMinutes:
          (json['evening_start_min'] as num?)?.toInt() ?? 17 * 60,
      eveningEndMinutes:
          (json['evening_end_min'] as num?)?.toInt() ?? 21 * 60,
      slotDuration: ((json['slot_duration'] as num?)?.toInt() ?? 30)
          .clamp(10, 60),
      blockedSlots: blocked,
    );
  }

  Map<String, dynamic> toJson() => {
        'working_days': workingDays.toList(),
        'morning_enabled': morningEnabled,
        'morning_start_min': morningStartMinutes,
        'morning_end_min': morningEndMinutes,
        'evening_enabled': eveningEnabled,
        'evening_start_min': eveningStartMinutes,
        'evening_end_min': eveningEndMinutes,
        'slot_duration': slotDuration,
        'blocked_slots': blockedSlots.toList(),
      };

  DoctorModeSchedule copyWith({
    Set<String>? workingDays,
    bool? morningEnabled,
    int? morningStartMinutes,
    int? morningEndMinutes,
    bool? eveningEnabled,
    int? eveningStartMinutes,
    int? eveningEndMinutes,
    int? slotDuration,
    Set<String>? blockedSlots,
  }) {
    return DoctorModeSchedule(
      workingDays: workingDays ?? Set<String>.from(this.workingDays),
      morningEnabled: morningEnabled ?? this.morningEnabled,
      morningStartMinutes: morningStartMinutes ?? this.morningStartMinutes,
      morningEndMinutes: morningEndMinutes ?? this.morningEndMinutes,
      eveningEnabled: eveningEnabled ?? this.eveningEnabled,
      eveningStartMinutes: eveningStartMinutes ?? this.eveningStartMinutes,
      eveningEndMinutes: eveningEndMinutes ?? this.eveningEndMinutes,
      slotDuration: slotDuration ?? this.slotDuration,
      blockedSlots: blockedSlots ?? Set<String>.from(this.blockedSlots),
    );
  }

  TimeOfDay get morningStart => TimeOfDay(
        hour: morningStartMinutes ~/ 60,
        minute: morningStartMinutes % 60,
      );

  TimeOfDay get morningEnd => TimeOfDay(
        hour: morningEndMinutes ~/ 60,
        minute: morningEndMinutes % 60,
      );

  TimeOfDay get eveningStart => TimeOfDay(
        hour: eveningStartMinutes ~/ 60,
        minute: eveningStartMinutes % 60,
      );

  TimeOfDay get eveningEnd => TimeOfDay(
        hour: eveningEndMinutes ~/ 60,
        minute: eveningEndMinutes % 60,
      );

  static int toMinutes(TimeOfDay t) => t.hour * 60 + t.minute;

  static String formatMinutes(int totalMinutes) {
    final normalized = totalMinutes.clamp(0, 23 * 60 + 59);
    final hour24 = normalized ~/ 60;
    final minute = normalized % 60;
    final hour12 = hour24 == 0 ? 12 : (hour24 > 12 ? hour24 - 12 : hour24);
    final period = hour24 >= 12 ? 'PM' : 'AM';
    return '${hour12.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')} $period';
  }

  bool isWorkingDay(DateTime date) {
    final dayAbbr = allWeekdays[date.weekday - 1];
    return workingDays.contains(dayAbbr);
  }

  /// Parses `'09:30 AM'` or `'07:45 PM'` into a local [DateTime] on [date].
  static DateTime parseSlotDateTime(DateTime date, String slot) {
    final parts = slot.trim().split(' ');
    final hm = parts[0].split(':');
    int hour = int.parse(hm[0]);
    final int minute = int.parse(hm[1]);
    final period = parts.length > 1 ? parts[1].toUpperCase() : 'AM';
    if (period == 'PM' && hour != 12) hour += 12;
    if (period == 'AM' && hour == 12) hour = 0;
    return DateTime(date.year, date.month, date.day, hour, minute);
  }

  /// Returns true if [slot] on [date] has already passed compared to [DateTime.now].
  static bool isSlotInPast(DateTime date, String slot) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final selectedDay = DateTime(date.year, date.month, date.day);
    if (selectedDay.isAfter(today)) return false;
    return !parseSlotDateTime(date, slot).isAfter(now);
  }

  /// Returns open (unblocked, non-past) slots grouped into Morning/Evening sessions for [date].
  Map<String, List<String>> visibleGroupedOpenSlots(DateTime date) {
    if (!isWorkingDay(date)) return const {};
    final grouped = generateGroupedOpenSlots();
    final filtered = <String, List<String>>{};
    for (final entry in grouped.entries) {
      final visible =
          entry.value.where((t) => !isSlotInPast(date, t)).toList();
      if (visible.isNotEmpty) {
        filtered[entry.key] = visible;
      }
    }
    return filtered;
  }

  List<String> _slotsInRange(int startMin, int endMin) {
    if (slotDuration <= 0 || endMin <= startMin) return const [];
    final List<String> list = [];
    for (int m = startMin; m + slotDuration <= endMin; m += slotDuration) {
      list.add(formatMinutes(m));
    }
    return list;
  }

  /// Generates all slots (before filtering blocked slots) in chronological order.
  List<String> generateAllSlots() {
    final Set<String> seen = {};
    final List<String> all = [];
    for (final slot in [...generateMorningSlots(), ...generateEveningSlots()]) {
      if (seen.add(slot)) {
        all.add(slot);
      }
    }
    return all;
  }

  /// Generates open (unblocked) slots grouped strictly by the doctor's shifts:
  /// `Morning Session` and `Evening Session`.
  Map<String, List<String>> generateGroupedOpenSlots() {
    final Set<String> seen = {};
    final morning = <String>[];
    for (final slot in generateMorningSlots()) {
      if (!blockedSlots.contains(slot) && seen.add(slot)) {
        morning.add(slot);
      }
    }

    final evening = <String>[];
    for (final slot in generateEveningSlots()) {
      if (!blockedSlots.contains(slot) && seen.add(slot)) {
        evening.add(slot);
      }
    }

    return {
      if (morning.isNotEmpty) 'Morning Session': morning,
      if (evening.isNotEmpty) 'Evening Session': evening,
    };
  }

  /// Convenience list of unblocked slots in morning or evening range for doctor preview.
  List<String> generateMorningSlots() =>
      morningEnabled ? _slotsInRange(morningStartMinutes, morningEndMinutes) : const [];

  List<String> generateEveningSlots() =>
      eveningEnabled ? _slotsInRange(eveningStartMinutes, eveningEndMinutes) : const [];
}

/// Complete OPD & Telehealth schedule configuration saved per doctor in Supabase.
class DoctorScheduleConfig {
  final DoctorModeSchedule hospital;
  final DoctorModeSchedule telehealth;
  final int inPersonFee;
  final int videoFee;

  const DoctorScheduleConfig({
    required this.hospital,
    required this.telehealth,
    required this.inPersonFee,
    required this.videoFee,
  });

  factory DoctorScheduleConfig.defaults({int defaultFee = 2500}) {
    return DoctorScheduleConfig(
      hospital: DoctorModeSchedule.defaults(),
      telehealth: DoctorModeSchedule.defaults(),
      inPersonFee: defaultFee,
      videoFee: defaultFee > 500 ? defaultFee - 500 : defaultFee,
    );
  }

  factory DoctorScheduleConfig.fromJson(
    dynamic raw, {
    int fallbackFee = 2500,
  }) {
    if (raw is! Map) {
      return DoctorScheduleConfig.defaults(defaultFee: fallbackFee);
    }
    final map = Map<String, dynamic>.from(raw);
    return DoctorScheduleConfig(
      hospital: DoctorModeSchedule.fromJson(
        map['hospital'] is Map
            ? Map<String, dynamic>.from(map['hospital'] as Map)
            : null,
      ),
      telehealth: DoctorModeSchedule.fromJson(
        map['telehealth'] is Map
            ? Map<String, dynamic>.from(map['telehealth'] as Map)
            : null,
      ),
      inPersonFee: (map['in_person_fee'] as num?)?.toInt() ?? fallbackFee,
      videoFee: (map['video_fee'] as num?)?.toInt() ??
          (fallbackFee > 500 ? fallbackFee - 500 : fallbackFee),
    );
  }

  Map<String, dynamic> toJson() => {
        'hospital': hospital.toJson(),
        'telehealth': telehealth.toJson(),
        'in_person_fee': inPersonFee,
        'video_fee': videoFee,
      };

  DoctorModeSchedule forMode(String consultMode) {
    return consultMode.toLowerCase().contains('tele') ? telehealth : hospital;
  }

  int feeForMode(String consultMode) {
    return consultMode.toLowerCase().contains('tele') ? videoFee : inPersonFee;
  }
}
