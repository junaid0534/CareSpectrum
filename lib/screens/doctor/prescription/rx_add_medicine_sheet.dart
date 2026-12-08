import 'package:flutter/material.dart';
import '../../../core/app_colors.dart';
import 'rx_models.dart';

/// Opens a clean modal sheet to add or edit a [PrescribedMedicine].
Future<PrescribedMedicine?> showAddMedicineSheet(
  BuildContext context, {
  PrescribedMedicine? initialMedicine,
}) {
  final isEditing = initialMedicine != null;
  String form = initialMedicine?.form ?? RxTemplates.forms.first;
  final drugCtrl = TextEditingController(text: initialMedicine?.name ?? '');
  final dosageCtrl = TextEditingController(
    text: initialMedicine?.dosage ?? RxTemplates.defaultDosageForForm(form),
  );
  final noteCtrl =
      TextEditingController(text: initialMedicine?.instructions ?? '');

  String frequency = initialMedicine?.frequency ?? RxTemplates.frequencies[1];
  String timing = initialMedicine?.timing ?? RxTemplates.timings.first;
  String duration = initialMedicine?.duration ?? RxTemplates.durations[1];

  void adjustQuantity(int delta, StateSetter setSheetState) {
    final match = RegExp(r'^\s*(\d+)').firstMatch(dosageCtrl.text);
    final currentQty = int.tryParse(match?.group(1) ?? '') ?? 1;
    final nextQty = (currentQty + delta).clamp(1, 20);
    setSheetState(() {
      dosageCtrl.text =
          RxTemplates.defaultDosageForForm(form, currentText: '$nextQty');
    });
  }

  return showModalBottomSheet<PrescribedMedicine>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      return StatefulBuilder(
        builder: (modalCtx, setSheetState) {
          return Container(
            padding: EdgeInsets.only(
              left: 18,
              right: 18,
              top: 12,
              bottom: MediaQuery.of(modalCtx).viewInsets.bottom + 20,
            ),
            decoration: const BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 38,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.border,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        isEditing ? 'Edit Medicine' : 'Add Medicine',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(ctx),
                        icon: const Icon(Icons.close_rounded, size: 20),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // 1. Medicine Name
                  const Text(
                    'Medicine Name',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: drugCtrl,
                    style: const TextStyle(fontSize: 13.5),
                    decoration: _inputDecoration('e.g. Augmentin 625mg'),
                  ),
                  const SizedBox(height: 14),

                  // 2. Form Selector (Own row, auto-updates Dosage unit)
                  const Text(
                    'Type',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: RxTemplates.forms.map((f) {
                      final isSel = form == f;
                      return Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(
                            right: f == RxTemplates.forms.last ? 0 : 8,
                          ),
                          child: InkWell(
                            onTap: () {
                              setSheetState(() {
                                form = f;
                                dosageCtrl.text =
                                    RxTemplates.defaultDosageForForm(
                                  f,
                                  currentText: dosageCtrl.text,
                                );
                              });
                            },
                            borderRadius: BorderRadius.circular(10),
                            child: Container(
                              height: 38,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: isSel
                                    ? AppColors.primary
                                    : AppColors.background,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: isSel
                                      ? AppColors.primary
                                      : AppColors.border,
                                ),
                              ),
                              child: Text(
                                f,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: isSel
                                      ? Colors.white
                                      : AppColors.textPrimary,
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 14),

                  // 3. Dosage / Quantity (Full width, clean stepper, zero overlap)
                  const Text(
                    'Dosage / Quantity',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: dosageCtrl,
                          style: const TextStyle(fontSize: 13.5),
                          decoration: _inputDecoration(
                            RxTemplates.defaultDosageForForm(form),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      _QtyStepButton(
                        icon: Icons.remove_rounded,
                        onTap: () => adjustQuantity(-1, setSheetState),
                      ),
                      const SizedBox(width: 6),
                      _QtyStepButton(
                        icon: Icons.add_rounded,
                        onTap: () => adjustQuantity(1, setSheetState),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  _buildPillSelector(
                    title: 'Frequency',
                    options: RxTemplates.frequencies,
                    selected: frequency,
                    accent: AppColors.primary,
                    onSelect: (v) => setSheetState(() => frequency = v),
                  ),
                  const SizedBox(height: 12),
                  _buildPillSelector(
                    title: 'Timing',
                    options: RxTemplates.timings,
                    selected: timing,
                    accent: const Color(0xFF0284C7),
                    onSelect: (v) => setSheetState(() => timing = v),
                  ),
                  const SizedBox(height: 12),
                  _buildPillSelector(
                    title: 'Duration',
                    options: RxTemplates.durations,
                    selected: duration,
                    accent: const Color(0xFF059669),
                    onSelect: (v) => setSheetState(() => duration = v),
                  ),
                  const SizedBox(height: 14),

                  const Text(
                    'Note (Optional)',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: noteCtrl,
                    style: const TextStyle(fontSize: 13),
                    decoration: _inputDecoration('e.g. Take with water'),
                  ),
                  const SizedBox(height: 18),

                  SizedBox(
                    width: double.infinity,
                    height: 46,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        final name = drugCtrl.text.trim();
                        if (name.isEmpty) {
                          ScaffoldMessenger.of(modalCtx).showSnackBar(
                            const SnackBar(
                              content: Text('Please enter a medicine name.'),
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                          return;
                        }
                        Navigator.pop(
                          ctx,
                          PrescribedMedicine(
                            id: initialMedicine?.id ??
                                'MED-${DateTime.now().millisecondsSinceEpoch}',
                            name: name,
                            form: form,
                            dosage: dosageCtrl.text.trim().isEmpty
                                ? RxTemplates.defaultDosageForForm(form)
                                : dosageCtrl.text.trim(),
                            frequency: frequency,
                            timing: timing,
                            duration: duration,
                            instructions: noteCtrl.text.trim(),
                            isFromPreviousRx:
                                initialMedicine?.isFromPreviousRx ?? false,
                          ),
                        );
                      },
                      icon: Icon(
                        isEditing ? Icons.check_rounded : Icons.add_rounded,
                        size: 18,
                      ),
                      label: Text(isEditing ? 'Save Changes' : 'Add to Rx'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        textStyle: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );
    },
  );
}

InputDecoration _inputDecoration(String hint) {
  return InputDecoration(
    hintText: hint,
    hintStyle: const TextStyle(fontSize: 13, color: AppColors.textMuted),
    filled: true,
    fillColor: AppColors.background,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: const BorderSide(color: AppColors.border),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: const BorderSide(color: AppColors.border),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: const BorderSide(color: AppColors.primary, width: 1.3),
    ),
  );
}

class _QtyStepButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _QtyStepButton({
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        width: 44,
        height: 46,
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.border),
        ),
        child: Icon(icon, size: 18, color: AppColors.primary),
      ),
    );
  }
}

Widget _buildPillSelector({
  required String title,
  required List<String> options,
  required String selected,
  required Color accent,
  required ValueChanged<String> onSelect,
}) {
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        title,
        style: const TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          color: AppColors.textSecondary,
        ),
      ),
      const SizedBox(height: 6),
      Wrap(
        spacing: 6,
        runSpacing: 6,
        children: options.map((opt) {
          final isSel = selected == opt;
          return InkWell(
            onTap: () => onSelect(opt),
            borderRadius: BorderRadius.circular(8),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: isSel ? accent : AppColors.background,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: isSel ? accent : AppColors.border,
                ),
              ),
              child: Text(
                opt,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: isSel ? FontWeight.w600 : FontWeight.w400,
                  color: isSel ? Colors.white : AppColors.textPrimary,
                ),
              ),
            ),
          );
        }).toList(),
      ),
    ],
  );
}
