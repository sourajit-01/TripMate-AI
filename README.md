<h1 align="center">🧭 TripMate AI</h1>

<p align="center"><strong>Plan. Travel. Discover.</strong></p>

<p align="center">
  <a href="https://github.com/sourajit-01/TripMate-AI/releases/download/v1.0.2/TripMate-AI.apk"><img alt="Download APK" src="https://img.shields.io/badge/Download-APK-34A853?style=for-the-badge&logo=android&logoColor=white"></a>
  <a href="https://github.com/sourajit-01/TripMate-AI/releases/tag/v1.0.2"><img alt="Version" src="https://img.shields.io/badge/Version-v1.0.2-blue?style=for-the-badge"></a>
  <img alt="Status" src="https://img.shields.io/badge/Status-Pre--release-orange?style=for-the-badge">
  <img alt="Android" src="https://img.shields.io/badge/Android-3DDC84?style=for-the-badge&logo=android&logoColor=white">
  <img alt="Tests" src="https://img.shields.io/badge/Tests-17%20passed-34A853?style=for-the-badge">
</p>

<p align="center">
  <img alt="Flutter" src="https://img.shields.io/badge/Flutter-02569B?style=for-the-badge&logo=flutter&logoColor=white">
  <img alt="Dart" src="https://img.shields.io/badge/Dart-0175C2?style=for-the-badge&logo=dart&logoColor=white">
  <img alt="Firebase" src="https://img.shields.io/badge/Firebase-FFCA28?style=for-the-badge&logo=firebase&logoColor=black">
  <img alt="Supabase" src="https://img.shields.io/badge/Supabase-3FCF8E?style=for-the-badge&logo=supabase&logoColor=white">
  <img alt="Gemini" src="https://img.shields.io/badge/Gemini-AI-8E75B2?style=for-the-badge&logo=googlegemini&logoColor=white">
</p>

## 👋 About

**TripMate AI** is an India-first Flutter travel planner for Android, combining curated destination discovery, offline itinerary management, and a Gemini-powered travel assistant with a custom compass splash screen and Inter typography.

## ✨ Key features

| Feature | Description |
| --- | --- |
| 🗺️ Explore India | Discover 14 curated destinations across four trip types, with photography and travel resources. |
| 🤖 AI travel assistant | Get travel suggestions through a Firebase-authenticated Supabase backend powered by Gemini. |
| 📅 Multi-city planning | Allocate nights, dates and activities across destinations. |
| 💰 Budget planning | Estimate expenses in INR and calculate equal shares. |
| 🎒 Packing lists | Organize travel essentials. |
| 🎟️ Booking organizer | Record existing bookings and backup plans. |
| 🔖 Bookmarks | Save destinations for later. |
| 🚆 Transport guidance | View suggested gateways and open external maps. |
| 📴 Offline planning | Access supported locally stored trip data without a network connection. |
| 🔐 Authentication | Firebase email/password authentication. |

## 🛠️ Technology stack

- **Flutter + Dart** — Android application and UI.
- **Material UI + Inter** — interface and typography.
- **Firebase Authentication** — account access.
- **Supabase Edge Functions + PostgreSQL** — hosted AI endpoint and request quota.
- **Google Gemini** — AI-powered travel assistance.
- **SharedPreferences** — local persistence.
- **Android Studio + Gradle** — Android development and builds.

## 📲 Download for Android

[**Download TripMate-AI.apk — v1.0.2**](https://github.com/sourajit-01/TripMate-AI/releases/download/v1.0.2/TripMate-AI.apk) · [Release notes](https://github.com/sourajit-01/TripMate-AI/releases/tag/v1.0.2)

This is an Android testing pre-release, not a Play Store release.

AI requires a verified account, internet access, a functioning backend and available quota. Device compatibility and release signing should be verified before distribution.

## 💻 Run locally

```bash
git clone https://github.com/sourajit-01/TripMate-AI.git
cd TripMate-AI
flutter pub get
flutter run
```

Use a compatible Flutter SDK (Dart 3.14 or compatible), Android Studio and an Android device or emulator.

### 🔥 Backend configuration

See [API setup](API_SETUP.md), [Supabase AI](SUPABASE_AI.md), and [Security](SECURITY.md) for Firebase configuration, verified authentication and hosted AI setup. Keep Gemini credentials and Supabase service-role credentials on the server.

### 🧪 Analyze and test

```bash
flutter analyze
flutter test
```

Local verification reported no analyzer issues and 17 passing Flutter tests. These are not independent device or backend verification results.

## 📂 Project structure

| Path | Contents |
| --- | --- |
| `lib/main.dart` | Application entry point |
| `lib/explore.dart` | Destination discovery |
| `lib/trips.dart` | Trip planning |
| `lib/assistant.dart` | AI assistant interface |
| `lib/supabase_travel_ai.dart` | Hosted AI integration |
| `lib/profile.dart` | Account interface |
| `lib/splash_screen.dart` | Compass splash screen |
| `assets/` | Destination data, photographs and fonts |
| `supabase/` | Edge function and database migration |
| `test/` | Flutter tests |

## 📸 App previews

Destination photography credits: [Image credits](IMAGE_CREDITS.md) and [Destination photo credits](DESTINATION_PHOTO_CREDITS.md).

## 🔒 Security & limitations

Never commit private API keys, service-role credentials, debug tokens or signing keys. The app does not provide live booking, cloud trip synchronization, full group settlement, weather, OCR or offline map tiles. AI availability depends on the hosted backend and quota.

## 🤝 Connect

Developed by **Sourajit Mukherjee**.

[GitHub](https://github.com/sourajit-01) · [Developer Portfolio](https://sourajit-dev.vercel.app/)

<p align="center">
  <strong>⭐ If you find TripMate AI useful, consider starring the repository!</strong>
  <br />
  Built with Flutter &amp; Dart 💙
</p>
