import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:share_media/share_media.dart';
import 'package:share_media/src/event_channel_methods.dart' as methods;

const _setMaxBytesChannel = BasicMessageChannel<Object?>(
  'dev.flutter.pigeon.share_media.ShareMediaHostApi.setMaxBytes',
  methods.ShareMediaHostApi.pigeonChannelCodec,
);
const _onMediaReceivedChannel = EventChannel(
  'dev.flutter.pigeon.share_media.EventChannelMethods.onMediaReceived',
  methods.pigeonMethodCodec,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late List<String> calls;
  late void Function(MockStreamHandlerEventSink sink) onListen;

  setUp(() {
    calls = [];
    onListen = (_) {};
    messenger.setMockDecodedMessageHandler<Object?>(_setMaxBytesChannel, (
      message,
    ) async {
      calls.add('setMaxBytes(${(message! as List<Object?>).single})');
      return <Object?>[null];
    });
    messenger.setMockStreamHandler(
      _onMediaReceivedChannel,
      MockStreamHandler.inline(
        onListen: (_, sink) {
          calls.add('listen');
          onListen(sink);
        },
      ),
    );
    addTearDown(() {
      messenger.setMockDecodedMessageHandler<Object?>(
        _setMaxBytesChannel,
        null,
      );
      messenger.setMockStreamHandler(_onMediaReceivedChannel, null);
    });
  });

  group('When onMediaReceived is listened to', () {
    group('Given maxBytes is passed', () {
      test('Then maxBytes is set before listening', () async {
        final completer = Completer<void>();
        onListen = (_) => completer.complete();

        final subscription = ShareMedia(
          maxBytes: 100,
        ).onMediaReceived.listen((_) {});
        addTearDown(subscription.cancel);
        await completer.future;

        expect(calls, ['setMaxBytes(100)', 'listen']);
      });
    });

    group('Given maxBytes is not passed', () {
      test('Then null is set as maxBytes', () async {
        final completer = Completer<void>();
        onListen = (_) => completer.complete();

        final subscription = ShareMedia().onMediaReceived.listen((_) {});
        addTearDown(subscription.cancel);
        await completer.future;

        expect(calls, ['setMaxBytes(null)', 'listen']);
      });
    });

    group('Given the platform sends shared media', () {
      test('Then the media is emitted', () async {
        onListen = (sink) => sink.success(
          methods.SharedMedia(path: 'path', type: SharedMediaType.pdf),
        );

        final media = await ShareMedia(maxBytes: 100).onMediaReceived.first;

        expect(media.path, 'path');
        expect(media.type, SharedMediaType.pdf);
      });
    });

    group('Given the platform sends a fileTooLarge error', () {
      test('Then SharedMediaTooLargeException is emitted', () async {
        onListen = (sink) => sink.error(code: 'fileTooLarge');

        await expectLater(
          ShareMedia(maxBytes: 100).onMediaReceived.first,
          throwsA(isA<SharedMediaTooLargeException>()),
        );
      });
    });

    group('Given the platform sends another error', () {
      test('Then the PlatformException is emitted as is', () async {
        onListen = (sink) => sink.error(code: 'copyError');

        await expectLater(
          ShareMedia(maxBytes: 100).onMediaReceived.first,
          throwsA(
            isA<PlatformException>().having((e) => e.code, 'code', 'copyError'),
          ),
        );
      });
    });
  });

  group('When ShareMedia is created with a negative maxBytes', () {
    test('Then a RangeError is thrown', () {
      expect(() => ShareMedia(maxBytes: -1), throwsRangeError);
    });
  });
}
