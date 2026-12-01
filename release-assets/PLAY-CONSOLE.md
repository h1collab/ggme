# Backrooms: Exit Protocol — Play Console

- Android application ID: `com.zorixgames.backrooms.exitprotocol`
- Initial release: 1.10.0 (version code 54), target Android 16 (API 36)
- Publisher label in game: Zorix Games
- Store icon: `exit-protocol-play-icon.png` (512×512 RGBA)
- The AAB is a publishing file, not a directly installable APK. Start with an internal testing release.

## Upload signing

Use Play App Signing with a **separate upload key**. Keep the password-protected
JKS and its password in separate protected backups. The public upload certificate
does not contain your private key and can be registered when requested. Never
commit or upload the JKS, passwords, or client secrets to GitHub. If this package
is already registered on Play, use its existing upload key instead of replacing it.

For a reproducible build, use the repository's `Backrooms Exit Protocol AAB`
workflow on the release branch. The workflow produces an **unsigned** bundle.
Sign it on your own computer (the tool prompts for the keystore password):

```bash
jarsigner -keystore zorix-exit-protocol-upload.jks -storetype JKS \
  -signedjar backrooms-exit-protocol.aab \
  backrooms-exit-protocol-unsigned.aab exit-protocol-upload
jarsigner -verify -verbose -certs backrooms-exit-protocol.aab
```

[Google Play App Signing](https://developer.android.com/studio/publish/app-signing)

## Achievements

In the app's Play Console, create a **Play Games Services** project and an
Android credential for this exact package. Use the SHA-1 of **Google's Play App
Signing certificate** for builds installed from Play; the upload certificate
and your debug certificate are not substitutes. Add tester accounts to both
the internal test and Play Games Services testing, as required.

In the Play Games Services **Achievements** screen, choose **Import
achievements**, then upload `Exit-Protocol-Play-Achievements.zip`. Its English
metadata and Chinese translations include the proper Hidden/Revealed states.
Ensure English (US) and Simplified Chinese are enabled before importing the
optional localization file. Copy the Play Games Services **project ID** and
the real achievement IDs assigned by Play, matching the names to the local
keys in `play-achievement-ids.csv`. No OAuth client secret, JKS or password is
required for this data. Set the following build variables before rebuilding:

- `BACKROOMS_PGS_PROJECT_ID`: the numerical Play Games Services project ID.
- `BACKROOMS_PGS_ACHIEVEMENT_IDS`: JSON object from the local names in
  the mapping CSV to the corresponding Google Play Games achievement IDs.

Without both values the build uses local achievements and does not sign in.
With real IDs, verify a tester can sign in and unlock an achievement in the
Play Games achievement UI. Publish the PGS configuration separately when ready.

[PGS setup](https://developer.android.com/games/pgs/console/setup) ·
[Achievement import](https://developer.android.com/games/pgs/integrate-achievements) ·
[Android target API policy](https://support.google.com/googleplay/android-developer/answer/11926878)

Finish the Play listing, content rating, data-safety and policy declarations
for the actual production configuration. Neither an AAB nor a successful local
test proves Play approval or a live Play Games connection.
