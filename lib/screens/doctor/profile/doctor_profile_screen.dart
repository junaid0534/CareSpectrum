import 'package:flutter/material.dart';
import '../../../core/app_colors.dart';
import '../../../core/biometric_service.dart';
import '../../../core/portal_registry.dart';
import '../../../core/session_manager.dart';
import '../schedule/doctor_schedule_screen.dart';
import '../hospital/doctor_hospital_partnership_screen.dart';
import '../../patient/patient_shell.dart';

class DoctorProfileScreen extends StatefulWidget {
  const DoctorProfileScreen({super.key});

  @override
  State<DoctorProfileScreen> createState() => _DoctorProfileScreenState();
}

class _DoctorProfileScreenState extends State<DoctorProfileScreen> {
  bool _telehealthAvailable = true;
  bool _emergencyAlerts = true;
  bool _isExpertiseExpanded = false;
  bool _biometricEnabled = false;
  bool _biometricBusy = false;

  @override
  void initState() {
    super.initState();
    _loadBiometrics();
  }

  Future<void> _loadBiometrics() async {
    final enabled = await BiometricService.instance.isBiometricEnabled();
    if (!mounted) return;
    setState(() => _biometricEnabled = enabled);
  }

  Future<void> _onToggleBiometrics(bool enable) async {
    if (_biometricBusy) return;
    setState(() => _biometricBusy = true);
    final email = (PortalRegistry.instance.activeDoctor['email'] as String?) ??
        (await SessionManager.instance.getActiveEmail()) ??
        'dr.salman@carespectrum.com';
    if (!mounted) return;
    final next = await BiometricService.instance.toggleFromProfile(
      context,
      enable: enable,
      email: email,
    );
    if (!mounted) return;
    setState(() {
      _biometricEnabled = next;
      _biometricBusy = false;
    });
  }

  final List<String> _specialties = const [
    'Laparoscopic Cholecystectomy',
    'Inguinal Hernia Repair',
    'Appendectomy',
    'Bariatric Surgery',
    'SSI Wound Management',
    'GI Endocrine Surgery',
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            // ==========================================
            // 1. BRAND HEADER (CareSpectrum 48px Standard)
            // ==========================================
            _buildStandardHeader(),

            // ==========================================
            // 2. MAIN SCROLLABLE PROFILE CONTENT
            // ==========================================
            Expanded(
              child: ListView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 30),
                children: [
                  // Doctor Profile Hero Card
                  _buildProfileHeroCard(),

                  const SizedBox(height: 12),

                  // Clinical Performance Metrics Strip (Appointments, Experience, Rating)
                  _buildClinicalMetricsStrip(),

                  const SizedBox(height: 14),

                  // Hospital Affiliations (Clean List)
                  _buildHospitalAffiliationsSection(),

                  const SizedBox(height: 12),

                  // Clinical Expertise (Dropdown Accordion)
                  _buildSpecialtiesDropdown(),

                  const SizedBox(height: 14),

                  // Practice Controls & Account Options (Enlarged & Comfortable)
                  _buildPracticeAndSettingsCard(),

                  const SizedBox(height: 18),

                  // Logout Button (Enlarged)
                  _buildLogoutButton(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // =========================================================================
  // 1. BRAND HEADER (Standard 48px, Radius 22)
  // =========================================================================
  Widget _buildStandardHeader() {
    return Container(
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: 16),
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
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const SizedBox(width: 32),
          const Text(
            'Doctor Profile',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          InkWell(
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Profile edit mode enabled.'),
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
            borderRadius: BorderRadius.circular(8),
            child: Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.border),
              ),
              child: const Center(
                child: Icon(
                  Icons.edit_outlined,
                  size: 15,
                  color: AppColors.primary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================================
  // 2. DOCTOR HERO CARD (Refined & Balanced)
  // =========================================================================
  Widget _buildProfileHeroCard() {
    return Container(
      padding: const EdgeInsets.all(12),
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
          // Doctor Portrait with verified badge
          ListenableBuilder(
            listenable: PortalRegistry.instance,
            builder: (context, _) {
              final doc = PortalRegistry.instance.activeDoctor;
              final name = (doc['name'] as String?) ?? 'Doctor';
              final isDemo = (doc['email'] as String?)?.toLowerCase() ==
                  'dr.salman@carespectrum.com';
              final trimmed = name.replaceFirst('Dr. ', '').trim();
              final initial = trimmed.isEmpty ? 'D' : trimmed[0].toUpperCase();

              return Stack(
                children: [
                  if (isDemo)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Image.network(
                        'https://images.unsplash.com/photo-1612349317150-e413f6a5b16d?w=400&auto=format&fit=crop&q=80',
                        width: 54,
                        height: 54,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                          width: 54,
                          height: 54,
                          color: AppColors.primaryLight,
                          child: Center(
                            child: Text(
                              initial,
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w600,
                                color: AppColors.primaryDark,
                              ),
                            ),
                          ),
                        ),
                      ),
                    )
                  else
                    Container(
                      width: 54,
                      height: 54,
                      decoration: BoxDecoration(
                        color: AppColors.primaryLight,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Center(
                        child: Text(
                          initial,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primaryDark,
                          ),
                        ),
                      ),
                    ),
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: Container(
                      padding: const EdgeInsets.all(1.5),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.verified_rounded,
                        size: 14,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(width: 12),

          // Name, Title & PMC Badge
          Expanded(
            child: ListenableBuilder(
              listenable: PortalRegistry.instance,
              builder: (context, _) {
                final doc = PortalRegistry.instance.activeDoctor;
                final name = (doc['name'] as String?) ?? 'Doctor';
                final specialty = (doc['specialty'] as String?) ?? 'Specialist';
                final qual = (doc['qualification'] as String?) ?? 'MBBS';
                final pmdc = (doc['pmdc'] as String?) ?? 'Verified';

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$specialty • $qual',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                        color: Color(0xFF0284C7),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      padding:
                          const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFFECFDF5),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        '$pmdc • Verified Specialist',
                        style: const TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF047857),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================================
  // 3. CLINICAL METRICS STRIP (3 Clean Metrics: Appointments, Experience, Rating)
  // =========================================================================
  Widget _buildClinicalMetricsStrip() {
    return ListenableBuilder(
      listenable: PortalRegistry.instance,
      builder: (context, _) {
        final doc = PortalRegistry.instance.activeDoctor;
        final exp = (doc['experience'] as String?) ?? '5 Years';
        final fee = (doc['fee'] as String?) ?? 'Rs 3,000';
        return Container(
          padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 10),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildMetricColumn(fee, 'OPD Fee', const Color(0xFF0284C7)),
              Container(width: 1, height: 26, color: AppColors.border),
              _buildMetricColumn(exp, 'Experience', const Color(0xFF10B981)),
              Container(width: 1, height: 26, color: AppColors.border),
              _buildMetricColumn('4.9 ★', 'Rating', const Color(0xFFF59E0B)),
            ],
          ),
        );
      },
    );
  }

  Widget _buildMetricColumn(String val, String label, Color color) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          val,
          style: TextStyle(
            fontSize: 15.5,
            fontWeight: FontWeight.w600,
            color: color,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w500,
            color: AppColors.textMuted,
          ),
        ),
      ],
    );
  }

  // =========================================================================
  // 4. HOSPITAL AFFILIATIONS (Clean, Compact List)
  // =========================================================================
  Widget _buildHospitalAffiliationsSection() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Hospital Affiliations',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
              ),
              Icon(Icons.local_hospital_rounded, size: 16, color: AppColors.primary),
            ],
          ),
          const SizedBox(height: 8),
          _buildHospitalRow(
            hospital: (PortalRegistry.instance.activeDoctor['hospital']
                    as String?) ??
                'Primary Hospital',
            role: 'Primary Consultant',
            badge: 'Primary',
            badgeColor: AppColors.primary,
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 6),
            child: Divider(height: 1, color: AppColors.border),
          ),
          _buildHospitalRow(
            hospital: 'Aga Khan University Hospital',
            role: 'Visiting Consultant • Tue & Thu',
            badge: 'Visiting',
            badgeColor: const Color(0xFF64748B),
          ),
        ],
      ),
    );
  }

  Widget _buildHospitalRow({
    required String hospital,
    required String role,
    required String badge,
    required Color badgeColor,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                hospital,
                style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
              ),
              const SizedBox(height: 1),
              Text(
                role,
                style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w400, color: AppColors.textMuted),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: badgeColor.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Text(
            badge,
            style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w600, color: badgeColor),
          ),
        ),
      ],
    );
  }

  // =========================================================================
  // 5. CLINICAL EXPERTISE (Collapsible Dropdown)
  // =========================================================================
  Widget _buildSpecialtiesDropdown() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          InkWell(
            onTap: () {
              setState(() => _isExpertiseExpanded = !_isExpertiseExpanded);
            },
            borderRadius: BorderRadius.circular(14),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.stars_rounded, size: 18, color: AppColors.primary),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'Clinical Expertise',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      '${_specialties.length} Areas',
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  AnimatedRotation(
                    turns: _isExpertiseExpanded ? 0.5 : 0.0,
                    duration: const Duration(milliseconds: 200),
                    child: const Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 20,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_isExpertiseExpanded) ...[
            const Divider(height: 1, color: AppColors.border),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
              child: Wrap(
                spacing: 6,
                runSpacing: 6,
                children: _specialties.map((spec) {
                  return Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.check_circle_rounded, size: 12, color: Color(0xFF10B981)),
                        const SizedBox(width: 5),
                        Text(
                          spec,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // =========================================================================
  // 6. PRACTICE CONTROLS & SETTINGS (Enlarged & Comfortable Touch Targets)
  // =========================================================================
  Widget _buildPracticeAndSettingsCard() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          // Telehealth Toggle (Enlarged)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Row(
                  children: [
                    Icon(Icons.videocam_outlined, size: 21, color: AppColors.primary),
                    SizedBox(width: 12),
                    Text(
                      'Virtual Teleconsults',
                      style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                    ),
                  ],
                ),
                SizedBox(
                  height: 30,
                  child: Switch.adaptive(
                    value: _telehealthAvailable,
                    activeTrackColor: AppColors.primary,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    onChanged: (val) => setState(() => _telehealthAvailable = val),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: AppColors.border),

          // Emergency SSI Toggle (Enlarged)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Row(
                  children: [
                    Icon(Icons.notifications_active_outlined, size: 21, color: Color(0xFFEF4444)),
                    SizedBox(width: 12),
                    Text(
                      'Critical SSI Alerts',
                      style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                    ),
                  ],
                ),
                SizedBox(
                  height: 30,
                  child: Switch.adaptive(
                    value: _emergencyAlerts,
                    activeTrackColor: const Color(0xFFEF4444),
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    onChanged: (val) => setState(() => _emergencyAlerts = val),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: AppColors.border),

          // Fingerprint Login Toggle
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Row(
                  children: [
                    Icon(
                      Icons.fingerprint_rounded,
                      size: 21,
                      color: AppColors.primary,
                    ),
                    SizedBox(width: 12),
                    Text(
                      'Fingerprint Login',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
                SizedBox(
                  height: 30,
                  child: Switch.adaptive(
                    value: _biometricEnabled,
                    activeTrackColor: AppColors.primary,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    onChanged: _biometricBusy ? null : _onToggleBiometrics,
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: AppColors.border),

          // OPD Schedule (Enlarged row)
          _buildActionRow(
            icon: Icons.schedule_rounded,
            iconColor: AppColors.primary,
            title: 'OPD Schedule & Slots',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const DoctorScheduleScreen()),
              );
            },
          ),
          const Divider(height: 1, color: AppColors.border),

          // Hospital Partnership (Doctor creates Hospital Admin Login)
          _buildActionRow(
            icon: Icons.local_hospital_outlined,
            iconColor: AppColors.secondary,
            title: 'Hospital Partnership',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => DoctorHospitalPartnershipScreen(
                    doctorName: (PortalRegistry.instance.activeDoctor['name']
                            as String?) ??
                        'Dr. Salman Haider',
                  ),
                ),
              );
            },
          ),
          const Divider(height: 1, color: AppColors.border),

          // Switch to Patient Portal (Enlarged row)
          _buildActionRow(
            icon: Icons.swap_horiz_rounded,
            iconColor: const Color(0xFF0284C7),
            title: 'Switch to Patient Portal',
            onTap: () {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const PatientShell()),
              );
            },
          ),
          const Divider(height: 1, color: AppColors.border),

          // Clinical Guidelines (Enlarged row)
          _buildActionRow(
            icon: Icons.menu_book_outlined,
            iconColor: const Color(0xFF8B5CF6),
            title: 'Surgical Protocols & Guidelines',
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Opening surgical protocols...'),
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildActionRow({
    required IconData icon,
    required Color iconColor,
    required String title,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        child: Row(
          children: [
            Icon(icon, size: 21, color: iconColor),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            const Icon(Icons.arrow_forward_ios_rounded, size: 12, color: AppColors.textMuted),
          ],
        ),
      ),
    );
  }

  // =========================================================================
  // 7. LOGOUT BUTTON (Enlarged & Clean)
  // =========================================================================
  Widget _buildLogoutButton() {
    return SizedBox(
      width: double.infinity,
      height: 46,
      child: TextButton.icon(
        onPressed: _confirmLogout,
        icon: const Icon(Icons.logout_rounded, size: 18, color: Color(0xFFEF4444)),
        label: const Text(
          'Log Out from Session',
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
            color: Color(0xFFEF4444),
          ),
        ),
        style: TextButton.styleFrom(
          backgroundColor: const Color(0xFFFEF2F2),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }

  void _confirmLogout() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Log Out', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
        content: Text(
          'Are you sure you want to log out from ${(PortalRegistry.instance.activeDoctor['name'] as String?) ?? 'Doctor'}\'s clinical session?',
          style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel', style: TextStyle(color: AppColors.textMuted, fontWeight: FontWeight.w600)),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              SessionManager.instance.signOutAndNavigate(context);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFEF4444),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              elevation: 0,
            ),
            child: const Text('Log Out', style: TextStyle(fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }
}
