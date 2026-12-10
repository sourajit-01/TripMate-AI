## Android Studio Run

The built-in Android configuration enables Firebase-managed Gemini in a normal
Run. Sign in with a verified email before asking a question. Debug builds use
App Check's debug provider: register the token for each development installation
once in Firebase Console > App Check > Apps > Manage debug tokens. Keep it
private and revoke it when no longer needed. Do not publish a debug APK.
Release builds still use Play Integrity and require release registration.

# TripMate AI travel assistant

## No-billing setup: Firebase AI Logic

TripMate can use the Firebase-managed Gemini Developer API without deploying the custom function, on projects using the no-cost model quota.

1. Enable Email/Password in Firebase Authentication and Gemini Developer API under Firebase AI Logic. Keep App Check enforced.
2. Add your Firebase Android public client configuration to your own local dart-defines file as described in SETUP_GUIDE.txt. Never add a Gemini secret to Flutter or the repository.
3. For local Android dev only, run:

       flutter run --dart-define-from-file=firebase.local.json --dart-define=TRIP_AI_MANAGED=true --dart-define=TRIP_AI_DEBUG_ATTESTATION=true

   After the first AI request, register the SDK-generated App Check debug token privately for the Android app in the Firebase Console. Keep the token private and revoke it when it is no longer needed. Use a normal verified email account for app testing.
4. For release, register this Android app with Play Integrity using its actual release signing SHA-256 and run with TRIP_AI_MANAGED=true without the debug flag. Validate the signed release before distributing it.
5. The default is gemini-3.1-flash-lite; optionally override with TRIP_AI_MODEL. No-cost quota still applies. App Check reduces abuse; the custom function's verified-user and Firestore daily counters do not apply to the managed endpoint. The app requires a verified email before displaying the managed AI input.

Only travel questions are sent to Gemini. Do not include sensitive or identifying information; publish a privacy notice before distributing the app.

## Optional custom backend: Cloud Functions

The Flutter assistant calls only the Firebase project's HTTPS Cloud Function. It is off by default. The app cannot send questions until both Firebase Auth and the deployed function are configured. There is no fabricated response or demo backend.

1. Configure Firebase for your Android app and enable Email/Password Authentication with working email verification. Enable Firestore in the same project.
2. Set Firebase Functions source to the `functions` folder in your existing `firebase.json`; do not replace other configuration. From the functions directory install dependencies with `npm install`.
3. Check [Firebase deployment and billing requirements](https://firebase.google.com/docs/functions/get-started) before deploying. A production deployment normally requires the Blaze plan. Do not enable billing automatically.
4. With the correct Firebase project selected, set the server credential using `firebase functions:secrets:set GEMINI_API_KEY`. Set `GEMINI_MODEL` when prompted during deployment. Use an active model ID for your Gemini API project that supports [generateContent](https://ai.google.dev/api/generate-content), without the `models/` prefix.
5. Deploy only when ready: `firebase deploy --only functions:travelAssistant`. The Flutter client constructs the regional HTTPS URL for `asia-south1` from the configured Firebase project ID. Keep project and region in sync.
6. For an Android build with the deployed assistant, add `--dart-define=TRIP_ASSISTANT_ENABLED=true` to the app's normal Firebase-configured Flutter build/run command. **Never pass the Gemini API key as a dart define.**

Keep the Firestore path `_tripMateAiQuota` denied for all client reads and writes (Admin SDK only). Review broad recursive wildcard rules; access must not be granted by any matching rule. Optionally enable Firestore TTL on `expiresAt` for quota document cleanup. The function accounts for attempts before calling Gemini (8 per verified user/day and 180 per project/day, UTC), but these are not a substitute for deployment budgets and Google-side quotas. Questions are sent to Google Gemini for processing, without profile or trip records being automatically transmitted. Consult applicable provider terms and disclose processing in your app's privacy notice.

Smoke test: verify 401 without a Firebase token, 403 with an unverified email account, 200 with a verified account and valid travel question, and 429 once the quota is exhausted. Test invalid and oversized input too. This is an advisory assistant: it does not book travel or provide guaranteed live prices, schedules, or closures.
