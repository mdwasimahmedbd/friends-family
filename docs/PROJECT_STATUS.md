# Project status — Android

This repository contains the Friend's & Family Android Flutter application and its Firebase-backed features. It is not yet certified as production-ready; physical-device testing and production service configuration remain required.

## Included in the app
- Direct Home launch with silent Firebase Anonymous Authentication.
- Home, Chats, Calls and Profile navigation.
- Permanent Firebase UID shown in Profile; user search by exact UID and display name.
- Private and group chat screens with Firestore-backed text messages.
- Message actions including reply, edit, delete, pin, reactions, forwarding and delivery/read state where supported by the UI/service.
- Group creation and member-management screens.
- WebRTC audio/video call signaling, incoming-call overlay while the app is open, and call history.
- Notification master setting for device notifications.
- AdMob banner, native chat-list and post-call interstitial integration.

## Explicitly out of scope
- iOS.
- Stories and news feed.
- Profile-photo upload, media upload and Firebase Storage features.
- Voice-message recording.

## Work still required before production
- Configure a real TURN provider and protected credentials. STUN alone cannot connect every network.
- Test real private and group message sends from two authenticated Android devices. Emulator rule tests do not prove the phone's permission-denied issue is resolved.
- Test incoming calls, accept/reject, call teardown, audio/video permissions and network switching on multiple networks/devices.
- Verify push notifications in foreground/background/terminated states and confirm that disabling notifications leaves the in-app call overlay active while the app is running.
- Review deployed Firestore rules against every client operation and test negative/unauthorized access.
- Verify AdMob consent, test-device behavior, frequency and placement policies.
- Run Flutter static analysis and automated Firestore emulator tests; resolve all actionable failures.
- Perform a complete release APK install and regression test on a physical Android phone.

A successful CI build or emulator test alone is not proof that every feature works in production.
