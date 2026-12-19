<<<<<<< HEAD
<p align="center">
  <img src="assets/logo.png" alt="Rentley Logo" width="120" />
</p>
=======
# Rentley_tenant
>>>>>>> parent of 9bcdfe7 (Samia 2)

<h1 align="center">Rentley — Unified Owner & Tenant Rental Management Platform</h1>

<p align="center">
  <b>Smart Rental Lease, NID Verification, Negotiation & Payment Ledger Built for Bangladesh.</b><br/>
  One account, dual role-switching (Tenant & Property Owner), real-time Firebase sync, and on-device ML Kit NID OCR.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Flutter-3.47.9-02569B?logo=flutter" alt="Flutter" />
  <img src="https://img.shields.io/badge/Dart-3.13.7-0175C2?logo=dart" alt="Dart" />
  <img src="https://img.shields.io/badge/Firebase-Firestore%20%2B%20Auth-FFCA28?logo=firebase" alt="Firebase" />
  <img src="https://img.shields.io/badge/State-Riverpod%202.5-0F2544" alt="Riverpod" />
  <img src="https://img.shields.io/badge/Tests-68%20Passing-16A34A" alt="Tests" />
</p>

---

## Banner & App Preview

> **[Insert Banner Screenshot or GIF showing Rentley running side-by-side on Android & Chrome]**  
> *Showcase: Welcome screen (`assets/logo.png`), Tenant Browse/Lease Review, Owner Dashboard & Payment Verification.*

---

## Download Release / Debug APK

- **Latest Release APK (GitHub Releases / Google Drive):** `[Insert GitHub Releases or Google Drive APK Download Link]`
- **Local Debug APK Path (generated via Flutter CLI):**
  ```text
  rentley_app/build/app/outputs/flutter-apk/app-debug.apk
  ```
- **Connected Firebase Project:** `rentley-sync`

---

## Tech Stack

| Category | Technology / Package | Version | Purpose |
| :--- | :--- | :--- | :--- |
| **Framework & SDK** | Flutter (Stable) / Dart | `3.47.9` / `3.13.7` | Cross-platform UI for Android & Chrome Web |
| **State Management** | `flutter_riverpod` | `^2.5.1` | Reactive `AsyncNotifier`, `StreamProvider`, testable DI |
| **Navigation** | `go_router` | `^14.2.0` | Declarative routing, auth guards, `rentley://lease/...` links |
| **Backend & Auth** | `firebase_core`, `firebase_auth`, `cloud_firestore`, `google_sign_in` | `^3.13.0`, `^5.5.2`, `^5.6.6`, `^6.2.2` | Email/Password + Google OAuth + real-time `.snapshots()` sync |
| **On-Device AI / OCR** | `google_mlkit_text_recognition` | `^0.13.0` | Offline Bangladesh Smart NID front/back text extraction |
| **Device Features** | `image_picker`, `local_auth`, `flutter_local_notifications`, `share_plus` | `^1.1.2`, `^2.3.0`, `^18.0.1`, `^10.1.4` | Camera/gallery, fingerprint auth, Android 13+ alerts, native share |
| **Utilities & Persistence** | `shared_preferences`, `intl`, `cached_network_image` | `^2.3.2`, `^0.19.0`, `^3.4.1` | Persisted Light/Dark mode, `৳` BDT formatting, UI utilities |

---

## Getting Started

### Prerequisites
- **Flutter SDK:** `3.47.9` (or compatible `Dart ^3.13.7` — FVM optional; check via `flutter --version`)
- **Android Studio / SDK Platform Tools** (for Android APK build & emulator/physical USB testing)
- **Chrome** (optional, for instant Flutter Web multi-user testing)
- **Firebase CLI** (optional, for deploying `firestore.rules`)

### 1. Clone & Install Dependencies
```bash
git clone <your-repository-url>
cd rentley_app
flutter pub get
```

### 2. Firebase Configuration (`rentley-sync`)
This repository connects to Firebase Auth and Cloud Firestore (`rentley-sync`). Ensure platform configs exist before building:
1. **Android:** Place `google-services.json` inside `android/app/google-services.json` (download from Firebase Console -> Project Settings -> Android App).
2. **iOS (if targeting macOS/iOS builds):** Place `GoogleService-Info.plist` inside `ios/Runner/GoogleService-Info.plist`.
3. **Dart Firebase Options:** Generate or verify `lib/firebase_options.dart` using `flutterfire configure`.
4. **Firestore Security Rules:** Deploy the production schema & access rules (`firestore.rules`):
   ```bash
   firebase login
   firebase use rentley-sync
   firebase deploy --only firestore:rules
   ```

### 3. Run Locally
```bash
# Run on connected Android device or emulator
flutter run

# Run on Chrome Web (useful for testing dual Tenant + Owner sync simultaneously)
flutter run -d chrome
```

### 4. Build Debug / Release APK
```bash
flutter build apk --debug
# Output: build/app/outputs/flutter-apk/app-debug.apk
```

### 5. Run Static Analysis & Tests
```bash
flutter analyze --no-fatal-infos
flutter test --reporter expanded
```

---

## Features & Screen Showcase

### Tenant Flow (Phases 1, 3, 4, 5, 6)
- **Welcome & Role-Aware Auth:** Email/Password sign-up/sign-in, password reset, Google Sign-In (Android & Chrome Web), persistent user names, Light/Dark mode toggle.
- **On-Device Bangladesh NID Verification:** Camera/gallery capture (`image_picker`) + ML Kit OCR (`NidOcrService`) + strict anti-demo-fallback validation + editable profile name synced across the app.
- **Browse Properties & Smart Occupancy Badges:** Real-time area/rent filtering, clickable shareable lease links (`LeaseLinkScreen`), **`● On Your Active Lease`** badge when viewing your own current residence, **`ON CONTRACT`** lock on properties occupied by others, and **`● Ready for Move-in`** for vacant flats.
- **Lease Review & Negotiation:** Dynamic monthly rent + service charge + security deposit ledger, Bangladesh Rent Control Act 1991 clauses, pre-approval phone share toggle, inline negotiation counter-offers, and multi-property requests obeying the **One Active Lease Rule**.
- **Handover Confirmation & Vacate Notice:** Confirm owner-approved offers (`ownerApproved -> active` lease), inspect full active clauses, submit formal vacate notices, and rate owners once connected.
- **Payments & Deposit Return Confirmation:** Submit monthly rent or security deposit receipts (auto-compressed `< 700 KB` to Spark-plan Firestore Blobs) and confirm owner-uploaded deposit refunds.

### Property Owner Flow (Phases 2, 5, 6)
- **Owner Dashboard & Portfolio:** Live occupied unit count (`0 -> exact count`), monthly expected receivable, pending actions hub, and custom reminder scheduling.
- **Add Property & Shareable Lease Links:** Create listings with specs, flexible minimum duration (`1 month` to `24 months`), optional cover image picker, auto-generated lease template, and one-tap clipboard/shareable `rentley://lease/...` link.
- **Editable Lease Templates:** Full template editor when vacant; automatically protects active lease terms and creates tenant-specific adjustments upon negotiation approval.
- **Applicant Screening & NID Search:** Inspect clickable applicant profiles with **Trust Score (`0–100`)**, past completed leases, timestamps, masked NID verification status, and counter-offer chat.
- **Bidirectional Payment & Deposit Ledger:** Inspect compressed uploaded payment proof images in modal view, approve or reject slips with reasons, upload **Deposit Return** slips to outgoing tenants, and rate completed tenancies.

### Screenshot Gallery (Placeholders)
| Tenant Browse & Lease Review | Owner Dashboard & Templates | NID OCR & Payment Slip Modal |
| :---: | :---: | :---: |
| `[Insert Browse / Property Detail Screenshot]` | `[Insert Owner Dashboard Screenshot]` | `[Insert NID Scan & Proof Modal Screenshot]` |

---

## Architecture Overview

Rentley uses a **Feature-First Clean Architecture** with **Riverpod (`AsyncNotifier` / `StateProvider`)** and **Repository Abstraction**:

```text
rentley_app/
├── assets/                          # App logo (logo.png), app_icon.png, welcome hero
├── docs/                            # Final Report, Firebase/Git guides & 4 Member Viva Guides
│   └── viva_prep/                   # Individual folders for Saiada, Hrishika, Rafi & Samia
├── firestore.rules                  # 728-line production Cloud Firestore Security Rules
├── lib/
│   ├── main.dart                    # App bootstrap, ThemeMode, Firebase + Notification init
│   ├── firebase_options.dart        # Generated Firebase platform options (rentley-sync)
│   ├── core/
│   │   ├── constants/               # formatters.dart, validators.dart, demo_account.dart
│   │   ├── models/                  # Immutable domain & Firestore models
│   │   ├── routing/                 # GoRouter configuration & role/auth guards
│   │   ├── services/                # NidOcrService, BiometricService, ImageCompressor,
│   │   │                            # FirestoreBlobStorageService, NotificationService, Mappers
│   │   ├── theme/                   # Material 3 Light & Dark theme + colors + themeProvider
│   │   └── widgets/                 # AppLogo, PaymentProofDialog, LeaseCommunicationSheet, etc.
│   └── features/
│       ├── auth/                    # Welcome, Login, Register, Forgot Password + FirebaseAuthRepo
│       ├── lease_link/              # Deep-link & token lease lookup
│       ├── notifications/           # Real-time Firestore + OS status bar notification stream
│       ├── ratings/                 # Bidirectional rating sheet & Trust Score updates
│       ├── tenant/                  # Dashboard, Browse, Detail, LeaseReview, History, Payments, NID, Profile
│       └── owner/                   # Dashboard, Properties, AddProperty, Leases, Payments, Search, Reminders, Profile
└── test/                            # 10 unit, mapper, service & widget E2E test suites (68 tests)
```

### State Management Pattern
- **Riverpod `AsyncNotifier` + Firestore `.snapshots()`:** Providers listen to real-time query streams filtered by `ownerId` / `tenantId` (`FirebaseTenantHistoryRepository`, `FirebaseOwnerLeasesRepository`, `FirebaseOwnerPaymentsRepository`, `FirebaseTenantPaymentsRepository`, `NotificationsNotifier`).
- **Dual Mode Testability:** `isFlutterTest` + `FirebaseBootstrap.isReady` seamlessly swaps between live Firebase repositories and deterministic mock repositories without modifying UI code, enabling 68 automated unit & widget tests in CI.

---

## Team Members & Contributions

| Team Member | Role & Phase Ownership | Key Deliverables | GitHub Profile |
| :--- | :--- | :--- | :--- |
| **Saiada** | **Phase 1 — Tenant Frontend** | 5-tab Tenant Shell, Dashboard, Browse, Property Detail, Lease Review, History, Payments UI, Theme & Shared Widgets | `[@saiada-github-handle]` |
| **Hrishika** | **Phase 2 — Owner Frontend** | 5-tab Owner Shell, Owner Dashboard, Properties & Add Property UI, Lease Templates, Tenant Search, Owner Payments & Reminders UI | `[@hrishika-github-handle]` |
| **Rafi** | **Phases 3, 5 & 7 — NID OCR, Leases, Sync & Testing/Deploy** | Google ML Kit NID OCR (`NidOcrService`), Biometrics, Spark Blob Media, Canonical Property/Lease Mappers, Handover/Vacate Sync, Branding, Repo Cleanup, Test Suite & APK Build | `[@rafi-github-handle]` |
| **Samia** | **Phases 4 & 6 — Auth, Notifications, Payments, Ratings & Security Rules** | Email/Google Auth + Role Switch, `fullName` persistence, Real-Time & Android 13+ Notifications, Bidirectional Rent/Deposit Return Flows, Mutual Ratings & Trust Score, 728-line `firestore.rules` | `[@samia-github-handle]` |

---

## Known Issues & Future Improvements

### Known Limitations (Current Spark Free-Plan Release)
1. **Property Cover Photos on Browse/Detail:** Rentley runs 100% on the free Firebase **Spark** plan without paid Cloud Storage (`Blaze`). `AddPropertyScreen` validates selected photos (`<= 750 KB`) and Web `image_picker_web` returns uncompressed bytes, skipping oversized cover uploads non-fatally while `BrowsePropertiesScreen` renders lightweight cards (`photoUrl: ''`) to conserve daily Firestore reads/bandwidth. (Payment proof slips *do* auto-compress via `ImageCompressor` and load on-demand inside `PaymentProofDialog`.)
2. **Background Push Notifications When App Is Terminated:** Notifications sync live to both the in-app Notifications tab and Android OS status bar while the app session is active; delivery when the app is completely killed requires Firebase Cloud Functions + FCM on Blaze.
3. **Web Platform Limitations:** On-device ML Kit OCR (`NidOcrService`) and hardware fingerprint (`local_auth`) are Android/iOS native features; Chrome Web shows graceful manual-entry / confirmation fallback dialogs.

### Planned v2 Improvements
- Upgrade to **Firebase Cloud Storage + CDN** for full multi-image apartment galleries and cached thumbnails.
- Integrate **Firebase Cloud Messaging (FCM)** for killed-state mobile push alerts.
- Add **bKash / Nagad / SSLCommerz** sandbox checkout, PDF signed lease exports with QR verification, and Google Maps neighborhood exploration.
