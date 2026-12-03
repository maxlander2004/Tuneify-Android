# Tuneify (Android)

Tuneify for Android: search any song and play it in full, with real background playback.
Press Home or lock your phone and the music keeps going, with controls on the lock screen
and in the notification shade.

## What it does

- **Background playback** — keeps playing with the screen off, in other apps and on the lock screen.
- **Full-length songs** — the app streams the whole track, not a 30-second preview.
- **Search** songs, artists, albums and playlists.
- **Library** — liked songs, your own playlists, recently played, listening stats.
- **Downloads** for offline listening, and a sleep timer.
- **Synced lyrics**, equalizer, queue and shuffle.
- No accounts, no ads, no sign-up.

## Install (Android 7.0 and newer)

**Download:** [Tuneify-1.0.0.apk](https://github.com/maxlander2004/Tuneify-Android/releases/download/v1.0.0/Tuneify-1.0.0.apk) (about 110 MB, works on every phone)

1. Tap the link above on your phone, or open the **Releases** page of this repository.
2. Open the downloaded file and allow "install unknown apps" when Android asks.
3. Open Tuneify, search a song and press play. Press Home or lock the phone — the music keeps going.

Builds from the **Actions** tab work too:

1. Open the **Actions** tab of this repository.
2. Open the newest green **Build Tuneify APK** run.
3. Download the **Tuneify-APK** artifact and unzip it to get `Tuneify.apk`.
4. Tap the file on your phone and allow "install unknown apps" when Android asks.

Updates: install a newer APK over the old one; your library and playlists stay.

## Build it yourself

```shell
flutter pub get
flutter build apk --debug --flavor github
```

The APK lands in `build/app/outputs/flutter-apk/app-github-debug.apk`.

## Credits and license

Tuneify is a rebranded build of [Musify](https://github.com/gokadzev/Musify) by gokadzev,
which is free software under the **GNU General Public License v3**. This project stays under
the same license (see `LICENSE`), keeps the original authors' credits, and its source is
published here, as the GPL requires. Thanks to Musify and to everyone who contributed to it.
