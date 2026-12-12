# Rentley — Firebase Setup Guide (`rentley-sync` / Spark Free Plan)

## Architecture Decision: Zero-Card Spark Plan
Your team is on the **Firebase Spark (Free) plan** (no billing card attached).
- **Firebase Authentication** (Email/Password + Google Sign-In) and **Cloud Firestore** are 100% free on Spark.
- **Firebase Storage** requires Blaze billing, so Rentley uses **Private Firestore `Blob` Media Storage** (`lib/core/services/storage_service.dart`):
  - `nid_documents/{uid}` (private — owner & authorized parties only)
  - `payment_proofs/{paymentId}` (private — tenant & owner of that agreement only)
  - `property_photos/{photoId}` (authenticated read, owner write)
  - `user_avatars/{uid}` (authenticated read, owner write)
  - Images are compressed on-device below **750 KB** (safely under Firestore's 1 MiB doc limit).

---

## Link `rentley-sync` to `rentley_app` (Run Once)

Inside `d:\mobile app\rentley\rentley_app` in Windows PowerShell:

```powershell
cd "d:\mobile app\rentley\rentley_app"
flutterfire configure --project=rentley-sync --platforms=android --android-package-name=com.rentley.app
```

This command will:
1. Generate `lib/firebase_options.dart`
2. Place `android/app/google-services.json`
3. Update Gradle for Google Services

> **Security note:** Never commit personal service-account JSON keys. Every teammate who runs Google Sign-In locally must add their own Windows `debug.keystore` SHA-1 in **Firebase Console → Project Settings → Your apps → Rentley Android → Add fingerprint**.
