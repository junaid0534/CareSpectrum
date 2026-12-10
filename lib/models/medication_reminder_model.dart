class MedicationReminder {
  final String id;
  final String name;
  final String type; // Tablet, Capsule, Syrup, Injection
  final String dosage; // 1 tab, 5ml
  final String time; // 08:00 AM
  final String timeOfDay; // Morning, Afternoon, Evening, Night
  final String mealInstruction; // After Food, Before Food, Empty Stomach
  final int colorValue;
  final int stockLeft;
  final int totalStock;
  final String? sourceRecordId;
  final DateTime? createdAt;
  bool isTaken;
  String? takenTime;

  MedicationReminder({
    required this.id,
    required this.name,
    required this.type,
    required this.dosage,
    required this.time,
    required this.timeOfDay,
    required this.mealInstruction,
    required this.colorValue,
    this.stockLeft = 20,
    this.totalStock = 30,
    this.sourceRecordId,
    this.createdAt,
    this.isTaken = false,
    this.takenTime,
  });

  factory MedicationReminder.fromSupabase(Map<String, dynamic> row) {
    return MedicationReminder(
      id: (row['id'] ?? '').toString(),
      name: (row['name'] as String? ?? 'Medicine').trim(),
      type: (row['type'] as String? ?? 'Tablet').trim(),
      dosage: (row['dosage'] as String? ?? '1 Tablet').trim(),
      time: (row['dose_time'] as String? ?? '08:00 AM').trim(),
      timeOfDay: (row['time_of_day'] as String? ?? 'Morning').trim(),
      mealInstruction: (row['meal_instruction'] as String? ?? 'After Food').trim(),
      colorValue: (row['color_value'] as num?)?.toInt() ?? 0xFF0284C7,
      stockLeft: (row['stock_left'] as num?)?.toInt() ?? 14,
      totalStock: (row['total_stock'] as num?)?.toInt() ?? 14,
      sourceRecordId: row['source_record_id']?.toString(),
      createdAt: row['created_at'] != null
          ? DateTime.tryParse(row['created_at'].toString())?.toLocal()
          : null,
      isTaken: row['is_taken'] == true,
      takenTime: row['taken_time']?.toString(),
    );
  }

  static String dateKey(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  static String formatClockTime(DateTime dateTime) {
    final h24 = dateTime.hour;
    final period = h24 >= 12 ? 'PM' : 'AM';
    final h12 = h24 % 12 == 0 ? 12 : h24 % 12;
    final min = dateTime.minute.toString().padLeft(2, '0');
    return '${h12.toString().padLeft(2, '0')}:$min $period';
  }

  /// Checks whether this dose was recorded as taken on [date].
  /// Supports `YYYY-MM-DD|hh:mm AM` format as well as legacy unlabeled strings (treated as today).
  bool isTakenOnDate(DateTime date) {
    if (!isTaken) return false;
    final raw = takenTime?.trim() ?? '';
    final pipeIdx = raw.indexOf('|');
    if (pipeIdx == 10) {
      return raw.substring(0, 10) == dateKey(date);
    }
    final now = DateTime.now();
    return dateKey(date) == dateKey(now);
  }

  /// Returns human-readable taken clock time without internal date prefix.
  String? get formattedTakenTime {
    final raw = takenTime?.trim();
    if (raw == null || raw.isEmpty) return null;
    final pipeIdx = raw.indexOf('|');
    if (pipeIdx != -1 && pipeIdx + 1 < raw.length) {
      return raw.substring(pipeIdx + 1).trim();
    }
    return raw;
  }

  /// Chronological minutes from midnight for sorting doses in a day.
  int get doseSortMinutes {
    final match = RegExp(r'^(\d{1,2}):(\d{2})\s*(AM|PM)$', caseSensitive: false)
        .firstMatch(time.trim());
    if (match == null) return 9999;
    var hour = int.tryParse(match.group(1) ?? '') ?? 0;
    final min = int.tryParse(match.group(2) ?? '') ?? 0;
    final ampm = (match.group(3) ?? '').toUpperCase();
    if (ampm == 'AM' && hour == 12) hour = 0;
    if (ampm == 'PM' && hour != 12) hour += 12;
    return hour * 60 + min;
  }

  MedicationReminder copyWith({
    String? id,
    String? name,
    String? type,
    String? dosage,
    String? time,
    String? timeOfDay,
    String? mealInstruction,
    int? colorValue,
    int? stockLeft,
    int? totalStock,
    String? sourceRecordId,
    DateTime? createdAt,
    bool? isTaken,
    String? takenTime,
  }) {
    return MedicationReminder(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      dosage: dosage ?? this.dosage,
      time: time ?? this.time,
      timeOfDay: timeOfDay ?? this.timeOfDay,
      mealInstruction: mealInstruction ?? this.mealInstruction,
      colorValue: colorValue ?? this.colorValue,
      stockLeft: stockLeft ?? this.stockLeft,
      totalStock: totalStock ?? this.totalStock,
      sourceRecordId: sourceRecordId ?? this.sourceRecordId,
      createdAt: createdAt ?? this.createdAt,
      isTaken: isTaken ?? this.isTaken,
      takenTime: takenTime ?? this.takenTime,
    );
  }
}
