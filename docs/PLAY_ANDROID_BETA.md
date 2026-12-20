# Build the Android Play beta

The APK preset/workflow is for sideload testing, not Play. The Play export must use a specific, verified release commit. Do not upload the APK, a debug-signed bundle, or the staging bundle.

1. In Play Console, verify that the app's package is **`io.github.sillycrap.grandadventures`**. Check the highest version code previously used across all tracks and in App Bundle Explorer. Choose a greater integer (the first published upload can use a confirmed unused value; do not assume the existing APK preset's `1` is free). Record the **upload key certificate**'s SHA-256 from App integrity, not the app signing certificate. If the existing upload key isn't available, recover/reset access via Play Console; don't replace it silently.
2. On a build machine with Godot 4.8 stable, install the matching export templates including `android_source.zip`. Configure the Android SDK (API 36 and build-tools 36.1.0) and a compatible full JDK in Godot Editor Settings. A JRE alone is not enough. Have bundletool, jarsigner, keytool and readelf available for validation.
3. Use the separate Play staging preset; it leaves the sideload preset intact and marks the game with `play_store`. The output is deliberately unsigned. Example (replace placeholders with actual release inputs):

   ```bash
   python3 tools/prepare_android_aab.py --checkout /path/to/game \
     --commit FULL_VERIFIED_RELEASE_SHA --version 0.4.0 \
     --highest-play-code CURRENT_MAX --version-code NEXT_CODE \
     --out ./UNSIGNED-GrandAdventures-0.4.0.aab
   ```

4. Sign **locally** with the existing registered upload key or the team's approved signing workflow. Do not send the keystore or passwords through chat, the repository, or build logs. With the JDK, run this on the keyholder's computer and let it prompt for passwords:

   ```bash
   jarsigner -keystore /local/path/to/existing-upload-keystore \
     -signedjar GrandAdventures-0.4.0.aab \
     UNSIGNED-GrandAdventures-0.4.0.aab UPLOAD_KEY_ALIAS
   ```

5. Verify before handing off:

   ```bash
   AAB=GrandAdventures-0.4.0.aab
   java -jar /path/to/bundletool.jar validate --bundle="$AAB"
   java -jar /path/to/bundletool.jar dump manifest --bundle="$AAB" --module=base
   java -jar /path/to/bundletool.jar dump config --bundle="$AAB" | grep PAGE_ALIGNMENT_16K
   jarsigner -verify -verbose -certs "$AAB"
   keytool -printcert -jarfile "$AAB"
   sha256sum "$AAB"
   ```

   Check the manifest confirms the expected package, selected code, visible version `0.4.0`, target API 36 and non-debuggable release. Check signature verification reports `jar verified`, no unsigned game entries, and the signer certificate SHA-256 exactly matches the registered **upload** certificate. A self-issued upload certificate can generate trust-chain warnings; the public fingerprint and content signature still need to match. For ELF alignment, extract each shipped `.so` and run `readelf -lW library.so`; every LOAD alignment must be at least `0x4000`. Confirm `base/lib/arm64-v8a/` contains the Godot library. If build size approaches Play's limits, check Google Play's compressed download estimate on the target device set; AAB ZIP size alone isn't the same measurement. Smoke-test a bundletool-generated install on an Android device. The keyholder uploads the verified signed AAB to the desired test track.

## Primary references

- [Godot 4.8 Android Gradle export](https://docs.godotengine.org/en/4.8/tutorials/export/android_gradle_build.html)
- [Godot 4.8 Android SDK/Gradle defaults](https://github.com/godotengine/godot/blob/4.8-stable/platform/android/java/app/config.gradle)
- [Google Play target API policy](https://support.google.com/googleplay/android-developer/answer/11926878)
- [Android's 16 KB page-size checks](https://developer.android.com/guide/practices/page-sizes)
- [Android app signing and upload keys](https://developer.android.com/studio/publish/app-signing)
