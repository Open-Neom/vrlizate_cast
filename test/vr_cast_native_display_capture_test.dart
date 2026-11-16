import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:vrlizate_cast/domain/services/vr_cast_native_display_capture.dart';
import 'package:vrlizate_cast/domain/services/vr_cast_realtime_host.dart';

const _channel = MethodChannel('FlutterWebRTC.Method');
const _offer = <String, dynamic>{
  'type': 'offer',
  'requestId': 'abababababababababababababababab',
  'sdp':
      'v=0\r\no=- 1 1 IN IP4 127.0.0.1\r\ns=-\r\nt=0 0\r\n'
      'm=video 9 UDP/TLS/RTP/SAVPF 96\r\nc=IN IP4 0.0.0.0\r\n'
      'a=recvonly\r\na=rtcp-mux\r\na=rtpmap:96 VP8/90000\r\n'
      'a=candidate:1 1 udp 2122260223 192.168.1.20 54321 typ host\r\n',
};

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  late bool wasInitialized;
  late List<String> calls;

  void handle(Future<Object?> Function(MethodCall) callback) {
    binding.defaultBinaryMessenger.setMockMethodCallHandler(_channel, (
      call,
    ) async {
      calls.add(call.method);
      if (call.method == 'initialize') return null;
      return callback(call);
    });
  }

  VrCastRealtimeHost host() {
    final result = VrCastRealtimeHost()..setSource(active: true);
    addTearDown(() async {
      await result.stop();
      result.dispose();
    });
    return result;
  }

  setUp(() {
    wasInitialized = WebRTC.initialized;
    WebRTC.initialized = false;
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    calls = [];
  });

  tearDown(() {
    binding.defaultBinaryMessenger.setMockMethodCallHandler(_channel, null);
    WebRTC.initialized = wasInitialized;
    debugDefaultTargetPlatformOverride = null;
  });

  test('iOS cancellation waits for the native acknowledgement', () async {
    final ack = Completer<void>();
    handle((call) async {
      expect(call.method, 'cancelPendingDisplayMedia');
      await ack.future;
      return null;
    });
    var completed = false;
    final pending = VrCastNativeDisplayCapture.cancel().then((_) {
      completed = true;
    });
    await Future<void>.delayed(Duration.zero);
    expect(calls, ['initialize', 'cancelPendingDisplayMedia']);
    expect(completed, isFalse);
    ack.complete();
    await pending;
    expect(completed, isTrue);
  });

  test(
    'repeated idle cancellation invokes the native barrier each time',
    () async {
      handle((call) async => null);
      await VrCastNativeDisplayCapture.cancel();
      await VrCastNativeDisplayCapture.cancel();
      expect(calls, [
        'initialize',
        'cancelPendingDisplayMedia',
        'cancelPendingDisplayMedia',
      ]);
    },
  );

  test('an absent extension cannot acknowledge a privacy barrier', () async {
    handle((call) async => throw MissingPluginException());
    await expectLater(
      VrCastNativeDisplayCapture.cancel(),
      throwsA(isA<MissingPluginException>()),
    );
    await expectLater(
      host().suspendBeforeNavigation(),
      throwsA(isA<MissingPluginException>()),
    );
    expect(calls, isNot(contains('getDisplayMedia')));
  });

  test('native errors propagate instead of acknowledging shutdown', () async {
    handle((call) async => throw PlatformException(code: 'capture-busy'));
    await expectLater(
      VrCastNativeDisplayCapture.cancel(),
      throwsA(isA<PlatformException>()),
    );
  });

  test('non-iOS cancellation does not touch native capture', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    handle((call) async => fail('must not invoke native capture'));
    await VrCastNativeDisplayCapture.cancel();
    await VrCastNativeDisplayCapture.cancel();
    await expectLater(
      host().acceptOffer(_offer),
      throwsA(
        isA<VrCastRealtimeException>().having(
          (error) => error.code,
          'code',
          'capture-platform-unavailable',
        ),
      ),
    );
    expect(calls, isEmpty);
  });

  for (final missing in [true, false]) {
    test(
      'native preflight rejects ${missing ? 'absent' : 'failed'} admission without starting capture',
      () async {
        handle((call) async {
          if (missing) throw MissingPluginException();
          throw PlatformException(code: 'native-failure');
        });
        final sender = host();
        await expectLater(
          sender.acceptOffer(_offer),
          throwsA(
            isA<VrCastRealtimeException>()
                .having(
                  (error) => error.code,
                  'code',
                  'capture-privacy-unavailable',
                )
                .having(
                  (error) => error.statusCode,
                  'status',
                  missing ? 501 : 503,
                ),
          ),
        );
        await sender.stop();
        expect(calls, contains('cancelPendingDisplayMedia'));
        expect(calls, isNot(contains('getDisplayMedia')));
        expect(sender.hasVideoSession, isFalse);
        expect(
          sender.diagnostics['lastFailure'],
          'capture-privacy-unavailable',
        );
      },
    );
  }

  test(
    'native preflight acknowledgement precedes the consent request',
    () async {
      handle((call) async {
        if (call.method == 'cancelPendingDisplayMedia') return null;
        expect(call.method, 'getDisplayMedia');
        // Simulate a user refusal after admission was verified. No fake stream
        // or peer masks the actual default getDisplayMedia/channel path.
        throw PlatformException(code: 'permission-denied');
      });
      await expectLater(
        host().acceptOffer(_offer),
        throwsA(
          isA<VrCastRealtimeException>().having(
            (error) => error.code,
            'code',
            'capture-unavailable',
          ),
        ),
      );
      expect(
        calls.indexOf('cancelPendingDisplayMedia'),
        lessThan(calls.indexOf('getDisplayMedia')),
      );
    },
  );

  test(
    'revoking the source during preflight never opens late consent',
    () async {
      final ack = Completer<void>();
      handle((call) async {
        expect(call.method, 'cancelPendingDisplayMedia');
        await ack.future;
        return null;
      });
      final sender = host();
      final outcome = expectLater(
        sender.acceptOffer(_offer),
        throwsA(
          isA<VrCastRealtimeException>().having(
            (error) => error.code,
            'code',
            'session-cancelled',
          ),
        ),
      );
      await Future<void>.delayed(Duration.zero);
      sender.setSource(active: false);
      await outcome;
      ack.complete();
      await sender.stop();
      expect(calls, isNot(contains('getDisplayMedia')));
    },
  );
}
