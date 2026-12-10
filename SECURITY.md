# Security notes

Treat names, trip details and booking reference numbers as private. The present local trip store is Android app-private storage, not additional application-level encryption. Do not use it for payment card details, passwords or identity documents. Android cloud backup is disabled. Local trip records are independent of Firebase accounts: signing out does not erase them. Avoid putting private information in free-form file notes or AI prompts. Clipboard export omits booking refs and expenses but still includes trip activities you entered.

The Gemini server function validates Firebase authentication and does not ship the provider key to Android. Do not enable billing, deploy or share credentials by copying configs without reviewing setup. See API_SETUP.md for operation and rate limits.

