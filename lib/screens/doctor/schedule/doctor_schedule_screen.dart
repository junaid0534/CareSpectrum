import 'package:flutter/material.dart';
import '../../../core/app_colors.dart';
import '../../../core/portal_registry.dart';
import '../../../core/supabase_service.dart';
import '../../../models/doctor.dart';
import '../../../models/doctor_schedule.dart';

class DoctorScheduleScreen extends StatefulWidget {
  const DoctorScheduleScreen({super.key});

  @override
  State<DoctorScheduleScreen> createState() => _DoctorScheduleScreenState();
}

class _DoctorScheduleScreenState extends State<DoctorScheduleScreen> {
  // Practice Mode / Location (0: Hospital OPD, 1: Telehealth)
  int _selectedModeIndex = 0;
  bool _isLoading = false;
  bool _isSaving = false;

  late DoctorScheduleConfig _config;
  final TextEditingController _inPersonFeeCtrl = TextEditingController();
  final TextEditingController _videoFeeCtrl = TextEditingController();

  DoctorModeSchedule get _activeMode =>
      _selectedModeIndex == 0 ? _config.hospital : _config.telehealth;

  void _updateActiveMode(DoctorModeSchedule updated) {
    setState(() {
      _config = DoctorScheduleConfig(
        hospital: _selectedModeIndex == 0 ? updated : _config.hospital,
        telehealth: _selectedModeIndex == 1 ? updated : _config.telehealth,
        inPersonFee: _parseFee(_inPersonFeeCtrl.text, _config.inPersonFee),
        videoFee: _parseFee(_videoFeeCtrl.text, _config.videoFee),
      );
    });
  }

  int _parseFee(String text, int fallback) {
    final digits = text.replaceAll(RegExp(r'[^0-9]'), '');
    return int.tryParse(digits) ?? fallback;
  }

  @override
  void initState() {
    super.initState();
    final doc = PortalRegistry.instance.activeDoctor;
    final feeDigits =
        (doc['fee']?.toString() ?? '2500').replaceAll(RegExp(r'[^0-9]'), '');
    final fallbackFee = int.tryParse(feeDigits) ?? 2500;
    _config = DoctorScheduleConfig.fromJson(
      doc['schedule_config'],
      fallbackFee: fallbackFee,
    );
    _syncFeeControllers();
    _loadRemoteSchedule(doc, fallbackFee);
  }

  void _syncFeeControllers() {
    _inPersonFeeCtrl.text = _config.inPersonFee.toString();
    _videoFeeCtrl.text = _config.videoFee.toString();
  }

  Future<void> _loadRemoteSchedule(
    Map<String, dynamic> doc,
    int fallbackFee,
  ) async {
    final docId = (doc['id'] ?? '').toString();
    if (!SupabaseService.instance.isReady ||
        !SupabaseService.instance.isUuid(docId)) {
      return;
    }
    setState(() => _isLoading = true);
    try {
      final remote = await SupabaseService.instance.fetchDoctorScheduleConfig(
        docId,
        fallbackFee: fallbackFee,
      );
      if (!mounted || remote == null) return;
      setState(() {
        _config = remote;
        _syncFeeControllers();
      });
    } catch (_) {
      // Keep local config if network fails
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  void dispose() {
    _inPersonFeeCtrl.dispose();
    _videoFeeCtrl.dispose();
    super.dispose();
  }

  String _formatTime(TimeOfDay t) {
    final h = t.hourOfPeriod == 0 ? 12 : t.hourOfPeriod;
    final m = t.minute.toString().padLeft(2, '0');
    final p = t.period == DayPeriod.am ? 'AM' : 'PM';
    return '$h:$m $p';
  }

  Future<void> _selectTime({
    required TimeOfDay current,
    required Function(TimeOfDay) onSelected,
  }) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: current,
    );
    if (picked != null) {
      onSelected(picked);
    }
  }

  Future<void> _saveAndPublish() async {
    if (_isSaving) return;

    final updatedConfig = DoctorScheduleConfig(
      hospital: _config.hospital,
      telehealth: _config.telehealth,
      inPersonFee: _parseFee(_inPersonFeeCtrl.text, _config.inPersonFee),
      videoFee: _parseFee(_videoFeeCtrl.text, _config.videoFee),
    );

    if (updatedConfig.hospital.workingDays.isEmpty &&
        updatedConfig.telehealth.workingDays.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select at least one working day.'),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      final doc = PortalRegistry.instance.activeDoctor;
      final docId = (doc['id'] ?? '').toString();

      if (SupabaseService.instance.isReady) {
        await SupabaseService.instance.saveDoctorSchedule(
          doctorId: docId,
          config: updatedConfig,
        );
      }

      doc['schedule_config'] = updatedConfig.toJson();
      doc['fee'] = Doctor.formatFeePkr(updatedConfig.inPersonFee);
      PortalRegistry.instance.setActiveDoctor(doc);
      PortalRegistry.instance.loadVerifiedDoctors(forceRefresh: true);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Schedule and slot timings saved & published live!'),
          backgroundColor: Color(0xFF10B981),
          behavior: SnackBarBehavior.floating,
        ),
      );
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to save schedule: $e'),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            // ==========================================
            // 1. BRAND HEADER (CareSpectrum 48px standard)
            // ==========================================
            _buildHeader(),

            // ==========================================
            // 2. MAIN DIRECT FORM (No redundant cards)
            // ==========================================
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : ListView(
                padding: const EdgeInsets.fromLTRB(18, 14, 18, 30),
                children: [
                  // Full-Width Practice Mode Toggle
                  _buildPracticeModeToggle(),

                  const SizedBox(height: 16),
                  _buildDottedLine(),
                  const SizedBox(height: 16),

                  // Working Days (Large buttons)
                  _buildWorkingDaysSection(),

                  const SizedBox(height: 16),
                  _buildDottedLine(),
                  const SizedBox(height: 16),

                  // Shift Timings (Direct large touch pills)
                  _buildShiftTimingsSection(),

                  const SizedBox(height: 16),
                  _buildDottedLine(),
                  const SizedBox(height: 16),

                  // Slot Duration & Consultation Fee
                  _buildDurationAndFeeSection(),

                  const SizedBox(height: 16),
                  _buildDottedLine(),
                  const SizedBox(height: 16),

                  // Active Slots Grid (Large touch targets)
                  _buildSlotsGridSection(),

                  const SizedBox(height: 22),

                  // Large 48px Save Button
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton.icon(
                      onPressed: _isSaving ? null : _saveAndPublish,
                      icon: _isSaving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.check_circle_rounded, size: 18),
                      label: Text(
                        _isSaving ? 'Publishing...' : 'Save & Publish Schedule',
                        style: const TextStyle(
                            fontSize: 14, fontWeight: FontWeight.w800),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 0,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // =========================================================================
  // 1. HEADER (48px with Rounded Bottom Corners & Back Arrow)
  // =========================================================================
  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(22),
          bottomRight: Radius.circular(22),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          InkWell(
            onTap: () => Navigator.pop(context),
            borderRadius: BorderRadius.circular(8),
            child: Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.border),
              ),
              child: const Icon(Icons.arrow_back_rounded, size: 18, color: AppColors.textPrimary),
            ),
          ),
          const Text(
            'OPD & Slot Schedule',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
              letterSpacing: -0.2,
            ),
          ),
          const SizedBox(width: 32),
        ],
      ),
    );
  }

  // =========================================================================
  // 2. FULL-WIDTH PRACTICE MODE TOGGLE (Direct on screen)
  // =========================================================================
  Widget _buildPracticeModeToggle() {
    return Container(
      height: 42,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              onTap: () => setState(() => _selectedModeIndex = 0),
              borderRadius: BorderRadius.circular(8),
              child: Container(
                decoration: BoxDecoration(
                  color: _selectedModeIndex == 0 ? AppColors.primary : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Center(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.local_hospital_rounded,
                        size: 15,
                        color: _selectedModeIndex == 0 ? Colors.white : AppColors.textSecondary,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Hospital OPD',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: _selectedModeIndex == 0 ? Colors.white : AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: InkWell(
              onTap: () => setState(() => _selectedModeIndex = 1),
              borderRadius: BorderRadius.circular(8),
              child: Container(
                decoration: BoxDecoration(
                  color: _selectedModeIndex == 1 ? AppColors.primary : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Center(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.videocam_rounded,
                        size: 15,
                        color: _selectedModeIndex == 1 ? Colors.white : AppColors.textSecondary,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Telehealth (Virtual)',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: _selectedModeIndex == 1 ? Colors.white : AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================================
  // 3. AVAILABLE WORKING DAYS (Large Round Buttons)
  // =========================================================================
  // 3. WORKING DAYS SELECTOR (Flexible dynamic layout)
  // =========================================================================
  Widget _buildWorkingDaysSection() {
    final activeDays = _activeMode.workingDays;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Available Working Days',
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
        ),
        const SizedBox(height: 10),
        Row(
          children: DoctorModeSchedule.allWeekdays.map((day) {
            final isActive = activeDays.contains(day);
            return Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2.5),
                child: InkWell(
                  onTap: () {
                    final next = Set<String>.from(activeDays);
                    if (isActive) {
                      next.remove(day);
                    } else {
                      next.add(day);
                    }
                    _updateActiveMode(_activeMode.copyWith(workingDays: next));
                  },
                  borderRadius: BorderRadius.circular(10),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    height: 44,
                    decoration: BoxDecoration(
                      color: isActive ? AppColors.primary : AppColors.surface,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: isActive ? AppColors.primary : AppColors.border,
                        width: isActive ? 1.5 : 1,
                      ),
                      boxShadow: [
                        if (isActive)
                          BoxShadow(
                            color: AppColors.primary.withValues(alpha: 0.2),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                      ],
                    ),
                    child: Center(
                      child: Text(
                        day,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: isActive ? Colors.white : AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  // =========================================================================
  // 4. SHIFT TIMINGS (Direct on Screen, Zero-Overflow Layout)
  // =========================================================================
  Widget _buildShiftTimingsSection() {
    final mode = _activeMode;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'OPD Shift Timings',
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
        ),
        const SizedBox(height: 12),

        // 1. Morning Shift Header + Switch
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                const Icon(Icons.wb_sunny_rounded, size: 16, color: Color(0xFFF59E0B)),
                const SizedBox(width: 8),
                Text(
                  'Morning Shift',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: mode.morningEnabled ? AppColors.textPrimary : AppColors.textMuted,
                  ),
                ),
              ],
            ),
            Row(
              children: [
                Text(
                  mode.morningEnabled ? 'Enabled' : 'Off',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: mode.morningEnabled ? const Color(0xFF10B981) : AppColors.textMuted,
                  ),
                ),
                const SizedBox(width: 6),
                SizedBox(
                  height: 28,
                  child: Switch.adaptive(
                    value: mode.morningEnabled,
                    activeTrackColor: AppColors.primary,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    onChanged: (val) => _updateActiveMode(
                      mode.copyWith(morningEnabled: val),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),

        if (mode.morningEnabled) ...[
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              _buildTimePickerPill(
                mode.morningStart,
                (t) => _updateActiveMode(
                  mode.copyWith(
                    morningStartMinutes: DoctorModeSchedule.toMinutes(t),
                  ),
                ),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 4),
                child: Text('–', style: TextStyle(fontWeight: FontWeight.w900, color: AppColors.textMuted)),
              ),
              _buildTimePickerPill(
                mode.morningEnd,
                (t) => _updateActiveMode(
                  mode.copyWith(
                    morningEndMinutes: DoctorModeSchedule.toMinutes(t),
                  ),
                ),
              ),
            ],
          ),
        ],

        const SizedBox(height: 12),

        // 2. Evening Shift Header + Switch
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                const Icon(Icons.nightlight_round, size: 16, color: Color(0xFF0284C7)),
                const SizedBox(width: 8),
                Text(
                  'Evening Shift',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: mode.eveningEnabled ? AppColors.textPrimary : AppColors.textMuted,
                  ),
                ),
              ],
            ),
            Row(
              children: [
                Text(
                  mode.eveningEnabled ? 'Enabled' : 'Off',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: mode.eveningEnabled ? const Color(0xFF10B981) : AppColors.textMuted,
                  ),
                ),
                const SizedBox(width: 6),
                SizedBox(
                  height: 28,
                  child: Switch.adaptive(
                    value: mode.eveningEnabled,
                    activeTrackColor: AppColors.primary,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    onChanged: (val) => _updateActiveMode(
                      mode.copyWith(eveningEnabled: val),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),

        if (mode.eveningEnabled) ...[
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              _buildTimePickerPill(
                mode.eveningStart,
                (t) => _updateActiveMode(
                  mode.copyWith(
                    eveningStartMinutes: DoctorModeSchedule.toMinutes(t),
                  ),
                ),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 4),
                child: Text('–', style: TextStyle(fontWeight: FontWeight.w900, color: AppColors.textMuted)),
              ),
              _buildTimePickerPill(
                mode.eveningEnd,
                (t) => _updateActiveMode(
                  mode.copyWith(
                    eveningEndMinutes: DoctorModeSchedule.toMinutes(t),
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildTimePickerPill(TimeOfDay time, Function(TimeOfDay) onSelected) {
    return InkWell(
      onTap: () => _selectTime(current: time, onSelected: onSelected),
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.border),
        ),
        child: Text(
          _formatTime(time),
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w800,
            color: AppColors.primaryDark,
          ),
        ),
      ),
    );
  }

  // =========================================================================
  // 5. SLOT DURATION & CONSULTATION FEES (Direct layout)
  // =========================================================================
  Widget _buildDurationAndFeeSection() {
    final durations = [15, 20, 30];
    final activeDuration = _activeMode.slotDuration;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Slot Duration Row
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Slot Duration',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
            ),
            Row(
              children: durations.map((d) {
                final isSelected = activeDuration == d;
                return InkWell(
                  onTap: () => _updateActiveMode(
                    _activeMode.copyWith(slotDuration: d),
                  ),
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    margin: const EdgeInsets.only(left: 6),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: isSelected ? AppColors.primary : AppColors.surface,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: isSelected ? AppColors.primary : AppColors.border),
                    ),
                    child: Text(
                      '$d min',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: isSelected ? Colors.white : AppColors.textSecondary,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ),

        const SizedBox(height: 14),

        // Fees Row (Direct input)
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'In-Clinic Fee (PKR)',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    height: 40,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Center(
                      child: TextField(
                        controller: _inPersonFeeCtrl,
                        keyboardType: TextInputType.number,
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
                        decoration: const InputDecoration(
                          prefixText: 'Rs. ',
                          border: InputBorder.none,
                          isDense: true,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Video Consult Fee (PKR)',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    height: 40,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Center(
                      child: TextField(
                        controller: _videoFeeCtrl,
                        keyboardType: TextInputType.number,
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.primary),
                        decoration: const InputDecoration(
                          prefixText: 'Rs. ',
                          border: InputBorder.none,
                          isDense: true,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  // =========================================================================
  // 6. ACTIVE SLOTS GRID (Large Touch Targets, Tap to Block/Unblock)
  // =========================================================================
  Widget _buildSlotsGridSection() {
    final generatedSlots = _activeMode.generateAllSlots();
    final blocked = _activeMode.blockedSlots;
    final openCount =
        generatedSlots.where((t) => !blocked.contains(t)).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Active Slots ($openCount/${generatedSlots.length})',
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
            ),
            const Text(
              'Tap to block/unblock',
              style: TextStyle(fontSize: 10.5, color: AppColors.textMuted, fontWeight: FontWeight.w600),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (generatedSlots.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.border),
            ),
            child: const Text(
              'No slots generated. Enable Morning or Evening shift with End time after Start time.',
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
          )
        else
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: generatedSlots.map((time) {
              final isAvailable = !blocked.contains(time);
              return InkWell(
                onTap: () {
                  final nextBlocked = Set<String>.from(blocked);
                  if (isAvailable) {
                    nextBlocked.add(time);
                  } else {
                    nextBlocked.remove(time);
                  }
                  _updateActiveMode(
                    _activeMode.copyWith(blockedSlots: nextBlocked),
                  );
                },
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: isAvailable ? const Color(0xFFEFF6FF) : const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: isAvailable ? const Color(0xFFBFDBFE) : AppColors.border,
                      width: isAvailable ? 1.2 : 1,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isAvailable ? Icons.check_circle_rounded : Icons.block_rounded,
                        size: 13,
                        color: isAvailable ? AppColors.primary : AppColors.textMuted,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        time,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: isAvailable ? AppColors.primaryDark : AppColors.textMuted,
                          decoration: isAvailable ? null : TextDecoration.lineThrough,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
      ],
    );
  }

  // =========================================================================
  // DOTTED LINE WIDGET
  // =========================================================================
  Widget _buildDottedLine({
    Color color = const Color(0xFFCBD5E1),
    double height = 1.0,
    double dotWidth = 5.0,
    double spacing = 3.5,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final boxWidth = constraints.constrainWidth();
        if (boxWidth <= 0) return const SizedBox.shrink();
        final count = (boxWidth / (dotWidth + spacing)).floor();
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(count, (_) {
            return SizedBox(
              width: dotWidth,
              height: height,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(height / 2),
                ),
              ),
            );
          }),
        );
      },
    );
  }
}
