import 'package:share_media/src/event_channel_methods.dart' as methods;
export 'package:share_media/src/event_channel_methods.dart'
    show SharedMediaType, SharedMedia;

class ShareMedia {
  late final Stream<methods.SharedMedia> onMediaReceived = methods
      .onMediaReceived()
      .asBroadcastStream();
}
