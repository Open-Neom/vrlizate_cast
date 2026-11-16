import 'package:flutter/foundation.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';

/// Native admission barrier for the optional foreground iOS capturer.
///
/// Uses the public upstream channel API so Cast can compile with hosted
/// flutter_webrtc. The native `cancelPendingDisplayMedia` extension is supplied
/// by the SDK's documented ReplayKit fork. Missing implementations and native
/// errors deliberately propagate: neither means screen capture has stopped.
abstract final class VrCastNativeDisplayCapture {
  static Future<void> cancel() async {
    // Android is receive-only in this host, and web owns its capture lifecycle.
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.iOS) return;
    await WebRTC.invokeMethod<void, void>('cancelPendingDisplayMedia');
  }
}
