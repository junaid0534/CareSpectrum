import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:flutter/material.dart';
import '../../../core/agora_call_controller.dart';
import '../../../core/agora_config.dart';
import '../../../core/app_colors.dart';
import '../../../core/supabase_service.dart';
import '../prescription/doctor_prescription_screen.dart';

class DoctorVideoConsultationScreen extends StatefulWidget {
  final String? appointmentId;
  final String? patientId;
  final String patientName;
  final String patientAgeGender;
  final String clinicalNote;
  final String tokenNumber;
  final String initials;

  const DoctorVideoConsultationScreen({
    super.key,
    this.appointmentId,
    this.patientId,
    this.patientName = 'Junaid Tariq',
    this.patientAgeGender = '24 Y • Male',
    this.clinicalNote = 'Post-Op Review',
    this.tokenNumber = 'Token #03',
    this.initials = 'JT',
  });

  @override
  State<DoctorVideoConsultationScreen> createState() =>
      _DoctorVideoConsultationScreenState();
}

class _DoctorVideoConsultationScreenState
    extends State<DoctorVideoConsultationScreen> {
  final AgoraCallController _call = AgoraCallController();
  bool _prescriptionSent = false;
  bool _callLiveCleared = false;

  // Draggable PiP (Self-preview) Offset
  Offset? _pipPosition;

  bool get _hasLiveAppointment =>
      widget.appointmentId != null &&
      SupabaseService.instance.isReady &&
      SupabaseService.instance.isUuid(widget.appointmentId!);

  @override
  void initState() {
    super.initState();
    final channelId = AgoraConfig.channelNameFor(
      appointmentId: widget.appointmentId,
      fallback: widget.tokenNumber,
    );
    _call.initializeAndJoin(
      channelId,
      uid: AgoraConfig.doctorUid,
      token: AgoraConfig.doctorTempToken,
    );
    if (_hasLiveAppointment) {
      SupabaseService.instance
          .setAppointmentCallLive(
            appointmentId: widget.appointmentId!,
            isLive: true,
          )
          .catchError((e) => debugPrint('Failed to set call live: $e'));
    }
  }

  @override
  void dispose() {
    if (_hasLiveAppointment && !_callLiveCleared) {
      _callLiveCleared = true;
      SupabaseService.instance
          .setAppointmentCallLive(
            appointmentId: widget.appointmentId!,
            isLive: false,
          )
          .catchError((e) => debugPrint('Failed to clear live call: $e'));
    }
    _call.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;
    const double pipWidth = 84.0;
    const double pipHeight = 114.0;

    _pipPosition ??= Offset(screenSize.width - pipWidth - 16.0, 68.0);

    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: _call,
          builder: (context, _) {
            return Stack(
              children: [
                // ==========================================
                // 1. MAIN PATIENT VIDEO CANVAS
                // ==========================================
                _buildVideoCanvas(),

                // ==========================================
                // 2. TOP MINIMAL BAR
                // ==========================================
                Positioned(
                  top: 12,
                  left: 16,
                  right: 16,
                  child: _buildTopBar(),
                ),

                // ==========================================
                // 3. DOCTOR SELF PiP (Draggable anywhere on screen)
                // ==========================================
                Positioned(
                  left: _pipPosition!.dx,
                  top: _pipPosition!.dy,
                  child: GestureDetector(
                    onPanUpdate: (details) {
                      setState(() {
                        final newX = (_pipPosition!.dx + details.delta.dx)
                            .clamp(12.0, screenSize.width - pipWidth - 12.0);
                        final newY = (_pipPosition!.dy + details.delta.dy)
                            .clamp(56.0, screenSize.height - pipHeight - 90.0);
                        _pipPosition = Offset(newX, newY);
                      });
                    },
                    child: _buildDoctorPip(width: pipWidth, height: pipHeight),
                  ),
                ),

                // ==========================================
                // 4. RX SENT NOTIFICATION PILL
                // ==========================================
                if (_prescriptionSent)
                  Positioned(
                    bottom: 96,
                    left: 24,
                    right: 24,
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                        decoration: BoxDecoration(
                          color: const Color(0xFF10B981),
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.3),
                              blurRadius: 8,
                            ),
                          ],
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.check_rounded, size: 15, color: Colors.white),
                            SizedBox(width: 6),
                            Text(
                              'Prescription Sent ✓',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                // ==========================================
                // 6. BOTTOM ACTION CONTROLS DOCK
                // ==========================================
                Positioned(
                  bottom: 18,
                  left: 20,
                  right: 20,
                  child: _buildActionDock(),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  // =========================================================================
  // MAIN PATIENT VIDEO CANVAS (Live Agora Remote View or Waiting State)
  // =========================================================================
  Widget _buildVideoCanvas() {
    final remoteCtrl = _call.remoteController;
    final remoteUid = _call.remoteUid;

    if (remoteCtrl != null && remoteUid != null && !_call.remoteVideoMuted) {
      return SizedBox.expand(
        child: AgoraVideoView(
          key: ValueKey('doc_remote_$remoteUid'),
          controller: remoteCtrl,
        ),
      );
    }

    final statusLabel = _call.errorMessage != null
        ? _call.errorMessage!
        : remoteUid != null
            ? '${widget.patientName} turned off camera'
            : _call.localJoined
                ? 'Room Live • Waiting for ${widget.patientName} to join...'
                : 'Connecting encrypted video room...';

    return Container(
      width: double.infinity,
      height: double.infinity,
      decoration: const BoxDecoration(
        gradient: RadialGradient(
          center: Alignment.center,
          radius: 1.1,
          colors: [
            Color(0xFF1E293B),
            Color(0xFF0F172A),
          ],
        ),
      ),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Patient Avatar Visual
              Container(
                width: 104,
                height: 104,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFF0284C7).withValues(alpha: 0.15),
                  border: Border.all(
                    color: const Color(0xFF0284C7).withValues(alpha: 0.5),
                    width: 2,
                  ),
                ),
                child: Center(
                  child: Text(
                    widget.initials,
                    style: const TextStyle(
                      fontSize: 38,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Patient Name
              Text(
                widget.patientName,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 3),

              // Subtitle
              Text(
                '${widget.tokenNumber} • ${widget.clinicalNote}',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: Color(0xFF94A3B8),
                ),
              ),
              const SizedBox(height: 14),

              // Live Connection / Error Pill
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(
                  color: _call.errorMessage != null
                      ? const Color(0xFFEF4444).withValues(alpha: 0.2)
                      : Colors.white.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: _call.errorMessage != null
                        ? const Color(0xFFEF4444).withValues(alpha: 0.5)
                        : Colors.white.withValues(alpha: 0.12),
                  ),
                ),
                child: Text(
                  statusLabel,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                    color: _call.errorMessage != null
                        ? const Color(0xFFFCA5A5)
                        : Colors.white70,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // =========================================================================
  // TOP MINIMAL STATUS BAR
  // =========================================================================
  Widget _buildTopBar() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        // Back Button
        InkWell(
          onTap: _handleEndCall,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.arrow_back_rounded, size: 18, color: Colors.white),
          ),
        ),

        // Center Live Time Capsule
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: const Color(0xFF1E293B).withValues(alpha: 0.8),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: _call.remoteUid != null
                      ? const Color(0xFF10B981)
                      : const Color(0xFFF59E0B),
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              ValueListenableBuilder<int>(
                valueListenable: _call.durationNotifier,
                builder: (_, sec, __) => Text(
                  AgoraCallController.formatSeconds(sec),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                _call.remoteUid != null ? '• LIVE' : '• WAITING',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: _call.remoteUid != null
                      ? const Color(0xFF10B981)
                      : const Color(0xFFF59E0B),
                ),
              ),
            ],
          ),
        ),

        // Speaker Toggle Button
        InkWell(
          onTap: _call.toggleSpeaker,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              _call.isSpeakerOn
                  ? Icons.volume_up_rounded
                  : Icons.volume_off_rounded,
              size: 18,
              color: Colors.white,
            ),
          ),
        ),
      ],
    );
  }

  // =========================================================================
  // DOCTOR SELF PiP (Draggable Card with Live Camera Preview)
  // =========================================================================
  Widget _buildDoctorPip({double width = 84.0, double height = 114.0}) {
    final localCtrl = _call.localController;
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.primary, width: 1.8),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.4),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Stack(
          children: [
            if (_call.isVideoOff || localCtrl == null)
              Container(
                color: const Color(0xFF0F172A),
                child: const Center(
                  child: Icon(Icons.videocam_off_rounded, size: 20, color: Colors.white54),
                ),
              )
            else
              AgoraVideoView(
                key: const ValueKey('doc_local_0'),
                controller: localCtrl,
              ),

            // Mini Camera Switcher
            if (_call.isMobilePlatform)
              Positioned(
                top: 3,
                right: 3,
                child: InkWell(
                  onTap: _call.switchCamera,
                  child: Container(
                    width: 20,
                    height: 20,
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.5),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.flip_camera_ios_rounded, size: 11, color: Colors.white),
                  ),
                ),
              ),

            // "You"
            Positioned(
              bottom: 3,
              left: 4,
              right: 4,
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 1),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(3),
                ),
                child: const Text(
                  'You',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 8,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }


  // =========================================================================
  // BOTTOM ACTION DOCK (Clean circular icons, no text labels)
  // =========================================================================
  Widget _buildActionDock() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B).withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.3),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          // 1. Mic
          _buildCircleBtn(
            icon: _call.isMuted ? Icons.mic_off_rounded : Icons.mic_rounded,
            isActive: !_call.isMuted,
            onTap: _call.toggleMute,
          ),

          // 2. Video
          _buildCircleBtn(
            icon: _call.isVideoOff ? Icons.videocam_off_rounded : Icons.videocam_rounded,
            isActive: !_call.isVideoOff,
            onTap: _call.toggleVideo,
          ),

          // 3. E-Prescribe (Opens clean separate E-Prescription screen)
          InkWell(
            onTap: _openPrescriptionScreen,
            borderRadius: BorderRadius.circular(16),
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  const Icon(Icons.edit_note_rounded, size: 22, color: Colors.white),
                  Positioned(
                    top: 6,
                    right: 6,
                    child: Container(
                      width: 7,
                      height: 7,
                      decoration: const BoxDecoration(
                        color: Color(0xFF10B981),
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // 4. Vitals
          _buildCircleBtn(
            icon: Icons.monitor_heart_outlined,
            isActive: true,
            onTap: _showVitalsModal,
          ),

          // 5. End Call (Crimson red)
          InkWell(
            onTap: _handleEndCall,
            borderRadius: BorderRadius.circular(16),
            child: Container(
              width: 44,
              height: 44,
              decoration: const BoxDecoration(
                color: Color(0xFFEF4444),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.call_end_rounded, size: 20, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCircleBtn({
    required IconData icon,
    required bool isActive,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: isActive ? Colors.white.withValues(alpha: 0.12) : const Color(0xFFEF4444).withValues(alpha: 0.25),
          shape: BoxShape.circle,
        ),
        child: Icon(
          icon,
          size: 20,
          color: isActive ? Colors.white : const Color(0xFFEF4444),
        ),
      ),
    );
  }

  // =========================================================================
  // OPEN DEDICATED E-PRESCRIPTION SCREEN
  // =========================================================================
  Future<void> _openPrescriptionScreen() async {
    final sent = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => DoctorPrescriptionScreen(
          appointmentId: widget.appointmentId,
          patientId: widget.patientId,
          patientName: widget.patientName,
          patientAgeGender: widget.patientAgeGender,
          mrn: widget.tokenNumber,
          diagnosis: widget.clinicalNote,
        ),
      ),
    );

    if (sent == true && mounted) {
      setState(() {
        _prescriptionSent = true;
      });
    }
  }

  // =========================================================================
  // QUICK VITALS MODAL (Compact)
  // =========================================================================
  void _showVitalsModal() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 32,
                  height: 3,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Live Telemetry',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  _buildMiniVitalCard('Heart Rate', '76 bpm', Icons.favorite_rounded, const Color(0xFFEF4444)),
                  const SizedBox(width: 8),
                  _buildMiniVitalCard('Blood Pressure', '120/80', Icons.speed_rounded, const Color(0xFF0284C7)),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  _buildMiniVitalCard('SpO2', '99 %', Icons.air_rounded, const Color(0xFF10B981)),
                  const SizedBox(width: 8),
                  _buildMiniVitalCard('Temp', '98.4 °F', Icons.thermostat_rounded, const Color(0xFFF59E0B)),
                ],
              ),
              const SizedBox(height: 10),
            ],
          ),
        );
      },
    );
  }

  Widget _buildMiniVitalCard(String label, String value, IconData icon, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Icon(icon, size: 15, color: color),
            const SizedBox(width: 6),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: color),
                ),
                Text(
                  label,
                  style: const TextStyle(fontSize: 9, color: AppColors.textMuted),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // =========================================================================
  // END CALL HANDLER
  // =========================================================================
  Future<void> _endConsultation({required bool markCompleted}) async {
    await _call.leaveAndRelease();
    if (_hasLiveAppointment) {
      _callLiveCleared = true;
      try {
        if (markCompleted) {
          await SupabaseService.instance.updateAppointmentStatus(
            appointmentId: widget.appointmentId!,
            status: 'Completed',
            isLiveNow: false,
          );
        } else {
          await SupabaseService.instance.setAppointmentCallLive(
            appointmentId: widget.appointmentId!,
            isLive: false,
          );
        }
      } catch (_) {}
    }
    if (mounted) Navigator.pop(context);
  }

  void _handleEndCall() {
    showDialog(
      context: context,
      builder: (dialogCtx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          title: const Text('End Consultation?', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
          content: Text(
            'Duration: ${_call.formattedDuration}',
            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx),
              child: const Text('Stay'),
            ),
            if (_hasLiveAppointment)
              OutlinedButton(
                onPressed: () {
                  Navigator.pop(dialogCtx);
                  _endConsultation(markCompleted: true);
                },
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF047857),
                  side: const BorderSide(color: Color(0xFF10B981)),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                child: const Text('End & Complete'),
              ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(dialogCtx);
                _endConsultation(markCompleted: false);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFEF4444),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              child: const Text('End Call'),
            ),
          ],
        );
      },
    );
  }
}
