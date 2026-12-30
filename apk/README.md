# apk/

Release APKs are copied here after a build. Generated artifacts — do not edit by hand.
Run these commands from a PowerShell session inside the repository.

```powershell
$repoRoot = git rev-parse --show-toplevel
Set-Location (Join-Path $repoRoot 'Source-Code')
flutter create --platforms=android --project-name cycle_track .
```

For Android daily reminders, add this permission above `<application>` in
`Source-Code\android\app\src\main\AndroidManifest.xml`. Set the existing
`<application>` element's `android:label` to `Cycling Log`.

```xml
<uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED" />
```

Add these receivers inside `<application>`:

```xml
<receiver
    android:exported="false"
    android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver" />
<receiver
    android:exported="false"
    android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationBootReceiver">
    <intent-filter>
        <action android:name="android.intent.action.BOOT_COMPLETED" />
        <action android:name="android.intent.action.MY_PACKAGE_REPLACED" />
        <action android:name="android.intent.action.QUICKBOOT_POWERON" />
        <action android:name="com.htc.intent.action.QUICKBOOT_POWERON" />
    </intent-filter>
</receiver>
```

Then resolve dependencies, run the checks and build/copy the APK:

```powershell
$repoRoot = git rev-parse --show-toplevel
Set-Location (Join-Path $repoRoot 'Source-Code')
flutter pub get
flutter analyze
flutter test
flutter build apk --release
Copy-Item .\build\app\outputs\flutter-apk\app-release.apk ..\apk\CycleTrack-1.0.0.apk
```

Install the release build on a connected phone:

```powershell
$repoRoot = git rev-parse --show-toplevel
Set-Location $repoRoot
adb install -r .\apk\CycleTrack-1.0.0.apk
```

Release builds currently use the Flutter debug signing config. Configure a production
keystore before publishing to a store.
