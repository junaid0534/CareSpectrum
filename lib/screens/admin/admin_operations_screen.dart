import 'package:flutter/material.dart';
import '../../core/app_colors.dart';

class AdminOperationsScreen extends StatefulWidget {
  const AdminOperationsScreen({super.key});

  @override
  State<AdminOperationsScreen> createState() => _AdminOperationsScreenState();
}

class _AdminOperationsScreenState extends State<AdminOperationsScreen> {
  int _sectionIndex = 0; // 0: Live OT, 1: Bookings, 2: AI Safety

  final List<Map<String, dynamic>> _otRooms = [
    {
      'hospital': 'Shifa International',
      'room': 'OT-1 • Cholecystectomy',
      'surgeon': 'Dr. Salman Haider • 42m',
      'state': 'Live',
      'color': const Color(0xFFEF4444),
    },
    {
      'hospital': 'Aga Khan Hospital',
      'room': 'OT-3 • Cardiac Stent',
      'surgeon': 'Dr. Ayesha Tariq • 18m',
      'state': 'Live',
      'color': const Color(0xFFEF4444),
    },
    {
      'hospital': 'Quaid-e-Azam Intl',
      'room': 'OT-2 • Anesthesia Prep',
      'surgeon': 'Dr. Usman Raza',
      'state': 'Prep',
      'color': const Color(0xFFF59E0B),
    },
  ];

  final List<Map<String, dynamic>> _bookings = [
    {
      'token': '#T-104',
      'patient': 'Junaid Tariq',
      'meta': 'Shifa Intl • Teleconsult • 02:30 PM',
      'status': 'Upcoming',
    },
    {
      'token': '#T-105',
      'patient': 'Amna Bibi',
      'meta': 'Aga Khan • OPD Visit • 03:00 PM',
      'status': 'Upcoming',
    },
    {
      'token': '#T-098',
      'patient': 'Kamran Akmal',
      'meta': 'Shifa Intl • OPD Visit • 11:45 AM',
      'status': 'Done',
    },
  ];

  final List<Map<String, dynamic>> _aiAlerts = [
    {
      'id': '#SSI-94',
      'patient': 'Sadia Nawaz',
      'meta': 'Shifa Intl • Dr. Salman • High Risk (82%)',
      'status': 'Pending',
    },
    {
      'id': '#SSI-89',
      'patient': 'Faisal Mehmood',
      'meta': 'Aga Khan • Dr. Ayesha • Moderate (54%)',
      'status': 'Reviewed',
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: _buildSegmentBar(),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                child: _sectionIndex == 0
                    ? _buildOtRoomsList()
                    : _sectionIndex == 1
                        ? _buildBookingsList()
                        : _buildAiSafetyList(),
              ),
            ),
          ],
        ),
      ),
    );
  }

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
      child: const Center(
        child: Text(
          'Live Monitor',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
            letterSpacing: -0.2,
          ),
        ),
      ),
    );
  }

  Widget _buildSegmentBar() {
    final labels = ['Live OT', 'Bookings', 'AI Safety'];
    return Container(
      height: 36,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: const Color(0xFFE2E8F0),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: List.generate(labels.length, (i) {
          final selected = _sectionIndex == i;
          return Expanded(
            child: InkWell(
              onTap: () => setState(() => _sectionIndex = i),
              borderRadius: BorderRadius.circular(8),
              child: Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: selected ? Colors.white : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  labels[i],
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                    color: selected ? AppColors.primary : AppColors.textSecondary,
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildOtRoomsList() {
    return Column(
      children: _otRooms.map((ot) {
        final color = ot['color'] as Color;
        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      ot['hospital'] as String,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      ot['room'] as String,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      ot['surgeon'] as String,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  ot['state'] as String,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: color,
                  ),
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildBookingsList() {
    return Column(
      children: _bookings.map((b) {
        final upcoming = b['status'] == 'Upcoming';
        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${b['token']} • ${b['patient']}',
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      b['meta'] as String,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: upcoming
                      ? AppColors.primaryLight
                      : AppColors.secondaryLight,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  b['status'] as String,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: upcoming ? AppColors.primaryDark : AppColors.secondary,
                  ),
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildAiSafetyList() {
    return Column(
      children: _aiAlerts.map((item) {
        final pending = item['status'] == 'Pending';
        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${item['id']} • ${item['patient']}',
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: pending
                          ? const Color(0xFFFEF2F2)
                          : AppColors.secondaryLight,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      item['status'] as String,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: pending ? AppColors.error : AppColors.secondary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 3),
              Text(
                item['meta'] as String,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textSecondary,
                ),
              ),
              if (pending) ...[
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  height: 34,
                  child: OutlinedButton(
                    onPressed: () {
                      setState(() => item['status'] = 'Reviewed');
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Escalated to hospital lead.'),
                          behavior: SnackBarBehavior.floating,
                          backgroundColor: AppColors.primary,
                        ),
                      );
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.error,
                      side: const BorderSide(color: Color(0xFFFCA5A5)),
                      textStyle: const TextStyle(
                          fontSize: 11.5, fontWeight: FontWeight.w600),
                    ),
                    child: const Text('Escalate'),
                  ),
                ),
              ],
            ],
          ),
        );
      }).toList(),
    );
  }
}
