import 'dart:async';
import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:flutter/material.dart';
import '../../../core/agora_call_controller.dart';
import '../../../core/agora_config.dart';
import '../../../core/app_colors.dart';
import '../../../core/supabase_service.dart';
import '../../../models/appointment.dart';

class PatientVideoConsultationScreen extends StatefulWidget {
  final Appointment appointment;

  const PatientVideoConsultationScreen({
    super.key,
    required this.appointment,
  });

  @override
  State<PatientVideoConsultationScreen> createState() =>
      _PatientVideoConsultationScreenState();
}

class _PatientVideoConsultationScreenState
    extends State<PatientVideoConsultationScreen> {
  final AgoraCallController _call = AgoraCallController();
  StreamSubscription<Appointment?>? _apptSub;
  Offset? _pipPosition;
  bool _doctorEndedSession = false;

  @override
  void initState() {
    super.initState();
    final channelId = AgoraConfig.channelNameFor(
      appointmentId: widget.appointment.id,
      fallback: widget.appointment.tokenNumber ?? 'room',
    );
    _call.initializeAndJoin(
      channelId,
      uid: AgoraConfig.patientUid,
      token: AgoraConfig.patientTempToken,
    );
    _listenToDoctorSession();
  }

  void _listenToDoctorSession() {
    if (!SupabaseService.instance.isReady ||
        !SupabaseService.instance.isUuid(widget.appointment.id)) {
      return;
    }
    _apptSub = SupabaseService.instance
        .streamAppointmentById(widget.appointment.id)
        .listen((appt) {
      if (!mounted || appt == null) return;
      if (!appt.isLiveNow || appt.status != 'Upcoming') {
        if (!_doctorEndedSession) {
          setState(() => _doctorEndedSession = true);
        }
      }
    });
  }

  @override
  void dispose() {
    _apptSub?.cancel();
    _call.dispose();
    super.dispose();
  }

  String _initialsFrom(String name) {
    final clean = name.replaceFirst(RegExp(r'^Dr\.\s*', caseSensitive: false), '');
    final parts = clean.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return (clean.length >= 2 ? clean.substring(0, 2) : clean).toUpperCase();
  }

  Future<void> _confirmLeaveCall() async {
    final leave = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: const Text(
          'Leave Consultation?',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
        ),
        content: Text(
          'Duration: ${_call.formattedDuration}',
          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, false),
            child: const Text('Stay'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogCtx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFEF4444),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Text('Leave Call'),
          ),
        ],
      ),
    );
    if (leave == true && mounted) {
      await _call.leaveAndRelease();
      if (mounted) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;
    const double pipWidth = 88.0;
    const double pipHeight = 120.0;
    _pipPosition ??= Offset(screenSize.width - pipWidth - 16.0, 68.0);

    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: _call,
          builder: (context, _) {
            return Stack(
              children: [
                _buildRemoteDoctorCanvas(),
                Positioned(
                  top: 12,
                  left: 16,
                  right: 16,
                  child: _buildTopBar(),
                ),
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
                    child: _buildLocalPatientPip(
                      width: pipWidth,
                      height: pipHeight,
                    ),
                  ),
                ),
                if (_doctorEndedSession)
                  Positioned(
                    bottom: 98,
                    left: 24,
                    right: 24,
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEF4444),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: const Text(
                          'Doctor has ended this consultation session.',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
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

  Widget _buildRemoteDoctorCanvas() {
    final remoteCtrl = _call.remoteController;
    final remoteUid = _call.remoteUid;

    if (remoteCtrl != null && remoteUid != null && !_call.remoteVideoMuted) {
      return SizedBox.expand(
        child: AgoraVideoView(
          key: ValueKey('pat_remote_$remoteUid'),
          controller: remoteCtrl,
        ),
      );
    }

    final statusLabel = _call.errorMessage != null
        ? _call.errorMessage!
        : _doctorEndedSession
            ? 'Consultation ended by doctor'
            : remoteUid != null
                ? '${widget.appointment.doctorName} turned off camera'
                : _call.localJoined
                    ? 'Connected • Waiting for ${widget.appointment.doctorName}...'
                    : 'Joining encrypted consultation room...';

    return Container(
      width: double.infinity,
      height: double.infinity,
      decoration: const BoxDecoration(
        gradient: RadialGradient(
          center: Alignment.center,
          radius: 1.1,
          colors: [Color(0xFF1E293B), Color(0xFF0F172A)],
        ),
      ),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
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
                    _initialsFrom(widget.appointment.doctorName),
                    style: const TextStyle(
                      fontSize: 36,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                widget.appointment.doctorName,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${widget.appointment.specialty} • Token ${widget.appointment.tokenNumber ?? "#01"}',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12,
                  color: Color(0xFF94A3B8),
                ),
              ),
              const SizedBox(height: 14),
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

  Widget _buildTopBar() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        InkWell(
          onTap: _confirmLeaveCall,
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
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: const Color(0xFF1E293B).withValues(alpha: 0.85),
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
                    fontWeight: FontWeight.w700,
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

  Widget _buildLocalPatientPip({
    double width = 88.0,
    double height = 120.0,
  }) {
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
                  child: Icon(
                    Icons.videocam_off_rounded,
                    size: 20,
                    color: Colors.white54,
                  ),
                ),
              )
            else
              AgoraVideoView(
                key: const ValueKey('pat_local_0'),
                controller: localCtrl,
              ),
            if (_call.isMobilePlatform)
              Positioned(
                top: 4,
                right: 4,
                child: InkWell(
                  onTap: _call.switchCamera,
                  child: Container(
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.55),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.flip_camera_ios_rounded,
                      size: 12,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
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
          _buildCircleBtn(
            icon: _call.isMuted ? Icons.mic_off_rounded : Icons.mic_rounded,
            isActive: !_call.isMuted,
            onTap: _call.toggleMute,
          ),
          _buildCircleBtn(
            icon: _call.isVideoOff
                ? Icons.videocam_off_rounded
                : Icons.videocam_rounded,
            isActive: !_call.isVideoOff,
            onTap: _call.toggleVideo,
          ),
          if (_call.isMobilePlatform)
            _buildCircleBtn(
              icon: Icons.flip_camera_ios_rounded,
              isActive: true,
              onTap: _call.switchCamera,
            ),
          _buildCircleBtn(
            icon: _call.isSpeakerOn
                ? Icons.volume_up_rounded
                : Icons.volume_off_rounded,
            isActive: _call.isSpeakerOn,
            onTap: _call.toggleSpeaker,
          ),
          InkWell(
            onTap: _confirmLeaveCall,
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
          color: isActive
              ? Colors.white.withValues(alpha: 0.12)
              : const Color(0xFFEF4444).withValues(alpha: 0.25),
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
}
