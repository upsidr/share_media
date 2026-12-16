import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartPackageName: 'share_media',
    dartOut: 'lib/src/event_channel_methods.dart',
    kotlinOut:
        'android/src/main/kotlin/com/upsider/share_media/EventChannelMethods.g.kt',
    kotlinOptions: KotlinOptions(package: 'com.upsider.share_media'),
    swiftOut: 'ios/share_media/Sources/share_media/EventChannelMethods.g.swift',
  ),
)
@EventChannelApi()
abstract interface class EventChannelMethods {
  SharedMedia onMediaReceived();
}

@HostApi()
abstract interface class ShareMediaHostApi {
  /// Sets the maximum size in bytes of shared media. `null` means no limit.
  void setMaxBytes(int? maxBytes);
}

class SharedMedia {
  final String path;
  final SharedMediaType type;

  SharedMedia({required this.path, required this.type});
}

enum SharedMediaType { image, pdf }
