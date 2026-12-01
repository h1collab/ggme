# Play Games Services for the Android build

The Android app always has local achievements. The optional Play Games Services v2 bridge mirrors earned unlocks to Google after authentication, and adds a button opening Google's achievements list. It does not import cloud state into the campaign save, request server auth codes, or prevent offline play. With no configuration, the export includes no Play Games SDK or sign-in.

## One-time Play Console setup

1. Define the Android app under the actual production application ID and configure **Play Games Services > Setup and management > Configuration**. Get the numeric **Play Games project ID** (not the OAuth client ID).
2. Link the matching Android credential using the production package and the SHA-1 of Google's **app signing certificate** in **App integrity**. For a build sideloaded with a different certificate, add a separate Android credential with that certificate's SHA-1 if testing requires it.
3. Create and save 10 *standard* achievements. Use the same names, localized descriptions, points and initial states as the in-game catalog. Copy each assigned ID into the map below. Hidden achievements' names should not be displayed before unlocking. Google uses 100 XP per point; it does not read or assign the XP from the client's local UI.
4. Add opted-in testers to Play Games Services testing (or use eligible test-track users), and test from a Play-signed internal build on a device with Play Games installed. Verify unlocks and the platform list before publishing the Play Games configuration. The build pipeline does not publish to either Play Games or the Play Store.

- [Google guide: set up Play Games Services](https://developer.android.com/games/pgs/console/setup)
- [Google guide: platform authentication for Android](https://developer.android.com/games/pgs/android/android-signin)
- [Google guide: achievement limits and points](https://developer.android.com/games/pgs/achievements)

## Build inputs and checks

Set `BACKROOMS_PGS_PROJECT_ID` and `BACKROOMS_PGS_ACHIEVEMENT_IDS` as protected CI variables or shell environment variables. The second is a JSON object with the 10 keys below and actual opaque Play Console IDs as string values. No upload key, signing password or OAuth client secret belongs in this configuration.

```text
first_exit
dont_look_back
that_door_wasnt_there
it_saw_you
you_never_left
steel_door
power_restored
on_the_air
below_the_surface
floor_1000
```

With the official Android Gradle build template installed at `android/build`, run `python3 tools/apply_backrooms_play_games.py` **before** the export. An incomplete pair fails the build configuration. With neither input the same script removes any prior integration and leaves the offline achievement system intact. Do not reinstall the Godot template after applying the overlay. Use `python3 tools/check_backrooms_play_games_overlay.py /path/to/android_source.zip` to test configuration validation, insertion and removal against the actual template.

For an Android tester, open the in-game achievements menu and choose **Google Play Games**. An existing compatible profile can authenticate in the background. The game won't prompt a player to create a profile unless they explicitly open the Play Games achievements list. The local saves remain authoritative; failed network requests are retried after resuming while Play Games is available. Register the real values and run an end-to-end account test before claiming live Google synchronization.
