/// WebRTC call integration scaffold.
///
/// A production calling system also needs:
/// - Signaling (for example Firestore or a dedicated WebSocket server)
/// - STUN/TURN servers (TURN is essential for many real-world networks)
/// - Call invitation, ringing, accept/reject, hang-up and cleanup logic
/// - Runtime microphone/camera permissions
///
/// No live calls are implemented by this placeholder.
class CallService {
  Future<void> startAudioCall(String peerId) async {
    throw UnimplementedError('Connect signaling + WebRTC before enabling calls.');
  }

  Future<void> startVideoCall(String peerId) async {
    throw UnimplementedError('Connect signaling + WebRTC before enabling calls.');
  }
}
