# hazirol_mobile

A new Flutter project.

## Instagram Story

Pass the numeric Meta App ID registered for `com.hazirol.mobile` to Flutter
for both iOS and Android. Use the public App ID only. Never include an app
secret in the build.

```sh
flutter run --dart-define=META_APP_ID="$META_APP_ID"
flutter build appbundle --dart-define=META_APP_ID="$META_APP_ID"
flutter build ipa --dart-define=META_APP_ID="$META_APP_ID"
```

On a device with Instagram installed, open the podium, choose **Paylaş** and
tap **Instagram**. Check that the 1080 × 1920 podium fills the Story editor.
Exit without publishing to finish the check. If the ID is missing or the
Story editor cannot be launched, the app opens the system share sheet.
