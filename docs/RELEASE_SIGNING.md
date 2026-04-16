# Release Signing — Play-Store-Ready APK

The release build in `android/app/build.gradle.kts` reads its signing config
from `android/key.properties` when present, and silently falls back to the
debug keystore otherwise. This keeps `flutter run --release` working for
contributors who haven't generated a keystore, while letting shipping builds
use the real release key.

Follow these steps once per machine to produce a signed release APK.

## 1. Generate the release keystore (one-shot, non-interactive)

From the repo root:

```bash
keytool -genkeypair -v \
    -keystore shuddhomullo-release-key.jks \
    -keyalg RSA -keysize 2048 -validity 10000 \
    -alias shuddhomullo
```

`keytool` will prompt for a store password, a key password, and a
distinguished name. Pick strong passwords and keep the `.jks` file
somewhere safe — losing it means you can never publish an update to the
same Play Store listing.

The `.jks` file is git-ignored (see `.gitignore`). Do NOT commit it.

## 2. Wire up `key.properties`

```bash
cp android/key.properties.template android/key.properties
```

Then edit `android/key.properties` and fill in the values you chose in
step 1:

```
storePassword=YOUR_STORE_PASSWORD
keyPassword=YOUR_KEY_PASSWORD
keyAlias=shuddhomullo
storeFile=../shuddhomullo-release-key.jks
```

`storeFile` is resolved relative to the `android/app/` directory, so
`../shuddhomullo-release-key.jks` points at the repo root. This file is
also git-ignored.

## 3. Read the release SHA-1

```bash
keytool -list -v \
    -keystore shuddhomullo-release-key.jks \
    -alias shuddhomullo
```

Look for the line that starts with `SHA1:`. Copy the colon-separated hex
string.

## 4. Register the SHA-1 with Firebase

Using the Firebase CLI:

```bash
firebase apps:android:sha:create com.shuddhomullo.shuddhomullo <SHA1>
```

Or do it from the Firebase console: Project settings → Your apps →
Android app → Add fingerprint.

## 5. Refresh `google-services.json`

Pick whichever tool you normally use:

```bash
# Option A — flutterfire (also regenerates firebase_options.dart)
flutterfire configure --project=shuddhomullo-demo

# Option B — Firebase CLI, if you only need the Android config
firebase apps:sdkconfig ANDROID <APP_ID>
```

Drop the refreshed `google-services.json` into `android/app/`.

## 6. Build the signed APK

```bash
flutter build apk --release
```

The output lives at `build/app/outputs/flutter-apk/app-release.apk`.

---

## Gotcha: Google Sign-In will break without step 4

The single most common release-build bug is Google Sign-In failing with
`ApiException: 10` (`DEVELOPER_ERROR`) because the release keystore's
SHA-1 was never added to Firebase / GCP. Debug builds work, release
builds don't. If sign-in works in debug but fails in release, re-check
that the release SHA-1 from step 3 is registered and that you've pulled
a fresh `google-services.json`.
