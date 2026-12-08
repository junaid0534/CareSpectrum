/// Represents a single medicine entry on a digital E-Prescription.
class PrescribedMedicine {
  final String id;
  final String name;
  final String form; // Tab, Cap, Inj, Syr
  final String dosage;
  final String frequency; // OD, BD, TDS, SOS
  final String timing; // After Meals, Before Meals
  final String duration;
  final String instructions;
  final bool isFromPreviousRx;

  const PrescribedMedicine({
    required this.id,
    required this.name,
    required this.form,
    required this.dosage,
    required this.frequency,
    required this.timing,
    required this.duration,
    this.instructions = '',
    this.isFromPreviousRx = false,
  });

  PrescribedMedicine copyWith({
    String? id,
    String? name,
    String? form,
    String? dosage,
    String? frequency,
    String? timing,
    String? duration,
    String? instructions,
    bool? isFromPreviousRx,
  }) {
    return PrescribedMedicine(
      id: id ?? this.id,
      name: name ?? this.name,
      form: form ?? this.form,
      dosage: dosage ?? this.dosage,
      frequency: frequency ?? this.frequency,
      timing: timing ?? this.timing,
      duration: duration ?? this.duration,
      instructions: instructions ?? this.instructions,
      isFromPreviousRx: isFromPreviousRx ?? this.isFromPreviousRx,
    );
  }

  /// Formats the medicine into a structured summary string for Supabase storage.
  String toRecordLine() {
    final note = instructions.trim().isNotEmpty ? ' (${instructions.trim()})' : '';
    return '$form. $name — $dosage • $frequency • $timing • $duration$note';
  }

  /// Parses a saved medication line from `medical_records.details` back into an editable item.
  static PrescribedMedicine? tryParse(
    String rawLine, {
    required int index,
    bool fromPrevious = true,
  }) {
    final trimmed = rawLine.trim();
    if (trimmed.isEmpty || trimmed.startsWith('Advice:')) return null;

    final dashParts = trimmed.split('—');
    final left = dashParts.first.trim();
    final right = dashParts.length > 1 ? dashParts.sublist(1).join('—').trim() : '';

    String form = RxTemplates.forms.first;
    String name = left;
    final formMatch = RegExp(r'^(Tab|Cap|Inj|Syr)\.\s*(.+)$', caseSensitive: false)
        .firstMatch(left);
    if (formMatch != null) {
      final matchedForm = formMatch.group(1)!.toLowerCase();
      form = RxTemplates.forms.firstWhere(
        (f) => f.toLowerCase() == matchedForm,
        orElse: () => RxTemplates.forms.first,
      );
      name = formMatch.group(2)!.trim();
    }

    String dosage = RxTemplates.defaultDosageForForm(form);
    String frequency = RxTemplates.frequencies[1];
    String timing = RxTemplates.timings.first;
    String duration = RxTemplates.durations[1];
    String instructions = '';

    if (right.isNotEmpty) {
      final dotParts = right.split('•').map((e) => e.trim()).toList();
      if (dotParts.isNotEmpty && dotParts[0].isNotEmpty) {
        dosage = dotParts[0];
      }
      if (dotParts.length >= 2 && dotParts[1].isNotEmpty) {
        frequency = dotParts[1];
      }
      if (dotParts.length >= 3 && dotParts[2].isNotEmpty) {
        timing = dotParts[2];
      }
      if (dotParts.length >= 4 && dotParts[3].isNotEmpty) {
        final durPart = dotParts[3];
        final noteMatch = RegExp(r'^(.+?)\s*\((.+)\)$').firstMatch(durPart);
        if (noteMatch != null) {
          duration = noteMatch.group(1)!.trim();
          instructions = noteMatch.group(2)!.trim();
        } else {
          duration = durPart;
        }
      }
    }

    return PrescribedMedicine(
      id: 'PREV-$index-${DateTime.now().millisecondsSinceEpoch}',
      name: name,
      form: form,
      dosage: dosage,
      frequency: frequency,
      timing: timing,
      duration: duration,
      instructions: instructions,
      isFromPreviousRx: fromPrevious,
    );
  }
}

/// Shared form, schedule, and precaution options for the E-Prescription builder.
class RxTemplates {
  static const List<String> forms = ['Tab', 'Cap', 'Syr', 'Inj'];

  static const List<String> frequencies = [
    'OD (1-0-0)',
    'BD (1-0-1)',
    'TDS (1-1-1)',
    'QID (1-1-1-1)',
    'SOS (As needed)',
  ];

  static const List<String> timings = [
    'After Meals',
    'Before Meals',
    'With Meals',
    'At Bedtime',
  ];

  static const List<String> durations = [
    '3 Days',
    '5 Days',
    '7 Days',
    '10 Days',
    '14 Days',
  ];

  static const List<String> allAdvices = [
    'Keep dressing clean & dry',
    'Report fever > 100.4°F',
    'Adequate fluid intake',
    'Follow-up after course',
  ];

  /// Returns an automatic quantity/unit string matching the chosen [form].
  static String defaultDosageForForm(String form, {String currentText = ''}) {
    final qtyMatch = RegExp(r'^\s*(\d+)').firstMatch(currentText);
    final qty = int.tryParse(qtyMatch?.group(1) ?? '') ?? 1;
    final safeQty = qty > 0 ? qty : 1;

    switch (form) {
      case 'Cap':
        return '$safeQty ${safeQty == 1 ? "Capsule" : "Capsules"}';
      case 'Syr':
        return '$safeQty ${safeQty == 1 ? "Spoon" : "Spoons"} (${safeQty * 5} ml)';
      case 'Inj':
        return '$safeQty ${safeQty == 1 ? "Injection" : "Injections"}';
      case 'Tab':
      default:
        return '$safeQty ${safeQty == 1 ? "Tablet" : "Tablets"}';
    }
  }
}
