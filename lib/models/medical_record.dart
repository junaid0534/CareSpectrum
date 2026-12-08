class MedicalRecord {
  final String id;
  final String title;
  final String category; // 'Prescriptions', 'Lab Reports', 'Surgical', 'Vitals'
  final String doctorOrLab;
  final String date;
  final String fileSize;
  final String summary;
  final List<String> details;

  const MedicalRecord({
    required this.id,
    required this.title,
    required this.category,
    required this.doctorOrLab,
    required this.date,
    required this.fileSize,
    required this.summary,
    required this.details,
  });

  /// Builds a [MedicalRecord] from a Supabase `medical_records` table row.
  factory MedicalRecord.fromSupabase(Map<String, dynamic> row) {
    final rawDetails = row['details'];
    final List<String> parsedDetails = rawDetails is List
        ? rawDetails.map((e) => e.toString()).toList()
        : const <String>[];

    return MedicalRecord(
      id: (row['id'] ?? '').toString(),
      title: (row['title'] as String? ?? 'Clinical Record').trim(),
      category: (row['category'] as String? ?? 'Prescriptions').trim(),
      doctorOrLab: (row['doctor_or_lab'] as String? ?? 'CareSpectrum').trim(),
      date: (row['record_date'] as String? ?? '').trim(),
      fileSize: (row['file_size'] as String? ?? 'E-Rx Verified').trim(),
      summary: (row['summary'] as String? ?? '').trim(),
      details: parsedDetails,
    );
  }
}