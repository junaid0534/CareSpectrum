import 'package:flutter/material.dart';
import '../../../core/app_colors.dart';
import 'rx_models.dart';

/// Clean Digital Rx card listing current medicines with Edit, Stop/Remove, and Prev Rx support.
class RxMedicineListCard extends StatelessWidget {
  final List<PrescribedMedicine> prescriptions;
  final List<PrescribedMedicine> stoppedPrevious;
  final String? previousRxDate;
  final bool isLoadingPrevious;
  final VoidCallback onAddTap;
  final ValueChanged<int> onEditAt;
  final ValueChanged<int> onRemoveAt;
  final ValueChanged<PrescribedMedicine> onRestoreStopped;

  const RxMedicineListCard({
    super.key,
    required this.prescriptions,
    this.stoppedPrevious = const [],
    this.previousRxDate,
    this.isLoadingPrevious = false,
    required this.onAddTap,
    required this.onEditAt,
    required this.onRemoveAt,
    required this.onRestoreStopped,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Center(
                  child: Text(
                    '℞',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Medicines (${prescriptions.length})',
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    if (previousRxDate != null && previousRxDate!.isNotEmpty)
                      Text(
                        'Loaded from $previousRxDate visit',
                        style: const TextStyle(
                          fontSize: 10.5,
                          color: Color(0xFF0284C7),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                  ],
                ),
              ),
              TextButton.icon(
                onPressed: onAddTap,
                icon: const Icon(Icons.add_rounded, size: 16),
                label: const Text(
                  'Add',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                ),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Divider(height: 1, color: AppColors.border),
          const SizedBox(height: 10),
          if (isLoadingPrevious)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Center(
                child: SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            )
          else if (prescriptions.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 18),
              child: Center(
                child: Column(
                  children: [
                    const Icon(
                      Icons.medication_outlined,
                      size: 28,
                      color: AppColors.textMuted,
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'No medicines added',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: onAddTap,
                      icon: const Icon(Icons.add_rounded, size: 15),
                      label: const Text('Add Medicine'),
                    ),
                  ],
                ),
              ),
            )
          else
            ...prescriptions.asMap().entries.map((entry) {
              final idx = entry.key;
              final med = entry.value;
              return Padding(
                padding: EdgeInsets.only(
                  bottom: idx == prescriptions.length - 1 ? 0 : 10,
                ),
                child: _RxMedicineRow(
                  index: idx + 1,
                  med: med,
                  onEdit: () => onEditAt(idx),
                  onRemove: () => onRemoveAt(idx),
                ),
              );
            }),
          if (stoppedPrevious.isNotEmpty) ...[
            const SizedBox(height: 12),
            const Divider(height: 1, color: AppColors.border),
            const SizedBox(height: 8),
            const Text(
              'Stopped from previous visit (tap to restore):',
              style: TextStyle(
                fontSize: 10.5,
                color: AppColors.textMuted,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: stoppedPrevious.map((med) {
                return ActionChip(
                  avatar: const Icon(
                    Icons.undo_rounded,
                    size: 13,
                    color: Color(0xFFDC2626),
                  ),
                  label: Text(
                    med.name,
                    style: const TextStyle(
                      fontSize: 11,
                      color: Color(0xFF991B1B),
                    ),
                  ),
                  backgroundColor: const Color(0xFFFEF2F2),
                  side: const BorderSide(color: Color(0xFFFECACA)),
                  onPressed: () => onRestoreStopped(med),
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }
}

class _RxMedicineRow extends StatelessWidget {
  final int index;
  final PrescribedMedicine med;
  final VoidCallback onEdit;
  final VoidCallback onRemove;

  const _RxMedicineRow({
    required this.index,
    required this.med,
    required this.onEdit,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onEdit,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(11),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: const Color(0xFFEFF6FF),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Center(
                child: Text(
                  '$index',
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0284C7),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          '${med.form}. ${med.name}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      if (med.isFromPreviousRx) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 1.5,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFFBEB),
                            borderRadius: BorderRadius.circular(5),
                            border: Border.all(color: const Color(0xFFFDE68A)),
                          ),
                          child: const Text(
                            'Prev',
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFFB45309),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${med.dosage} • ${med.frequency} • ${med.timing} • ${med.duration}',
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: Color(0xFF0284C7),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  if (med.instructions.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                      med.instructions,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondary,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            IconButton(
              onPressed: onEdit,
              icon: const Icon(
                Icons.edit_outlined,
                size: 16,
                color: AppColors.primary,
              ),
              padding: const EdgeInsets.all(4),
              constraints: const BoxConstraints(),
              tooltip: 'Edit dosage',
            ),
            const SizedBox(width: 4),
            IconButton(
              onPressed: onRemove,
              icon: const Icon(
                Icons.close_rounded,
                size: 16,
                color: Color(0xFFDC2626),
              ),
              padding: const EdgeInsets.all(4),
              constraints: const BoxConstraints(),
              tooltip: med.isFromPreviousRx ? 'Stop medicine' : 'Remove',
            ),
          ],
        ),
      ),
    );
  }
}
