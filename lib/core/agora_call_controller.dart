import 'dart:async';
import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';
import 'agora_config.dart';

/// Shared Agora RTC call controller for both Doctor and Patient video screens.
class AgoraCallController extends ChangeNotifier {
  RtcEngine? engine;
  String channelId = '';

  VideoViewController? localController;
  VideoViewController? remoteController;

  bool isInitializing = true;
  bool localJoined = false;
  int? remoteUid;
  bool remoteVideoMuted = false;

  bool isMuted = false;
  bool isVideoOff = false;
  bool isSpeakerOn = true;
  String? errorMessage;

  /// Separate notifier for 1-second ticks so [AgoraVideoView] never rebuilds each second.
  final ValueNotifier<int> durationNotifier = ValueNotifier<int>(0);
  Timer? _timer;
  bool _disposed = false;

  bool get isMobilePlatform =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  String get formattedDuration => formatSeconds(durationNotifier.value);

  static String formatSeconds(int total) {
    final m = (total ~/ 60).toString().padLeft(2, '0');
    final s = (total % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  Future<void> initializeAndJoin(
    String targetChannelId, {
    int uid = 0,
    String? token,
  }) async {
    channelId = targetChannelId;
    isInitializing = true;
    errorMessage = null;
    _safeNotify();

    try {
      if (isMobilePlatform) {
        final statuses = await [
          Permission.camera,
          Permission.microphone,
        ].request();
        final camOk = statuses[Permission.camera]?.isGranted ?? false;
        final micOk = statuses[Permission.microphone]?.isGranted ?? false;
        if (!camOk || !micOk) {
          errorMessage =
              'Camera and microphone permissions are required for video consultation.';
          isInitializing = false;
          _safeNotify();
          return;
        }
      }

      final rtc = createAgoraRtcEngine();
      await rtc.initialize(
        const RtcEngineContext(
          appId: AgoraConfig.appId,
          channelProfile: ChannelProfileType.channelProfileCommunication,
        ),
      );

      rtc.registerEventHandler(
        RtcEngineEventHandler(
          onJoinChannelSuccess: (connection, elapsed) {
            debugPrint(
              '[AgoraCall] Local joined channel=${connection.channelId} uid=${connection.localUid}',
            );
            localJoined = true;
            isInitializing = false;
            errorMessage = null;
            _startTimerIfNeeded();
            _safeNotify();
          },
          onUserJoined: (connection, uid, elapsed) {
            debugPrint(
              '[AgoraCall] Remote user joined uid=$uid channel=${connection.channelId}',
            );
            _attachRemoteUid(rtc, uid, unmute: true);
          },
          onUserOffline: (connection, uid, reason) {
            debugPrint('[AgoraCall] Remote user offline uid=$uid reason=$reason');
            if (remoteUid == uid) {
              remoteUid = null;
              remoteController = null;
              remoteVideoMuted = false;
              _safeNotify();
            }
          },
          onUserMuteVideo: (connection, uid, muted) {
            debugPrint('[AgoraCall] Remote muteVideo uid=$uid muted=$muted');
            if (remoteUid == null) {
              _attachRemoteUid(rtc, uid, unmute: !muted);
              return;
            }
            if (uid == remoteUid) {
              remoteVideoMuted = muted;
              _safeNotify();
            }
          },
          onRemoteVideoStateChanged:
              (connection, uid, state, reason, elapsed) {
            debugPrint(
              '[AgoraCall] Remote video state uid=$uid state=$state reason=$reason',
            );
            final isStopped = state == RemoteVideoState.remoteVideoStateStopped ||
                state == RemoteVideoState.remoteVideoStateFailed;
            if (remoteUid == null) {
              _attachRemoteUid(rtc, uid, unmute: !isStopped);
              return;
            }
            if (uid == remoteUid) {
              remoteVideoMuted = isStopped;
              _safeNotify();
            }
          },
          onLocalVideoStateChanged: (source, state, error) {
            debugPrint(
              '[AgoraCall] Local video state source=$source state=$state err=$error',
            );
          },
          onError: (err, msg) {
            debugPrint('[AgoraCall] Error ${err.name}: $msg');
            if (err == ErrorCodeType.errNotSupported) return;
            if (err == ErrorCodeType.errInvalidToken ||
                err == ErrorCodeType.errTokenExpired) {
              errorMessage =
                  'Agora Token required: Disable Primary Certificate (use App ID-only mode) in Agora Console or set a Temp Token.';
            } else {
              errorMessage = 'Agora error (${err.name}): $msg';
            }
            isInitializing = false;
            _safeNotify();
          },
        ),
      );

      await rtc.enableAudio();
      await rtc.enableVideo();
      try {
        await rtc.enableLocalVideo(true);
      } catch (_) {}
      try {
        await rtc.startPreview();
      } catch (_) {
        // Web / some desktop cameras start preview automatically on joinChannel
      }

      if (isMobilePlatform) {
        try {
          await rtc.setEnableSpeakerphone(isSpeakerOn);
        } catch (_) {}
      }

      engine = rtc;
      localController = VideoViewController(
        rtcEngine: rtc,
        canvas: const VideoCanvas(uid: 0),
      );

      await rtc.joinChannel(
        token: token ?? AgoraConfig.tempToken,
        channelId: targetChannelId,
        uid: uid,
        options: const ChannelMediaOptions(
          clientRoleType: ClientRoleType.clientRoleBroadcaster,
          channelProfile: ChannelProfileType.channelProfileCommunication,
          publishCameraTrack: true,
          publishMicrophoneTrack: true,
          autoSubscribeAudio: true,
          autoSubscribeVideo: true,
        ),
      );

      _safeNotify();
    } catch (e) {
      errorMessage = 'Could not start video call: $e';
      isInitializing = false;
      _safeNotify();
    }
  }

  void _attachRemoteUid(RtcEngine rtc, int uid, {required bool unmute}) {
    final uidChanged = remoteUid != uid;
    remoteUid = uid;
    if (uidChanged || remoteController == null) {
      remoteController = VideoViewController.remote(
        rtcEngine: rtc,
        canvas: VideoCanvas(uid: uid),
        connection: RtcConnection(channelId: channelId),
      );
    }
    if (unmute) {
      remoteVideoMuted = false;
    } else {
      remoteVideoMuted = true;
    }
    _safeNotify();
  }

  void _startTimerIfNeeded() {
    _timer ??= Timer.periodic(const Duration(seconds: 1), (_) {
      if (!_disposed) {
        durationNotifier.value++;
      }
    });
  }

  Future<void> toggleMute() async {
    isMuted = !isMuted;
    _safeNotify();
    try {
      await engine?.muteLocalAudioStream(isMuted);
    } catch (_) {}
  }

  Future<void> toggleVideo() async {
    isVideoOff = !isVideoOff;
    _safeNotify();
    try {
      await engine?.muteLocalVideoStream(isVideoOff);
    } catch (_) {}
  }

  Future<void> switchCamera() async {
    try {
      await engine?.switchCamera();
    } catch (_) {}
  }

  Future<void> toggleSpeaker() async {
    isSpeakerOn = !isSpeakerOn;
    _safeNotify();
    if (isMobilePlatform) {
      try {
        await engine?.setEnableSpeakerphone(isSpeakerOn);
      } catch (_) {}
    }
  }

  Future<void> leaveAndRelease() async {
    _timer?.cancel();
    _timer = null;
    localController = null;
    remoteController = null;
    final rtc = engine;
    engine = null;
    if (rtc != null) {
      try {
        await rtc.leaveChannel();
      } catch (_) {}
      try {
        await rtc.release();
      } catch (_) {}
    }
  }

  void _safeNotify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    leaveAndRelease();
    durationNotifier.dispose();
    super.dispose();
  }
}
