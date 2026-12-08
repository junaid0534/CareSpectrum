import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../models/medical_record.dart';
import '../screens/doctor/prescription/rx_models.dart';

/// Generates, previews/prints, and shares clean A4 E-Prescription PDF documents.
class RxPdfGenerator {
  RxPdfGenerator._();

  static final PdfColor _primary = PdfColor.fromHex('#0284C7');
  static final PdfColor _primaryLight = PdfColor.fromHex('#EFF6FF');
  static final PdfColor _emerald = PdfColor.fromHex('#059669');
  static final PdfColor _emeraldLight = PdfColor.fromHex('#ECFDF5');
  static final PdfColor _ink = PdfColor.fromHex('#0F172A');
  static final PdfColor _muted = PdfColor.fromHex('#475569');
  static final PdfColor _border = PdfColor.fromHex('#CBD5E1');
  static final PdfColor _surfaceBg = PdfColor.fromHex('#F8FAFC');

  /// Replaces characters unsupported by standard PDF Helvetica font.
  static String _pdfSafe(String input) {
    return input
        .replaceAll('•', '|')
        .replaceAll('—', '-')
        .replaceAll('–', '-')
        .replaceAll('℞', 'Rx')
        .replaceAll('°', ' deg ')
        .replaceAll('✓', '[Verified]')
        .replaceAll(RegExp(r'[^\x20-\x7E\xA0-\xFF]'), '');
  }

  static String _shortRxCode(String id) {
    final clean = id.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '').toUpperCase();
    if (clean.length >= 8) return 'RX-${clean.substring(0, 8)}';
    if (clean.isNotEmpty) return 'RX-$clean';
    return 'RX-VERIFIED';
  }

  /// Builds a formatted A4 PDF byte payload for [record].
  static Future<Uint8List> buildA4PdfBytes(
    MedicalRecord record, {
    String patientName = 'CareSpectrum Patient',
  }) async {
    final doc = pw.Document(
      title: _pdfSafe(record.title),
      author: _pdfSafe(record.doctorOrLab),
      creator: 'CareSpectrum Digital Health',
    );

    final meds = <PrescribedMedicine>[];
    final advices = <String>[];
    for (var i = 0; i < record.details.length; i++) {
      final line = record.details[i].trim();
      if (line.isEmpty) continue;
      if (line.startsWith('Advice:')) {
        final tip = line.replaceFirst(RegExp(r'^Advice:\s*'), '').trim();
        if (tip.isNotEmpty) advices.add(tip);
      } else {
        final parsed = PrescribedMedicine.tryParse(line, index: i);
        if (parsed != null) meds.add(parsed);
      }
    }

    final rxCode = _shortRxCode(record.id);
    final doctorParts = record.doctorOrLab.split('•');
    final doctorName = _pdfSafe(doctorParts.first.trim());
    final clinicName = doctorParts.length > 1
        ? _pdfSafe(doctorParts.sublist(1).join(' | ').trim())
        : 'CareSpectrum Clinical Network';

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.symmetric(horizontal: 34, vertical: 30),
        header: (context) => _buildHeader(
          doctorName: doctorName,
          clinicName: clinicName,
          rxCode: rxCode,
          issueDate: _pdfSafe(record.date),
          badgeText: _pdfSafe(record.fileSize),
        ),
        footer: (context) => _buildFooter(
          rxCode: rxCode,
          doctorName: doctorName,
          pageNumber: context.pageNumber,
          pagesCount: context.pagesCount,
        ),
        build: (context) => [
          pw.SizedBox(height: 16),
          _buildPatientBanner(
            patientName: _pdfSafe(patientName),
            title: _pdfSafe(record.title),
            summary: _pdfSafe(record.summary),
            issueDate: _pdfSafe(record.date),
          ),
          pw.SizedBox(height: 18),
          pw.Row(
            children: [
              pw.Container(
                padding: const pw.EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 4,
                ),
                decoration: pw.BoxDecoration(
                  color: _primaryLight,
                  borderRadius: pw.BorderRadius.circular(5),
                ),
                child: pw.Text(
                  'Rx',
                  style: pw.TextStyle(
                    fontSize: 14,
                    fontWeight: pw.FontWeight.bold,
                    color: _primary,
                  ),
                ),
              ),
              pw.SizedBox(width: 8),
              pw.Text(
                'PRESCRIBED MEDICATIONS (${meds.length})',
                style: pw.TextStyle(
                  fontSize: 11,
                  fontWeight: pw.FontWeight.bold,
                  letterSpacing: 0.7,
                  color: _ink,
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 10),
          _buildMedicationsTable(meds),
          if (advices.isNotEmpty) ...[
            pw.SizedBox(height: 18),
            _buildAdvicesBox(advices),
          ],
          pw.SizedBox(height: 22),
          _buildVerificationBlock(
            doctorName: doctorName,
            clinicName: clinicName,
            rxCode: rxCode,
            issueDate: _pdfSafe(record.date),
          ),
        ],
      ),
    );

    return doc.save();
  }

  static pw.Widget _buildHeader({
    required String doctorName,
    required String clinicName,
    required String rxCode,
    required String issueDate,
    required String badgeText,
  }) {
    return pw.Column(
      children: [
        pw.Container(
          height: 5,
          color: _primary,
        ),
        pw.SizedBox(height: 12),
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Expanded(
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'CARESPECTRUM DIGITAL CLINIC',
                    style: pw.TextStyle(
                      fontSize: 9,
                      fontWeight: pw.FontWeight.bold,
                      letterSpacing: 1.1,
                      color: _primary,
                    ),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text(
                    doctorName,
                    style: pw.TextStyle(
                      fontSize: 17,
                      fontWeight: pw.FontWeight.bold,
                      color: _ink,
                    ),
                  ),
                  pw.SizedBox(height: 2),
                  pw.Text(
                    clinicName,
                    style: pw.TextStyle(
                      fontSize: 10.5,
                      color: _muted,
                    ),
                  ),
                ],
              ),
            ),
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: [
                pw.Container(
                  padding: const pw.EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: pw.BoxDecoration(
                    color: _emeraldLight,
                    borderRadius: pw.BorderRadius.circular(4),
                  ),
                  child: pw.Text(
                    badgeText.isEmpty ? 'E-Rx Verified' : badgeText,
                    style: pw.TextStyle(
                      fontSize: 9.5,
                      fontWeight: pw.FontWeight.bold,
                      color: _emerald,
                    ),
                  ),
                ),
                pw.SizedBox(height: 6),
                pw.Text(
                  'Rx Ref: $rxCode',
                  style: pw.TextStyle(
                    fontSize: 10,
                    fontWeight: pw.FontWeight.bold,
                    color: _ink,
                  ),
                ),
                pw.SizedBox(height: 2),
                pw.Text(
                  'Date: $issueDate',
                  style: pw.TextStyle(fontSize: 9.5, color: _muted),
                ),
              ],
            ),
          ],
        ),
        pw.SizedBox(height: 10),
        pw.Divider(color: _border, thickness: 1),
      ],
    );
  }

  static pw.Widget _buildPatientBanner({
    required String patientName,
    required String title,
    required String summary,
    required String issueDate,
  }) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        color: _surfaceBg,
        borderRadius: pw.BorderRadius.circular(6),
        border: pw.Border.all(color: _border, width: 0.8),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.RichText(
                text: pw.TextSpan(
                  children: [
                    pw.TextSpan(
                      text: 'Patient: ',
                      style: pw.TextStyle(
                        fontSize: 10,
                        fontWeight: pw.FontWeight.bold,
                        color: _muted,
                      ),
                    ),
                    pw.TextSpan(
                      text: patientName,
                      style: pw.TextStyle(
                        fontSize: 11,
                        fontWeight: pw.FontWeight.bold,
                        color: _ink,
                      ),
                    ),
                  ],
                ),
              ),
              pw.Text(
                'Issued: $issueDate',
                style: pw.TextStyle(fontSize: 9.5, color: _muted),
              ),
            ],
          ),
          pw.SizedBox(height: 6),
          pw.Text(
            title,
            style: pw.TextStyle(
              fontSize: 12,
              fontWeight: pw.FontWeight.bold,
              color: _primary,
            ),
          ),
          if (summary.isNotEmpty) ...[
            pw.SizedBox(height: 3),
            pw.Text(
              summary,
              style: pw.TextStyle(fontSize: 9.5, color: _muted),
            ),
          ],
        ],
      ),
    );
  }

  static pw.Widget _buildMedicationsTable(List<PrescribedMedicine> meds) {
    if (meds.isEmpty) {
      return pw.Container(
        width: double.infinity,
        padding: const pw.EdgeInsets.all(14),
        decoration: pw.BoxDecoration(
          border: pw.Border.all(color: _border, width: 0.8),
          borderRadius: pw.BorderRadius.circular(6),
        ),
        child: pw.Text(
          'No medications listed on this prescription.',
          style: pw.TextStyle(fontSize: 10, color: _muted),
        ),
      );
    }

    return pw.Table(
      border: pw.TableBorder.all(color: _border, width: 0.7),
      columnWidths: const {
        0: pw.FixedColumnWidth(26),
        1: pw.FlexColumnWidth(3.0),
        2: pw.FlexColumnWidth(1.5),
        3: pw.FlexColumnWidth(1.6),
        4: pw.FlexColumnWidth(1.5),
        5: pw.FlexColumnWidth(1.1),
      },
      children: [
        pw.TableRow(
          decoration: pw.BoxDecoration(color: _primaryLight),
          children: [
            _tableHeader('#'),
            _tableHeader('Medicine'),
            _tableHeader('Dosage'),
            _tableHeader('Frequency'),
            _tableHeader('Timing'),
            _tableHeader('Duration'),
          ],
        ),
        ...meds.asMap().entries.map((entry) {
          final idx = entry.key;
          final med = entry.value;
          final isEven = idx.isOdd;
          return pw.TableRow(
            decoration: isEven
                ? pw.BoxDecoration(color: _surfaceBg)
                : const pw.BoxDecoration(),
            children: [
              _tableCell('${idx + 1}', bold: true),
              pw.Padding(
                padding: const pw.EdgeInsets.all(7),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      _pdfSafe('${med.form}. ${med.name}'),
                      style: pw.TextStyle(
                        fontSize: 10,
                        fontWeight: pw.FontWeight.bold,
                        color: _ink,
                      ),
                    ),
                    if (med.instructions.isNotEmpty) ...[
                      pw.SizedBox(height: 2),
                      pw.Text(
                        'Note: ${_pdfSafe(med.instructions)}',
                        style: pw.TextStyle(
                          fontSize: 8.5,
                          fontStyle: pw.FontStyle.italic,
                          color: _muted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              _tableCell(_pdfSafe(med.dosage)),
              _tableCell(_pdfSafe(med.frequency)),
              _tableCell(_pdfSafe(med.timing)),
              _tableCell(_pdfSafe(med.duration)),
            ],
          );
        }),
      ],
    );
  }

  static pw.Widget _tableHeader(String text) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 7, vertical: 7),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          fontSize: 9.5,
          fontWeight: pw.FontWeight.bold,
          color: _primary,
        ),
      ),
    );
  }

  static pw.Widget _tableCell(String text, {bool bold = false}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(7),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          fontSize: 9.5,
          fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
          color: _ink,
        ),
      ),
    );
  }

  static pw.Widget _buildAdvicesBox(List<String> advices) {
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        color: _surfaceBg,
        borderRadius: pw.BorderRadius.circular(6),
        border: pw.Border.all(color: _border, width: 0.8),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            'CLINICAL ADVICE & PRECAUTIONS',
            style: pw.TextStyle(
              fontSize: 9.5,
              fontWeight: pw.FontWeight.bold,
              letterSpacing: 0.6,
              color: _ink,
            ),
          ),
          pw.SizedBox(height: 6),
          ...advices.map(
            (tip) => pw.Padding(
              padding: const pw.EdgeInsets.only(bottom: 3),
              child: pw.Text(
                '- ${_pdfSafe(tip)}',
                style: pw.TextStyle(fontSize: 9.5, color: _muted),
              ),
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget _buildVerificationBlock({
    required String doctorName,
    required String clinicName,
    required String rxCode,
    required String issueDate,
  }) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: _border, width: 0.8),
        borderRadius: pw.BorderRadius.circular(6),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        crossAxisAlignment: pw.CrossAxisAlignment.center,
        children: [
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'Digitally Signed By',
                  style: pw.TextStyle(fontSize: 8.5, color: _muted),
                ),
                pw.SizedBox(height: 3),
                pw.Text(
                  doctorName,
                  style: pw.TextStyle(
                    fontSize: 12,
                    fontWeight: pw.FontWeight.bold,
                    color: _ink,
                  ),
                ),
                pw.Text(
                  clinicName,
                  style: pw.TextStyle(fontSize: 9.5, color: _muted),
                ),
                pw.SizedBox(height: 6),
                pw.Text(
                  'Timestamp: $issueDate | Verified CareSpectrum E-Rx ($rxCode)',
                  style: pw.TextStyle(fontSize: 8.5, color: _emerald),
                ),
              ],
            ),
          ),
          pw.SizedBox(width: 14),
          pw.Container(
            padding: const pw.EdgeInsets.all(5),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: _border, width: 0.6),
              borderRadius: pw.BorderRadius.circular(4),
            ),
            child: pw.BarcodeWidget(
              barcode: pw.Barcode.qrCode(),
              data: 'CARESPECTRUM|$rxCode|$doctorName|$issueDate',
              width: 54,
              height: 54,
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget _buildFooter({
    required String rxCode,
    required String doctorName,
    required int pageNumber,
    required int pagesCount,
  }) {
    return pw.Column(
      children: [
        pw.Divider(color: _border, thickness: 0.6),
        pw.SizedBox(height: 4),
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(
              'CareSpectrum Health Ecosystem | $rxCode | $doctorName',
              style: pw.TextStyle(fontSize: 8, color: _muted),
            ),
            pw.Text(
              'Page $pageNumber of $pagesCount',
              style: pw.TextStyle(fontSize: 8, color: _muted),
            ),
          ],
        ),
      ],
    );
  }

  /// Opens the native A4 print / save-to-PDF preview sheet.
  static Future<void> previewAndPrint(
    MedicalRecord record, {
    String patientName = 'CareSpectrum Patient',
  }) async {
    final code = _shortRxCode(record.id);
    await Printing.layoutPdf(
      name: '${code}_Prescription.pdf',
      format: PdfPageFormat.a4,
      onLayout: (_) => buildA4PdfBytes(record, patientName: patientName),
    );
  }

  /// Shares or downloads the A4 E-Prescription PDF file directly.
  static Future<void> sharePdf(
    MedicalRecord record, {
    String patientName = 'CareSpectrum Patient',
  }) async {
    final bytes = await buildA4PdfBytes(record, patientName: patientName);
    final code = _shortRxCode(record.id);
    await Printing.sharePdf(
      bytes: bytes,
      filename: '${code}_Prescription.pdf',
    );
  }
}
