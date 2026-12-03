# IDMPHI

Inclusive Digital Meeting Platform for Persons with Hearing Impairment (IDMPHI), with a Kiswahili/English interface, sign-language preferences, meetings, and offline-first local data storage.

## Platform support

The Flutter app can be built for Web, Android, iOS, Windows, macOS, and Linux. Live calls use the Jitsi Meet service:

- **Android and iOS** use the Jitsi Flutter SDK inside the app.
- **Web, Windows, macOS, and Linux** open the same Jitsi room in a browser. Microphone, camera, and screen sharing permissions are managed by that browser.
- **Android** screen sharing is enabled in the Jitsi SDK. **iOS** screen sharing requires a Jitsi Broadcast Upload Extension and Apple signing setup; that extension is not included in this project.
- Captions use the current device microphone through `speech_to_text`; they are not connected to Jitsi's remote participant audio. The operating system or browser recognition service may process audio off-device. Linux speech recognition is not supported by the plugin, browser support varies, and Windows support is beta.
- Android and iOS can translate captions on-device with ML Kit after language models are downloaded. Web and desktop translation uses the community `translator` package and sends caption text to Google's public translation endpoint only after an in-app consent prompt. It is unofficial, can change or fail, and must not be used for confidential meetings.
- **TSL translator** (`/tsl`, from the home screen): speech or typed Swahili/English is turned into illustrated Tanzanian Sign Language signs taken from TSL books 1 and 2 (`assets/signs`, ~470 signs plus the manual alphabet). Names and unknown words are fingerspelled; linking words (ni, na, ya, the, is) are not signed, as in TSL. The meeting room's interpreter window shows the same signs for live captions (press *Start listening*). It is a learning/communication aid, not a replacement for a qualified interpreter. *Sign to voice* (Android only, beta) recognises static hand shapes with the camera.
- The movable/resizable interpreter window can show a live interpreter feed only if one is connected through Jitsi; use Jitsi's own pin controls.
- Final local captions are stored in the device's SQLite database and can be exported as `.txt`. They remain on this device unless the user exports or copies them.
- Rooms are hosted by the public `meet.jit.si` service. Do not treat rooms as private or end-to-end encrypted unless you configure an appropriate Jitsi server and security settings.
- IDMPHI does not currently connect to Jitsi's participant roster or moderator APIs. Waiting room admission, mute-all, meeting lock, shared polls/Q&A, and remote spotlight controls are unavailable; the in-app roster and hand-raise/pin state are local preview state only. Use Jitsi's own controls for actions available in the live meeting.
- In-app chat, private-recipient metadata, attachments, and voice notes are stored on this device. They are not delivered or synchronized to other meeting participants.
- File previews in IDMPHI are local-only. Whole-screen sharing must be started using the live Jitsi client/browser controls.

## Privacy and security

- The local profile is not account authentication or identity verification.
- Local chat and profile data are stored in SQLite without database encryption.
- Meeting links can grant access to a room; share them only with intended participants.
- Do not use this build for confidential meetings or sensitive personal information. A production deployment needs a private, configured meeting service, authentication, and platform-appropriate data protection and review.

## How to Run

```powershell
# First time, or whenever a build/run fails with odd cache errors
# (for example "FormatException ... hooks_runner"):
.\fix_and_run.bat          # cleans caches, gets packages, runs on Windows
# or manually:
flutter clean
flutter pub get
flutter run -d windows      # or: flutter run -d chrome
```

### Android
```powershell
.\fix_and_run.bat android
```
If the build fails with "Could not close incremental caches ... different roots", the project and the pub cache are on different drives; `android/gradle.properties` already sets `kotlin.incremental=false` to avoid it. Keeping the project on C: (or pointing `PUB_CACHE` to the same drive) also helps.

### Tests
```powershell
flutter test
```

### Rebuilding the sign library
`tools/` contains the Python scripts used to cut the sign illustrations out of the TSL PDFs (`extract_signs.py`, `build_manifest.py`, `select.py`, `pack.py`).

## Navigation and meeting roster

- Home is the root screen: pressing back shows "press back again to close", and logging out clears the history so back can never return to a signed-in screen.
- In the meeting room, back asks for confirmation before leaving, then returns to the previous screen (or Home if there is none).
- The participant list starts with only you. On Android/iOS it is filled from the real Jitsi roster and cleared when the call ends. Host controls (mute/remove) are in the Jitsi toolbar.
- Chat and screen-share previews are device-local; syncing them between users needs a backend.
