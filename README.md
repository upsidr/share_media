# share_media

A Flutter plugin for receiving images and PDFs shared into your app from other apps via the system share sheet (iOS Share Extension and Android `ACTION_SEND` intent).

This plugin is intentionally small — a focused alternative to fuller-featured share-receiving plugins.

- **One item per share.** Only a single shared item is delivered at a time.
- **Images and PDFs today.** Support for additional media types may be added in future releases.
- **No extra dependencies.** A single `Stream<SharedMedia>` is the entire Dart surface.

## Usage

Listen to the `onMediaReceived` stream to receive shared media. Each event is a `SharedMedia` containing the local file `path` and a `type` (`SharedMediaType.image` or `SharedMediaType.pdf`).

```dart
class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  final ShareMedia _shareMedia = ShareMedia();
  StreamSubscription<SharedMedia>? _subscription;

  @override
  void initState() {
    super.initState();
    _subscription = _shareMedia.onMediaReceived.listen((media) {
      switch (media.type) {
        case SharedMediaType.image:
          // Handle image at media.path
          break;
        case SharedMediaType.pdf:
          // Handle PDF at media.path
          break;
      }
    });
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const MaterialApp(home: Home());
}
```

The received file is written to the host app's temporary directory and will be cleaned up by the OS. Copy it elsewhere if you need to persist it.

### Limiting the file size

Pass `maxBytes` to reject shared media larger than the limit. The size is checked on the platform side before the file reaches Dart, and `onMediaReceived` emits a `SharedMediaTooLargeException` instead.

```dart
final shareMedia = ShareMedia(maxBytes: 10 * 1024 * 1024);

shareMedia.onMediaReceived.listen(
  (media) {
    // Handle media.
  },
  onError: (Object error) {
    if (error is SharedMediaTooLargeException) {
      // Tell the user that the file is too large.
    }
  },
);
```

- On Android, the declared size is checked before copying, and the copy stops as soon as the limit is exceeded, so an oversized or endless stream is never fully written.
- On iOS, the size of the file handed over by the Share Extension is checked before it is moved to the temporary directory.

The limit is held by the platform side. If you create several `ShareMedia` instances, the limit of the one whose `onMediaReceived` was accessed last applies.

## iOS Setup

Shared media on iOS is delivered through a Share Extension that hands the file off to the host app via an App Group and a custom URL scheme.

1. Add a Share Extension target to your app in Xcode.
2. Enable the **App Groups** capability on both the host app target and the Share Extension target, sharing the same group identifier (e.g. `group.com.example.app`).
3. Add `AppGroupId` to the `Info.plist` of **both** targets:

```xml
<key>AppGroupId</key>
<string>group.com.example.app</string>
```

4. Register a custom URL scheme on the host app's `Info.plist` in the form `ShareMedia-<your.bundle.id>`:

```xml
<key>CFBundleURLTypes</key>
<array>
  <dict>
    <key>CFBundleURLSchemes</key>
    <array>
      <string>ShareMedia-com.example.app</string>
    </array>
  </dict>
</array>
```

5. Add the `share_media_extension` pod to your Share Extension target in the `Podfile`:

```ruby
target 'Share' do
  use_frameworks!
  pod 'share_media_extension', :path => '.symlinks/plugins/share_media/ios'
end
```

6. In the Share Extension target, make your view controller extend `BaseShareViewController`:

```swift
import share_media_extension

class ShareViewController: BaseShareViewController {}
```

7. Declare the accepted activation rules in the Share Extension's `Info.plist`:

```xml
<key>NSExtension</key>
<dict>
  <key>NSExtensionAttributes</key>
  <dict>
    <key>NSExtensionActivationRule</key>
    <string>
      SUBQUERY (
        extensionItems,
        $extensionItem,
        $extensionItem.attachments.@count == 1 AND
        SUBQUERY (
          $extensionItem.attachments,
          $attachment,
          ANY $attachment.registeredTypeIdentifiers UTI-CONFORMS-TO "public.image" OR
          ANY $attachment.registeredTypeIdentifiers UTI-CONFORMS-TO "com.adobe.pdf"
        ).@count == 1
      ).@count == 1
    </string>
  </dict>
  <key>NSExtensionPointIdentifier</key>
  <string>com.apple.share-services</string>
</dict>
```

Minimum iOS version: **16.0**.

## Android Setup

Declare an `intent-filter` on the activity that should receive shared media in `android/app/src/main/AndroidManifest.xml`:

```xml
<activity
  android:name=".MainActivity"
  ...>
  <intent-filter>
    <action android:name="android.intent.action.SEND" />
    <category android:name="android.intent.category.DEFAULT" />

    <data android:mimeType="image/*" />
    <data android:mimeType="application/pdf" />
  </intent-filter>
</activity>
```

Use `singleTask` or `singleTop` so the existing activity receives the share via `onNewIntent` instead of being recreated.

## API

| Type | Description |
| --- | --- |
| `ShareMedia` | Entry point. Exposes `onMediaReceived` as a broadcast `Stream<SharedMedia>`. Pass `maxBytes` to limit the file size. |
| `SharedMedia` | `path`: absolute path to the shared file in the host app's cache. `type`: `SharedMediaType`. |
| `SharedMediaType` | `image` or `pdf`. |
| `SharedMediaTooLargeException` | Emitted through `onMediaReceived` when shared media is larger than `maxBytes`. |
