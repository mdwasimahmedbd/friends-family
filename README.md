# Friend's & Family (Android)

Flutter-based social communication app for Android.

## Product scope
- Opens directly to Home using Firebase Anonymous Authentication; no login, phone OTP or password screen.
- Home, Private Chat, Group Chat, Audio/Video Calls, Profile and notification settings.
- Permanent Firebase Authentication UID as the public, immutable app ID. Search by exact UID or display name.
- Private/group text messaging with message actions and delivery/read state.
- Audio/video calling through WebRTC and Firestore signaling.
- AdMob placements: Home banner, Chat List native ad, Profile banner, and post-call interstitials.
- No news feed, Stories, photo upload, voice-message recording, iOS build or cloud file-storage feature.

## Firebase
Project: `friends-family-27a35`

Enable Firebase Anonymous Authentication and Firestore. Deploy the reviewed rules in `firebase/firestore.rules`:

```bash
firebase deploy --only firestore:rules --project friends-family-27a35
```

Do not use open Firestore rules. The app expects authenticated users and membership-checked chat access.

## Android build
The GitHub Actions workflow `.github/workflows/android-build.yml` builds a release APK when manually dispatched. It uses Flutter 3.32.8 and Java 17.

## Calling / TURN
WebRTC uses Google's public STUN server by default. Reliable calling across restrictive mobile networks requires a TURN service. Supply TURN values securely at build time; do not commit credentials:

```bash
flutter build apk --release \
  --dart-define=TURN_URLS=turn:YOUR_TURN_HOST:3478,turns:YOUR_TURN_HOST:5349 \
  --dart-define=TURN_USERNAME=YOUR_USERNAME \
  --dart-define=TURN_CREDENTIAL=YOUR_SECRET
```

Without valid TURN configuration, some peer-to-peer calls may fail on restrictive NAT/firewall networks. The project does not include a TURN provider or credentials.

## Verification
Automated Flutter analysis and Firestore emulator tests are useful checks, but they do not replace testing on two physical Android devices. Verify anonymous sign-in, user search, private/group message send and receive, message actions, notification toggle, incoming-call overlay, audio/video call setup, and ads on devices before release.

## Privacy / security
Do not commit signing keys, service-account credentials, TURN secrets or private tokens. Review Firebase rules and notification worker access before production release.
