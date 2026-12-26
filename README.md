# Sarthi App

Flutter app for **Sarthi**, a voice-first AI assistant that speaks Hindi, English and Hinglish and does real things on your phone. Backend: [sarthi-backend](https://github.com/ajeetjha12/sarthi-backend).

## Features
- Say "Sarthi" to wake it up (Android), then it keeps listening until you say "out"
- Natural voice replies in Hindi, English or Hinglish
- Calls contacts, opens YouTube and plays songs
- Sends WhatsApp messages and reads recent ones
- Alarms, timers and reminders
- Image generation from text, plus photo and file understanding
- Learns your preferences (thumbs up/down)
- Live web search answers
- App usage time on phone and Mac
- Animated glass-orb splash and voice screen

## Tech stack
- Flutter (Android, Web, macOS)
- Native Kotlin services on Android: wake-word listener, notification listener, accessibility
- WebSocket streaming to the FastAPI backend

Wake word, calls, alarms and WhatsApp actions work only on the Android app (not on web or macOS).

## Run it
```bash
flutter pub get
flutter run
```
The backend address defaults to the hosted server in `lib/config.dart`. You can override it in **Settings > Server** inside the app.

Note: keep `permission_handler` at `^11.3.1`. Newer versions break the Android Gradle build.

## Build a release APK
```bash
flutter build apk --release --dart-define=SARTHI_TOKEN=your_token
```
The token is passed at build time and is not stored in this repo. Create your own signing key and an `android/key.properties` file (both are git-ignored).

## Screenshots
Add your screenshots to `docs/` and link them here.

---
Built by [Ajeet Kumar](https://github.com/ajeetjha12)
