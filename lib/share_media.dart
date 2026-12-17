import 'dart:async';

import 'package:flutter/services.dart';
import 'package:share_media/src/event_channel_methods.dart' as methods;
export 'package:share_media/src/event_channel_methods.dart'
    show SharedMediaType, SharedMedia;

/// Thrown through [ShareMedia.onMediaReceived] when shared media is larger
/// than [ShareMedia.maxBytes].
class SharedMediaTooLargeException implements Exception {
  const SharedMediaTooLargeException();

  @override
  String toString() => 'SharedMediaTooLargeException';
}

class ShareMedia {
  /// Creates a [ShareMedia].
  ///
  /// Shared media larger than [maxBytes] is rejected on the platform side
  /// before it reaches Dart, and [onMediaReceived] emits a
  /// [SharedMediaTooLargeException] instead. `null` means no limit.
  ///
  /// The platform side holds a single limit, so if several instances are
  /// used, the limit of the one whose [onMediaReceived] was accessed last
  /// applies.
  ShareMedia({this.maxBytes}) {
    final maxBytes = this.maxBytes;
    if (maxBytes != null) {
      RangeError.checkNotNegative(maxBytes, 'maxBytes');
    }
  }

  final int? maxBytes;

  // The limit is set before listening, so that media shared before Dart
  // started listening is also checked against it.
  late final Stream<methods.SharedMedia> onMediaReceived =
      Stream.fromFuture(methods.ShareMediaHostApi().setMaxBytes(maxBytes))
          .asyncExpand((_) => methods.onMediaReceived())
          .transform(_errorTransformer)
          .asBroadcastStream();

  static final _errorTransformer =
      StreamTransformer<methods.SharedMedia, methods.SharedMedia>.fromHandlers(
        handleError: (error, stackTrace, sink) {
          if (error is PlatformException && error.code == 'fileTooLarge') {
            sink.addError(const SharedMediaTooLargeException(), stackTrace);
          } else {
            sink.addError(error, stackTrace);
          }
        },
      );
}
