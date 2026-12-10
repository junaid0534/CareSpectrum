import 'dart:async';
import 'package:flutter/material.dart';
import '../../../core/app_colors.dart';
import '../../../core/supabase_config.dart';
import '../../../core/supabase_service.dart';
import '../../../models/medication_reminder_model.dart';
import '../../../widgets/shimmer_skeleton.dart';

class MedicationReminderScreen extends StatefulWidget {
  const MedicationReminderScreen({super.key});

  @override
  State<MedicationReminderScreen> createState() =>
      _MedicationReminderScreenState();
}

class _MedicationReminderScreenState extends State<MedicationReminderScreen> {
  static const List<String> _weekdayShort = [
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  static const List<String> _monthShort = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  static const List<String> _monthFull = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  late int _selectedDayIndex;
  String _selectedFilter = 'All';

  List<MedicationReminder> _liveMedications = [];
  bool _isLoading = false;
  String? _loadError;
  StreamSubscription<List<MedicationReminder>>? _sub;

  bool get _hasLiveAuth =>
      SupabaseService.instance.isReady &&
      SupabaseConfig.client?.auth.currentUser != null;

  DateTime get _todayOnly {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  List<DateTime> get _weekDates {
    final today = _todayOnly;
    final monday = today.subtract(Duration(days: today.weekday - 1));
    return List<DateTime>.generate(
      7,
      (index) => DateTime(monday.year, monday.month, monday.day + index),
    );
  }

  DateTime get _selectedDate => _weekDates[_selectedDayIndex];

  bool get _isSelectedToday =>
      MedicationReminder.dateKey(_selectedDate) ==
      MedicationReminder.dateKey(_todayOnly);

  bool get _isSelectedPast => _selectedDate.isBefore(_todayOnly);

  bool get _isSelectedFuture => _selectedDate.isAfter(_todayOnly);

  @override
  void initState() {
    super.initState();
    _selectedDayIndex = DateTime.now().weekday - 1;
    if (_hasLiveAuth) {
      _refreshReminders();
      _sub = SupabaseService.instance.streamPatientMedicationReminders().listen(
        (rows) {
          if (!mounted) return;
          setState(() {
            _liveMedications = rows;
            _isLoading = false;
            _loadError = null;
          });
        },
        onError: (e) {
          if (!mounted) return;
          setState(() {
            _isLoading = false;
            if (_liveMedications.isEmpty) _loadError = e.toString();
          });
        },
      );
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  Future<void> _refreshReminders() async {
    if (!_hasLiveAuth) return;
    if (_liveMedications.isEmpty && mounted) {
      setState(() {
        _isLoading = true;
        _loadError = null;
      });
    }
    try {
      final list =
          await SupabaseService.instance.fetchPatientMedicationReminders();
      if (!mounted) return;
      setState(() {
        _liveMedications = list;
        _isLoading = false;
        _loadError = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _loadError = e.toString();
      });
    }
  }

  List<MedicationReminder> _remindersForDate(DateTime date) {
    if (!_hasLiveAuth) return const [];
    final dateOnly = DateTime(date.year, date.month, date.day);
    final isPast = dateOnly.isBefore(_todayOnly);

    final filtered = _liveMedications.where((med) {
      if (isPast) {
        if (med.createdAt == null) return false;
        final createdDay = DateTime(
          med.createdAt!.year,
          med.createdAt!.month,
          med.createdAt!.day,
        );
        return !createdDay.isAfter(dateOnly);
      }
      return true;
    }).toList();

    filtered.sort((a, b) => a.doseSortMinutes.compareTo(b.doseSortMinutes));
    return filtered;
  }

  List<MedicationReminder> get _dayMedications =>
      _remindersForDate(_selectedDate);

  bool _isTakenOnSelectedDate(MedicationReminder med) =>
      med.isTakenOnDate(_selectedDate);

  int get _takenCount => _dayMedications.where(_isTakenOnSelectedDate).length;

  int get _totalCount => _dayMedications.length;

  double get _progress => _totalCount == 0 ? 0 : _takenCount / _totalCount;

  List<MedicationReminder> get _filteredMedications {
    final base = _dayMedications;
    if (_selectedFilter == 'All') return base;
    return base.where((m) => m.timeOfDay == _selectedFilter).toList();
  }

  String _formatShortDate(DateTime date) {
    final dayName = _weekdayShort[date.weekday - 1];
    final monthName = _monthShort[date.month - 1];
    return '$dayName, ${date.day} $monthName';
  }

  Future<void> _toggleMedication(MedicationReminder med) async {
    if (!_isSelectedToday) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isSelectedFuture
                ? 'Future doses cannot be marked taken yet.'
                : 'Past schedule is read-only. Switch to Today to log doses.',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    if (!_hasLiveAuth || !SupabaseService.instance.isUuid(med.id)) return;

    final currentlyTakenToday = med.isTakenOnDate(_todayOnly);
    final nowTaken = !currentlyTakenToday;
    final nextStock = nowTaken
        ? (med.stockLeft > 0 ? med.stockLeft - 1 : 0)
        : (med.totalStock > 0
            ? (med.stockLeft + 1).clamp(0, med.totalStock)
            : med.stockLeft + 1);
    final now = DateTime.now();
    final nowLabel = nowTaken
        ? '${MedicationReminder.dateKey(now)}|${MedicationReminder.formatClockTime(now)}'
        : null;

    final previous = med;
    setState(() {
      final idx = _liveMedications.indexWhere((m) => m.id == med.id);
      if (idx != -1) {
        _liveMedications[idx] = med.copyWith(
          isTaken: nowTaken,
          stockLeft: nextStock,
          takenTime: nowLabel,
        );
      }
    });

    try {
      await SupabaseService.instance.toggleMedicationReminderTaken(
        reminderId: med.id,
        isTaken: nowTaken,
        stockLeft: nextStock,
        takenTime: nowLabel,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        final idx = _liveMedications.indexWhere((m) => m.id == med.id);
        if (idx != -1) {
          _liveMedications[idx] = previous;
        }
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not update dose: $e'),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _confirmAndDeleteReminder(MedicationReminder med) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Remove Reminder?',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        content: Text(
          'Remove ${med.name} (${med.time}) from your medication reminders?',
          style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('Remove'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    await _deleteReminder(med);
  }

  Future<void> _deleteReminder(MedicationReminder med) async {
    if (!_hasLiveAuth || !SupabaseService.instance.isUuid(med.id)) return;
    final backup = List<MedicationReminder>.from(_liveMedications);
    setState(() {
      _liveMedications.removeWhere((m) => m.id == med.id);
    });
    try {
      await SupabaseService.instance.deleteMedicationReminder(med.id);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _liveMedications = backup;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not remove reminder: $e'),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  String _defaultDosageForType(String type) {
    switch (type) {
      case 'Capsule':
        return '1 Capsule';
      case 'Syrup':
        return '5 ml';
      case 'Injection':
        return '1 Dose';
      default:
        return '1 Tablet';
    }
  }

  TimeOfDay _defaultTimeForPeriod(String period) {
    switch (period) {
      case 'Morning':
        return const TimeOfDay(hour: 8, minute: 0);
      case 'Afternoon':
        return const TimeOfDay(hour: 13, minute: 30);
      case 'Evening':
        return const TimeOfDay(hour: 18, minute: 0);
      default:
        return const TimeOfDay(hour: 21, minute: 30);
    }
  }

  String _periodForTime(TimeOfDay time) {
    if (time.hour >= 5 && time.hour < 12) return 'Morning';
    if (time.hour >= 12 && time.hour < 17) return 'Afternoon';
    if (time.hour >= 17 && time.hour < 21) return 'Evening';
    return 'Night';
  }

  int _colorForPeriod(String period) {
    switch (period) {
      case 'Morning':
        return 0xFF0284C7;
      case 'Afternoon':
        return 0xFFF59E0B;
      case 'Evening':
        return 0xFF10B981;
      default:
        return 0xFF8B5CF6;
    }
  }

  String _formatTimeOfDay(TimeOfDay t) {
    final period = t.hour >= 12 ? 'PM' : 'AM';
    final h12 = t.hour % 12 == 0 ? 12 : t.hour % 12;
    final min = t.minute.toString().padLeft(2, '0');
    return '${h12.toString().padLeft(2, '0')}:$min $period';
  }

  void _showAddMedicationSheet() {
    if (!_hasLiveAuth) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please sign in to create medication reminders.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final nameCtrl = TextEditingController();
    final dosageCtrl = TextEditingController(text: '1 Tablet');
    final stockCtrl = TextEditingController(text: '14');
    String selectedType = 'Tablet';
    String selectedPeriod = 'Morning';
    TimeOfDay selectedTime = const TimeOfDay(hour: 8, minute: 0);
    String selectedMeal = 'After Food';
    bool dosageEditedManually = false;
    bool isSaving = false;
    String? validationError;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) => Container(
          padding: EdgeInsets.fromLTRB(
            20,
            16,
            20,
            MediaQuery.of(context).viewInsets.bottom + 20,
          ),
          decoration: const BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(24),
              topRight: Radius.circular(24),
            ),
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                const Row(
                  children: [
                    Icon(Icons.add_circle_outline_rounded,
                        size: 20, color: AppColors.primary),
                    SizedBox(width: 8),
                    Text(
                      'Add Medication Reminder',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Name Field
                TextField(
                  controller: nameCtrl,
                  textCapitalization: TextCapitalization.words,
                  onChanged: (_) {
                    if (validationError != null) {
                      setModalState(() => validationError = null);
                    }
                  },
                  decoration: InputDecoration(
                    labelText: 'Medicine Name',
                    hintText: 'e.g., Panadol 500mg',
                    errorText: validationError,
                    prefixIcon: const Icon(Icons.medication_outlined, size: 20),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // Medicine Type Selector
                const Text(
                  'MEDICINE TYPE',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.5,
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children:
                      ['Tablet', 'Capsule', 'Syrup', 'Injection'].map((type) {
                    final isSel = selectedType == type;
                    return Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        child: InkWell(
                          onTap: () {
                            setModalState(() {
                              selectedType = type;
                              if (!dosageEditedManually) {
                                dosageCtrl.text = _defaultDosageForType(type);
                              }
                            });
                          },
                          borderRadius: BorderRadius.circular(8),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            decoration: BoxDecoration(
                              color: isSel
                                  ? AppColors.primary
                                  : AppColors.background,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: isSel
                                    ? AppColors.primary
                                    : AppColors.border,
                              ),
                            ),
                            child: Center(
                              child: Text(
                                type,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight:
                                      isSel ? FontWeight.w600 : FontWeight.w400,
                                  color: isSel
                                      ? Colors.white
                                      : AppColors.textPrimary,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),

                // Dosage + Total Stock Row
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: TextField(
                        controller: dosageCtrl,
                        onChanged: (_) => dosageEditedManually = true,
                        decoration: InputDecoration(
                          labelText: 'Dosage',
                          hintText: '1 Tablet / 5 ml',
                          prefixIcon:
                              const Icon(Icons.scale_outlined, size: 18),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 12,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide:
                                const BorderSide(color: AppColors.border),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: TextField(
                        controller: stockCtrl,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: 'Doses Stock',
                          hintText: '14',
                          prefixIcon: const Icon(Icons.inventory_2_outlined,
                              size: 18),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 12,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide:
                                const BorderSide(color: AppColors.border),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Exact Dose Time + Period
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'DOSE TIME & PERIOD',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.5,
                        color: AppColors.textMuted,
                      ),
                    ),
                    InkWell(
                      onTap: () async {
                        final picked = await showTimePicker(
                          context: context,
                          initialTime: selectedTime,
                        );
                        if (picked != null) {
                          setModalState(() {
                            selectedTime = picked;
                            selectedPeriod = _periodForTime(picked);
                          });
                        }
                      },
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEFF6FF),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: AppColors.primary.withValues(alpha: 0.35),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.schedule_rounded,
                              size: 14,
                              color: AppColors.primary,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              _formatTimeOfDay(selectedTime),
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: ['Morning', 'Afternoon', 'Evening', 'Night']
                      .map((period) {
                    final isSel = selectedPeriod == period;
                    return Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        child: InkWell(
                          onTap: () => setModalState(() {
                            selectedPeriod = period;
                            selectedTime = _defaultTimeForPeriod(period);
                          }),
                          borderRadius: BorderRadius.circular(8),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            decoration: BoxDecoration(
                              color: isSel
                                  ? AppColors.primary
                                  : AppColors.background,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: isSel
                                    ? AppColors.primary
                                    : AppColors.border,
                              ),
                            ),
                            child: Center(
                              child: Text(
                                period,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight:
                                      isSel ? FontWeight.w600 : FontWeight.w400,
                                  color: isSel
                                      ? Colors.white
                                      : AppColors.textPrimary,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),

                const SizedBox(height: 12),

                // Meal Relation
                const Text(
                  'MEAL INSTRUCTION',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.5,
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: ['After Food', 'Before Food', 'Empty Stomach']
                      .map((meal) {
                    final isSel = selectedMeal == meal;
                    return Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        child: InkWell(
                          onTap: () => setModalState(() => selectedMeal = meal),
                          borderRadius: BorderRadius.circular(8),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            decoration: BoxDecoration(
                              color: isSel
                                  ? const Color(0xFFEFF6FF)
                                  : AppColors.background,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: isSel
                                    ? AppColors.primary
                                    : AppColors.border,
                              ),
                            ),
                            child: Center(
                              child: Text(
                                meal,
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight:
                                      isSel ? FontWeight.w600 : FontWeight.w400,
                                  color: isSel
                                      ? AppColors.primary
                                      : AppColors.textSecondary,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),

                const SizedBox(height: 18),

                // Save Button
                ElevatedButton(
                  onPressed: isSaving
                      ? null
                      : () async {
                          final name = nameCtrl.text.trim();
                          if (name.isEmpty) {
                            setModalState(() {
                              validationError = 'Please enter medicine name';
                            });
                            return;
                          }

                          final dosageText = dosageCtrl.text.trim().isEmpty
                              ? _defaultDosageForType(selectedType)
                              : dosageCtrl.text.trim();
                          final parsedStock =
                              int.tryParse(stockCtrl.text.trim()) ?? 14;
                          final totalStock = parsedStock.clamp(1, 365);
                          final formattedTime = _formatTimeOfDay(selectedTime);

                          setModalState(() => isSaving = true);
                          try {
                            await SupabaseService.instance
                                .createMedicationReminder(
                              name: name,
                              type: selectedType,
                              dosage: dosageText,
                              doseTime: formattedTime,
                              timeOfDay: selectedPeriod,
                              mealInstruction: selectedMeal,
                              colorValue: _colorForPeriod(selectedPeriod),
                              totalStock: totalStock,
                            );
                            await _refreshReminders();
                            if (!ctx.mounted) return;
                            Navigator.pop(ctx);
                          } catch (e) {
                            setModalState(() => isSaving = false);
                            if (!mounted) return;
                            ScaffoldMessenger.of(this.context).showSnackBar(
                              SnackBar(
                                content: Text('Failed to save reminder: $e'),
                                backgroundColor: AppColors.error,
                                behavior: SnackBarBehavior.floating,
                              ),
                            );
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(double.infinity, 44),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    elevation: 0,
                  ),
                  child: isSaving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'Set Reminder',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(48),
        child: Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: const BorderRadius.only(
              bottomLeft: Radius.circular(20),
              bottomRight: Radius.circular(20),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(
                      Icons.arrow_back_ios_new_rounded,
                      size: 18,
                      color: AppColors.textPrimary,
                    ),
                    onPressed: () => Navigator.pop(context),
                  ),
                  const Expanded(
                    child: Center(
                      child: Text(
                        'Medication Reminder',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(
                      Icons.add_rounded,
                      size: 22,
                      color: AppColors.primary,
                    ),
                    onPressed: _showAddMedicationSheet,
                    tooltip: 'Add Reminder',
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      body: _isLoading && _liveMedications.isEmpty
          ? _buildShimmerLoading()
          : RefreshIndicator(
              onRefresh: _refreshReminders,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics(),
                ),
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (_loadError != null)
                      Container(
                        width: double.infinity,
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF2F2),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFFECACA)),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.error_outline_rounded,
                              size: 16,
                              color: Color(0xFFDC2626),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Could not load reminders: $_loadError',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: Color(0xFF991B1B),
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: _refreshReminders,
                              child: const Text('Retry'),
                            ),
                          ],
                        ),
                      ),

                    // 1. Real Current-Week Calendar Strip
                    _buildWeekCalendarStrip(),

                    const SizedBox(height: 12),

                    // 2. Daily Adherence Progress Hero Card
                    _buildAdherenceCard(),

                    const SizedBox(height: 14),

                    // 3. Time Filter Chips
                    _buildFilterRow(),

                    const SizedBox(height: 10),

                    // 4. Medications List
                    if (!_hasLiveAuth)
                      _buildSignedOutState()
                    else if (_filteredMedications.isEmpty)
                      _buildEmptyState()
                    else
                      ..._filteredMedications
                          .map((med) => _buildMedicationCard(med)),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildShimmerLoading() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            children: [
              const Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  ShimmerBox(width: 120, height: 14, borderRadius: 6),
                  ShimmerBox(width: 64, height: 14, borderRadius: 6),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(
                  7,
                  (_) => const ShimmerBox(width: 36, height: 48, borderRadius: 10),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: const Row(
            children: [
              ShimmerBox(width: 54, height: 54, borderRadius: 27),
              SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ShimmerBox(width: 150, height: 14, borderRadius: 6),
                    SizedBox(height: 8),
                    ShimmerBox(width: 190, height: 11, borderRadius: 6),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        ...List.generate(
          3,
          (_) => Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: const Row(
              children: [
                ShimmerBox(width: 42, height: 42, borderRadius: 12),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ShimmerBox(width: 130, height: 13, borderRadius: 6),
                      SizedBox(height: 8),
                      ShimmerBox(width: 170, height: 10, borderRadius: 5),
                    ],
                  ),
                ),
                SizedBox(width: 10),
                ShimmerBox(width: 64, height: 28, borderRadius: 14),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildWeekCalendarStrip() {
    final dates = _weekDates;
    final headerDate = _selectedDate;
    final headerTitle =
        '${_monthFull[headerDate.month - 1]} ${headerDate.year}';

    return Container(
      padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    _isSelectedToday
                        ? '$headerTitle • Today'
                        : '$headerTitle • ${_formatShortDate(headerDate)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                if (!_isSelectedToday) ...[
                  const SizedBox(width: 8),
                  InkWell(
                    onTap: () {
                      setState(() {
                        _selectedDayIndex = _todayOnly.weekday - 1;
                      });
                    },
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEFF6FF),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Text(
                        'Jump to Today',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(dates.length, (index) {
              final date = dates[index];
              final isSelected = _selectedDayIndex == index;
              final isToday = MedicationReminder.dateKey(date) ==
                  MedicationReminder.dateKey(_todayOnly);
              final isFuture = date.isAfter(_todayOnly);

              final medsForDay = _remindersForDate(date);
              final allDone = medsForDay.isNotEmpty &&
                  medsForDay.every((m) => m.isTakenOnDate(date));
              final someDone = medsForDay.isNotEmpty &&
                  medsForDay.any((m) => m.isTakenOnDate(date));

              Color dotColor = Colors.transparent;
              if (isSelected) {
                if (!isFuture && allDone) {
                  dotColor = Colors.white;
                } else if (isToday) {
                  dotColor = Colors.white.withValues(alpha: 0.75);
                }
              } else if (!isFuture && allDone) {
                dotColor = const Color(0xFF10B981);
              } else if (!isFuture && someDone) {
                dotColor = const Color(0xFFF59E0B);
              } else if (isToday && medsForDay.isNotEmpty) {
                dotColor = AppColors.primary.withValues(alpha: 0.45);
              }

              return Expanded(
                child: GestureDetector(
                  onTap: () {
                    setState(() => _selectedDayIndex = index);
                  },
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppColors.primary
                          : (isToday
                              ? AppColors.primary.withValues(alpha: 0.08)
                              : Colors.transparent),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Column(
                      children: [
                        Text(
                          _weekdayShort[date.weekday - 1],
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: (isSelected || isToday)
                                ? FontWeight.w600
                                : FontWeight.w500,
                            color: isSelected
                                ? Colors.white
                                : (isToday
                                    ? AppColors.primary
                                    : AppColors.textMuted),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${date.day}',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: isSelected
                                ? Colors.white
                                : (isToday
                                    ? AppColors.primary
                                    : (isFuture
                                        ? AppColors.textSecondary
                                        : AppColors.textPrimary)),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Container(
                          width: 4,
                          height: 4,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: dotColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildAdherenceCard() {
    final percent = (_progress * 100).toInt();
    final lowStockCount =
        _dayMedications.where((m) => m.stockLeft <= 5).length;

    late final String badgeText;
    late final Color badgeBg;
    late final Color badgeFg;
    late final IconData badgeIcon;

    if (_isSelectedFuture) {
      badgeText = 'Upcoming';
      badgeBg = const Color(0xFFEFF6FF);
      badgeFg = AppColors.primary;
      badgeIcon = Icons.event_available_rounded;
    } else if (_isSelectedPast) {
      badgeText = 'Past Log';
      badgeBg = const Color(0xFFF3F4F6);
      badgeFg = AppColors.textSecondary;
      badgeIcon = Icons.history_rounded;
    } else if (_totalCount == 0) {
      badgeText = 'No Schedule';
      badgeBg = const Color(0xFFF3F4F6);
      badgeFg = AppColors.textSecondary;
      badgeIcon = Icons.medication_outlined;
    } else if (_takenCount == _totalCount) {
      badgeText = 'All Done';
      badgeBg = const Color(0xFFECFDF5);
      badgeFg = const Color(0xFF047857);
      badgeIcon = Icons.verified_rounded;
    } else if (lowStockCount > 0) {
      badgeText = '$lowStockCount Low Stock';
      badgeBg = const Color(0xFFFEF2F2);
      badgeFg = const Color(0xFFDC2626);
      badgeIcon = Icons.warning_amber_rounded;
    } else {
      badgeText = '${_totalCount - _takenCount} Pending';
      badgeBg = const Color(0xFFFEF3C7);
      badgeFg = const Color(0xFFB45309);
      badgeIcon = Icons.schedule_rounded;
    }

    String subtitleText;
    if (!_hasLiveAuth) {
      subtitleText = 'Sign in to sync your daily schedule';
    } else if (_totalCount == 0) {
      subtitleText = _isSelectedPast
          ? 'No medicines were scheduled on ${_formatShortDate(_selectedDate)}'
          : 'Tap + to add a medicine or sync from E-Prescription';
    } else if (_isSelectedFuture) {
      subtitleText =
          '$_totalCount medicine${_totalCount == 1 ? '' : 's'} scheduled for ${_formatShortDate(_selectedDate)}';
    } else if (_isSelectedPast) {
      final missed = _totalCount - _takenCount;
      subtitleText = missed == 0
          ? 'All $_totalCount doses completed on ${_formatShortDate(_selectedDate)}'
          : '$_takenCount taken • $missed not logged on ${_formatShortDate(_selectedDate)}';
    } else if (_takenCount == _totalCount) {
      subtitleText = 'All $_totalCount doses completed for today';
    } else {
      final pending = _dayMedications.where((m) => !_isTakenOnSelectedDate(m));
      final next = pending.first;
      subtitleText = 'Next: ${next.name} at ${next.time}';
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          // Circular Progress Gauge
          SizedBox(
            width: 54,
            height: 54,
            child: Stack(
              fit: StackFit.expand,
              children: [
                CircularProgressIndicator(
                  value: _isSelectedFuture ? 0 : _progress,
                  strokeWidth: 5.5,
                  backgroundColor: AppColors.border,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    percent == 100 && !_isSelectedFuture
                        ? const Color(0xFF10B981)
                        : AppColors.primary,
                  ),
                ),
                Center(
                  child: Text(
                    _isSelectedFuture ? '$_totalCount' : '$percent%',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 14),

          // Details Column
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Text(
                        _isSelectedFuture
                            ? '$_totalCount Scheduled'
                            : '$_takenCount of $_totalCount Taken',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2.5,
                      ),
                      decoration: BoxDecoration(
                        color: badgeBg,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(badgeIcon, size: 11, color: badgeFg),
                          const SizedBox(width: 3),
                          Text(
                            badgeText,
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w600,
                              color: badgeFg,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  subtitleText,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: (_isSelectedToday &&
                            _totalCount > 0 &&
                            _takenCount == _totalCount)
                        ? const Color(0xFF047857)
                        : AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterRow() {
    final filters = ['All', 'Morning', 'Afternoon', 'Evening', 'Night'];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      child: Row(
        children: filters.map((f) {
          final isSel = _selectedFilter == f;
          return Padding(
            padding: const EdgeInsets.only(right: 6),
            child: ChoiceChip(
              label: Text(f),
              selected: isSel,
              onSelected: (_) => setState(() => _selectedFilter = f),
              selectedColor: AppColors.primary,
              backgroundColor: AppColors.surface,
              labelStyle: TextStyle(
                fontSize: 11,
                fontWeight: isSel ? FontWeight.w600 : FontWeight.w500,
                color: isSel ? Colors.white : AppColors.textSecondary,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
                side: BorderSide(
                  color: isSel ? AppColors.primary : AppColors.border,
                ),
              ),
              showCheckmark: false,
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            ),
          );
        }).toList(),
      ),
    );
  }

  IconData _iconForType(String type) {
    switch (type.toLowerCase()) {
      case 'capsule':
        return Icons.medication_liquid_rounded;
      case 'syrup':
        return Icons.local_drink_rounded;
      case 'injection':
        return Icons.vaccines_rounded;
      default:
        return Icons.medication_rounded;
    }
  }

  Widget _buildMedicationCard(MedicationReminder med) {
    final isTaken = _isTakenOnSelectedDate(med);
    final isLowStock = med.stockLeft <= 5;
    final takenClock = isTaken ? med.formattedTakenTime : null;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isTaken ? const Color(0xFFD1FAE5) : AppColors.border,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.015),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          // Icon Pill
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: Color(med.colorValue).withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              _iconForType(med.type),
              color: Color(med.colorValue),
              size: 20,
            ),
          ),
          const SizedBox(width: 12),

          // Med Information
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          Flexible(
                            child: Text(
                              med.name,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (med.sourceRecordId != null) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 5,
                                vertical: 1.5,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFEFF6FF),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: const Text(
                                'E-Rx',
                                style: TextStyle(
                                  fontSize: 9,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF0284C7),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (isLowStock && !isTaken && !_isSelectedPast)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 1.5,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEE2E2),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          '${med.stockLeft} left',
                          style: const TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFFDC2626),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 4),

                // Subtitle: Time • Meal • Dosage
                Wrap(
                  spacing: 6,
                  runSpacing: 2,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.access_time_rounded,
                          size: 11,
                          color: AppColors.textMuted,
                        ),
                        const SizedBox(width: 3),
                        Text(
                          med.time,
                          style: const TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      '•  ${med.mealInstruction}',
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w400,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    Text(
                      '•  ${med.dosage}',
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),

                if (takenClock != null && takenClock.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    'Taken at $takenClock',
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w500,
                      color: Color(0xFF047857),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 10),

          // Action Button
          if (_isSelectedToday)
            InkWell(
              onTap: () => _toggleMedication(med),
              borderRadius: BorderRadius.circular(20),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: isTaken
                      ? const Color(0xFFECFDF5)
                      : AppColors.primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color:
                        isTaken ? const Color(0xFF10B981) : AppColors.primary,
                    width: 1.2,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isTaken
                          ? Icons.check_circle_rounded
                          : Icons.radio_button_unchecked_rounded,
                      size: 13,
                      color: isTaken
                          ? const Color(0xFF10B981)
                          : AppColors.primary,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      isTaken ? 'Taken' : 'Take',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: isTaken
                            ? const Color(0xFF047857)
                            : AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
              decoration: BoxDecoration(
                color: isTaken
                    ? const Color(0xFFECFDF5)
                    : const Color(0xFFF3F4F6),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                _isSelectedFuture
                    ? 'Scheduled'
                    : (isTaken ? 'Taken' : 'Missed'),
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: isTaken
                      ? const Color(0xFF047857)
                      : AppColors.textSecondary,
                ),
              ),
            ),

          const SizedBox(width: 4),
          InkWell(
            onTap: () => _confirmAndDeleteReminder(med),
            borderRadius: BorderRadius.circular(8),
            child: const Padding(
              padding: EdgeInsets.all(4),
              child: Icon(
                Icons.close_rounded,
                size: 15,
                color: AppColors.textMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSignedOutState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: const Column(
        children: [
          Icon(Icons.lock_outline_rounded, size: 36, color: AppColors.textMuted),
          SizedBox(height: 10),
          Text(
            'Sign in required',
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          SizedBox(height: 4),
          Text(
            'Sign in with your patient account to view and manage real medication reminders.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11.5,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    final isFiltered = _selectedFilter != 'All';
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(26),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.medication_outlined,
            size: 38,
            color: AppColors.textMuted,
          ),
          const SizedBox(height: 10),
          Text(
            isFiltered
                ? 'No $_selectedFilter doses'
                : (_isSelectedPast
                    ? 'No reminders on ${_formatShortDate(_selectedDate)}'
                    : 'No medication reminders yet'),
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            isFiltered
                ? 'Try selecting "All" to see your other scheduled times.'
                : (_isSelectedPast
                    ? 'Reminders created later do not appear on earlier dates.'
                    : 'Add a medicine manually or sync directly from your E-Prescription.'),
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 11.5,
              color: AppColors.textSecondary,
            ),
          ),
          if (!isFiltered && !_isSelectedPast) ...[
            const SizedBox(height: 14),
            ElevatedButton.icon(
              onPressed: _showAddMedicationSheet,
              icon: const Icon(Icons.add_rounded, size: 16),
              label: const Text('Add Reminder'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                elevation: 0,
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
