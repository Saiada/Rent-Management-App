# Rentley — Smart Rental Lease & Tenant Verification Platform
## Final Project Report

---

## 1. Title Page

| Project Metadata | Details |
| :--- | :--- |
| **Application Name** | **Rentley** (`rentley_app`) — Unified Owner & Tenant Rental Management Platform |
| **Course Code & Title** | `[Course Code — e.g., CSE 4xx: Mobile Application Development]` |
| **Submission Milestone** | Week 12 — Final Project Report & Live System Demonstration |
| **Submission Date** | December 2026 |
| **Firebase Project ID** | `rentley-sync` |
| **Target Platforms** | Android (APK — `minSdk` via Flutter 3.47.9) & Web (Chrome) |
| **Team Members** | **Saiada** (Phase 1 — Tenant Frontend)<br>**Hrishika** (Phase 2 — Owner Frontend)<br>**Rafi** (Phase 3 — NID OCR & Device Services, Phase 5 — Properties/Leases/Sync, Phase 7 — Testing, Debugging & Deployment)<br>**Samia** (Phase 4 — Auth, Profile & Notifications, Phase 6 — Payments, Deposit Returns, Ratings & Firestore Security Rules) |

---

## 2. Abstract

Urban residential renting in Bangladesh suffers from informal paper or verbal agreements, unverified landlord and tenant identities, opaque rent and security-deposit accounting, and fragmented communication channels. **Rentley** is a cross-platform Flutter application backed by Firebase Authentication and Cloud Firestore (`rentley-sync`) that unifies both sides of a tenancy — **Tenant** and **Property Owner** — inside a single role-switchable mobile and web application. Tenants browse verified apartments, verify their Bangladesh Smart NID via on-device Google ML Kit OCR, apply or negotiate rent/move-in terms across multiple properties simultaneously while obeying a strict **One Active Lease Rule**, confirm owner-approved handover offers, submit monthly rent/deposit proofs, and give mutual ratings. Property owners publish listings with live shareable lease templates, lock templates during active occupancy, review applicant trust profiles and masked NID status, manage bidirectional payments and security-deposit returns, handle vacate notices, and rate outgoing tenants. Built with Flutter 3.47.9, Riverpod 2.5, GoRouter 14.2, and a 728-line Cloud Firestore Security Rules file running cleanly on the zero-cost Firebase Spark plan, the final system passes `flutter analyze` with 0 errors and 0 warnings, passes 66/66 automated unit and widget tests across 10 test suites, and deploys identically to Android APK and Chrome Web.

---

## 3. Introduction

### 3.1 Problem Statement
In Dhaka and major Bangladeshi cities, residential renting relies heavily on paper notebooks, verbal commitments, and unverified cash or mobile-banking screenshots sent over chat apps. Four recurring pain points affect both landlords and tenants:
1. **Identity & Trust Deficit:** Landlords have no standardized way to confirm a prospective tenant's National ID (NID) authenticity or past tenancy conduct without keeping insecure raw photocopies, while tenants cannot verify whether a landlord has a trustworthy track record before paying a security deposit.
2. **Double-Booking & Multi-Application Friction:** Tenants often need to apply to multiple apartments in parallel while their current lease is still active (e.g., applying two months before a 30-day/60-day vacate window ends), yet landlords must be prevented from finalizing two tenants onto one unit or activating a second concurrent lease for an already-bound tenant.
3. **Disputed Payment & Deposit History:** Security deposits, monthly rent, and end-of-lease deposit refunds often lack immutable status tracking (`pending -> confirmed / rejected`) with time-stamped receipts.
4. **Disconnected Owner & Tenant Tools:** Most rental apps only serve listings; once keys are handed over, there is no shared system for lease clauses, negotiated counter-offers, vacate notices, or mutual end-of-tenancy ratings.

### 3.2 Target Users
- **Tenants (Individuals & Families in Bangladesh):** Seeking verified residential flats with clear monthly rent, service charge, and deposit ledgers; wanting to verify their identity once, negotiate terms transparently, and track all rent receipts and move-out deposit refunds.
- **Property Owners / Landlords:** Managing one or more residential units, issuing standardized Bangladesh Rent Control Act 1991 leases, screening applicants by NID verification and Trust Score, confirming incoming rent proofs, and recording unit occupancy accurately.

### 3.3 Application Goals
1. Deliver a unified, role-switchable app (`Tenant` ↔ `Property Owner`) under a single authenticated account (`roles: ['tenant', 'propertyOwner']`), preventing self-rental on the same account.
2. Automate Bangladesh Smart NID parsing using privacy-preserving on-device Google ML Kit Text Recognition without hardcoded demo fallbacks when recognition fails.
3. Enforce real-time multi-user synchronization across Android and Web using Cloud Firestore `.snapshots()` listeners and server-enforced `firestore.rules`.
4. Operate entirely within the **Firebase Spark (Free) Plan**—eliminating Cloud Storage billing barriers via client-side image compression and private Firestore Blob collections where needed.

---

## 4. App Architecture

Rentley follows a **Feature-First Clean Architecture** with unidirectional data flow driven by **Riverpod (`AsyncNotifier` / `Provider`)** and declarative routing via **`go_router`**. All screens depend on repository abstractions rather than raw Firestore SDK calls, allowing seamless switching between Firebase live mode and deterministic mock mode during automated `flutter test` execution (`isFlutterTest`).

```mermaid
flowchart TD
    subgraph UI["Presentation Layer (Flutter Material 3 + GoRouter)"]
        direction LR
        AuthUI["Auth & Onboarding\n(Welcome, Login, Register, Forgot)"]
        TenantUI["Tenant Shell (5 Tabs)\nHome, Browse, History, Payments, Profile\n+ LeaseReview, PropertyDetail, NID Scan"]
        OwnerUI["Owner Shell (5 Tabs)\nDashboard, Properties, Leases, Payments, Profile\n+ AddProperty, TenantSearch, Reminders"]
    end

    subgraph State["State Management Layer (Riverpod 2.5.1)"]
        direction LR
        AuthState["authStateProvider\n(AuthNotifier + Role Switcher)"]
        TenantProv["tenantDashboardProvider\nbrowsePropertiesProvider\ntenantHistoryProvider\npaymentSubmissionProvider\ntenantProfileProvider"]
        OwnerProv["ownerDashboardProvider\nownerPropertiesProvider\nownerLeasesProvider\nownerPaymentsProvider\nownerProfileProvider"]
        SharedProv["notificationsProvider\nratingsProvider\nthemeModeProvider"]
    end

    subgraph Services["Domain & Device Service Layer"]
        direction LR
        OcrSvc["NidOcrService\n(Google ML Kit + BD Regex)"]
        BioSvc["BiometricService\n(local_auth)"]
        NotifSvc["NotificationService &\nCrossUserNotificationService"]
        MediaSvc["ImageCompressor &\nFirestoreBlobStorageService"]
        Mappers["Canonical Mappers\n(lease, property, payment_rating, profile)"]
    end

    subgraph Data["Data & Persistence Layer"]
        direction LR
        AuthRepo["FirebaseAuthRepository /\nMockAuthRepository"]
        FireRepos["Firebase Feature Repositories\n(.snapshots() Streams & Transactions)"]
        Firestore[("Cloud Firestore\n(rentley-sync + firestore.rules)")]
        LocalPrefs[("SharedPreferences\n(Light/Dark Theme Mode)")]
    end

    UI -->|ref.watch / ref.read| State
    State --> Services
    State --> AuthRepo
    State --> FireRepos
    Services --> Firestore
    AuthRepo --> Firestore
    FireRepos --> Firestore
    SharedProv --> LocalPrefs
```

### Architectural Highlights
- **Real-Time Dual-User Sync:** Key providers (`TenantHistoryNotifier`, `OwnerLeasesNotifier`, `OwnerPaymentsNotifier`, `TenantPaymentsNotifier`, `NotificationsNotifier`) attach `StreamSubscription<QuerySnapshot>` listeners to Firestore, updating both Tenant and Owner UIs within seconds across Android APK and Chrome Web sessions.
- **No Self-Rental & Role Isolation:** A user can hold both `'tenant'` and `'propertyOwner'` roles in `users/{uid}.roles`, switching workspaces from Profile (`Switch to Owner Mode` / `Switch to Tenant Mode`), while both Browse filters and `firestore.rules` block `ownerId == tenantId` on applications, agreements, payments, and ratings.
- **Demo Account Containment:** Demo fixtures (`demo@rentley.app` / `demo.tenant@rentley.app`) are strictly isolated in `lib/core/constants/demo_account.dart` and never contaminate authenticated real-user accounts.

---

## 5. Technology Stack

| Layer | Technology / Package | Version | Rationale |
| :--- | :--- | :--- | :--- |
| **Framework** | Flutter (Stable) | `3.47.9` | Single codebase compiling natively to Android APK and Flutter Web (Chrome) with Material 3 responsiveness. |
| **Language** | Dart | `3.13.7` | Null-safe strong typing, pattern matching, sealed/record helpers, and fast isolate-free async streams. |
| **State Management** | `flutter_riverpod` | `^2.5.1` | Compile-time safe DI, `AsyncNotifier` lifecycle control, easy provider overrides for unit/widget testing. |
| **Navigation** | `go_router` | `^14.2.0` | URL-based declarative deep routing (`rentley://lease/...`), `StatefulShellRoute`-style shells, auth redirect guards. |
| **Backend Auth** | `firebase_core`, `firebase_auth`, `google_sign_in` | `^3.13.0`, `^5.5.2`, `^6.2.2` | Email/Password, Google Sign-In (`signInWithPopup` on Web, native OAuth on Android), and password reset. |
| **Cloud Database** | `cloud_firestore` | `^5.6.6` | NoSQL document database with offline persistence, real-time `.snapshots()` streams, and declarative security rules. |
| **On-Device AI / OCR** | `google_mlkit_text_recognition` | `^0.13.0` | Zero-latency, offline-capable Latin text recognition for Bangladesh Smart NID front & back scanning. |
| **Camera & Gallery** | `image_picker` | `^1.1.2` | Unified camera/gallery image acquisition across Android and Web for NID cards, rent slips, and listing covers. |
| **Biometrics** | `local_auth` | `^2.3.0` | Hardware fingerprint / Face ID / device credential gating before final lease or NID-verified actions. |
| **Notifications** | `flutter_local_notifications` | `^18.0.1` | Surfaces real-time Firestore cross-user events directly into the Android notification shade (Android 13+ permission-aware). |
| **Local Storage & UI Utils** | `shared_preferences`, `intl`, `share_plus`, `cached_network_image` | `^2.3.2`, `^0.19.0`, `^10.1.4`, `^3.4.1` | Persisted Dark/Light theme, `৳#,##0` BDT currency & date formatting, native lease link sharing, and safe UI caching. |

---

## 6. Data Model (Firestore Schema & Relationships)

All 11 Cloud Firestore collections (7 core domain collections + 4 Spark-plan binary blob collections) are governed and schema-validated inside [`firestore.rules`](../../firestore.rules) (728 lines).

### 6.1 Entity-Relationship & Collection Diagram

```mermaid
erDiagram
    USERS {
        string id PK "Firebase Auth UID"
        string fullName
        string email
        string accountType "tenant | propertyOwner"
        list roles "['tenant', 'propertyOwner']"
        string phone
        number avgRating "0..5"
        int ratingCount
        bool profileSetupComplete
        map nid "nidNumber (immutable), masked, dob, verified"
        bool hasActiveLease
        string activeLeaseTitle
        bool vacateNoticeSubmitted
        timestamp createdAt
        timestamp updatedAt
    }

    PROPERTIES {
        string id PK "e.g. prop-{ts}"
        string ownerId FK "users.id"
        string ownerName
        string ownerPhone
        number ownerRating
        int ownerRatingCount
        string title
        string unitLabel
        string address
        string area
        int bedrooms
        int bathrooms
        int balconies
        int sqft
        int monthlyRent
        int securityDeposit
        int serviceCharge
        list amenities
        string minLeaseDuration
        string noticePeriod
        string tenantPreference
        string houseRules
        bool occupied
        string status "vacant | occupied"
        string tenantName
        number tenantRating
        string statusNote
        string leaseLinkToken
        map leaseTemplate "embedded editable clauses"
    }

    APPLICATIONS {
        string id PK "e.g. app-{ts}"
        string propertyId FK "properties.id"
        string ownerId FK "users.id"
        string tenantId FK "users.id (!= ownerId)"
        string tenantName
        string ownerName
        string ownerPhone
        int monthlyRent "negotiated or base rent"
        int serviceCharge
        string moveInMonth
        string status "pending | negotiating | counterOffer | ownerApproved | approved | completed | cancelled | rejected"
        list messages "negotiation thread <= 100 maps"
        bool sharePhoneBeforeApproval
        timestamp createdAt
        timestamp updatedAt
    }

    AGREEMENTS {
        string id PK "e.g. agr-{ts}"
        string applicationId FK "applications.id"
        string propertyId FK "properties.id"
        string ownerId FK "users.id"
        string tenantId FK "users.id (!= ownerId)"
        string ownerName
        string tenantName
        int monthlyRent
        int securityDeposit
        int serviceCharge
        int startDateMillis
        int endDateMillis
        int noticeDays "0..365"
        bool vacateNoticeSubmitted
        bool vacateAcceptedByOwner
        bool depositReturned
        string status "active | completed | terminated | vacated"
        map clausesSnapshot "frozen lease terms"
    }

    PAYMENTS {
        string id PK "e.g. pay-{ts}"
        string agreementId FK "agreements.id"
        string propertyId FK "properties.id"
        string ownerId FK "users.id"
        string tenantId FK "users.id"
        int amount
        string rentMonth
        string paymentCategory "Monthly Rent | Security Deposit | Deposit Return"
        string direction "tenantToOwner | ownerToTenant"
        string referenceNo
        string proofFileName
        string status "pending -> confirmed | rejected"
        string rejectionReason
        timestamp verifiedAt
    }

    RATINGS {
        string id PK "{agreementId}_{fromUid}"
        string agreementId FK "agreements.id"
        string propertyId FK "properties.id"
        string fromUid FK "users.id"
        string toUid FK "users.id (!= fromUid)"
        string fromRole "tenant | propertyOwner"
        int score "1..5"
        int facilityScore "1..5 nullable"
        string comment
        int createdAtMillis
    }

    NOTIFICATIONS {
        string id PK
        string recipientUid FK "users.id"
        string senderUid FK "users.id"
        string title
        string body
        string route
        bool read
        timestamp createdAt
    }

    MEDIA_BLOBS {
        string id PK "photoId / paymentId / uid"
        string collection "property_photos | nid_documents | payment_proofs | user_avatars"
        string ownerUid FK "users.id"
        string contentType "image/jpeg | image/png"
        int byteLength "1..768000 (<= 750 KB)"
        bytes data "Firestore Blob"
        map metadata "includes partnerUid for shared proof reads"
    }

    USERS ||--o{ PROPERTIES : "owns (ownerId)"
    USERS ||--o{ APPLICATIONS : "applies / receives"
    PROPERTIES ||--o{ APPLICATIONS : "targets (propertyId)"
    APPLICATIONS ||--o| AGREEMENTS : "confirms into"
    AGREEMENTS ||--o{ PAYMENTS : "tracks rent & deposit"
    AGREEMENTS ||--o{ RATINGS : "enables mutual review"
    USERS ||--o{ NOTIFICATIONS : "receives (recipientUid)"
    USERS ||--o{ MEDIA_BLOBS : "uploads compressed blobs"
```

### 6.2 Data Model Design Choices & Query Patterns
1. **Top-Level Collections Over Deep Sub-Collections:** Storing `applications`, `agreements`, `payments`, and `ratings` at root level allows both **Tenant** (`where('tenantId', isEqualTo: uid)`) and **Owner** (`where('ownerId', isEqualTo: uid)`) to listen with single-field queries without needing complex collection-group indexes across Web and Android.
2. **Controlled Denormalization:** `properties` stores `ownerName`, `ownerRating`, `ownerRatingCount`, `tenantName`, and `leaseTemplate`; `agreements` stores `ownerName` and `tenantName`. This renders property cards and digital signatures in a single read while aggregate updates keep ratings synchronized.
3. **Deterministic Composite Keys on Ratings:** `ratings/{agreementId}_{fromUid}` makes duplicate reviews structurally impossible at the database layer (fixing multi-device duplicate endorsement bugs).
4. **Client-Side Sorting to Eliminate Composite Index Failures:** Repositories fetch `.where('ownerId', isEqualTo: uid)` or `.where('tenantId', isEqualTo: uid)` and sort chronologically in Dart (`sortByCreatedAtDesc`) so new environments run immediately without manual Firebase Console composite-index deployment delays.
5. **Strict Rules Enforcement:** `firestore.rules` enforces `hasOnly` field allow-lists, `ownerId != tenantId`, immutable `nid.nidNumber` once verified, `pending -> confirmed | rejected` payment state transitions limited to the **counterparty** (`owner` confirms `tenantToOwner`; `tenant` confirms `ownerToTenant` deposit refunds), and private partner-scoped reads on `payment_proofs`.

---

## 7. UI/UX Design

- **Figma Design Prototype Link:** `[Insert Shareable Figma View Link — Rentley Light & Dark Mode Prototype]`
- **Design System (`lib/core/theme/colors.dart`, `app_theme.dart`, `theme_provider.dart`):**
  - Primary Brand Palette: **Deep Navy (`#0F2544`)** conveying legal trust and authority, **Sky Blue (`#4A90D9`)** for interactive links and verified states, **Emerald Green (`#16A34A`)** for confirmed payments and ready-to-move-in badges, and **Warm Amber** for active contracts and counter-offers.
  - **Light & Dark Mode:** Full Material 3 `ThemeData.light()` and `ThemeData.dark()` persisted via `SharedPreferences` (`themeModeProvider`) and toggleable directly from both Tenant Profile and Owner Profile.
  - **Consistent Brand Identity:** Custom brand logo (`assets/logo.png` + `assets/app_icon.png`) integrated via `AppLogo` across the Welcome hero, auth headers, Android launcher mipmaps, and Web favicon.

### Annotated Key Screens
1. **Welcome & Role-Aware Authentication (`welcome_screen.dart`, `login_screen.dart`, `register_screen.dart`):** Clean value-proposition hero with role selector (`Tenant` / `Property owner`), password visibility toggles, inline validation without splash-trap errors, and seamless Google Sign-In fallback handling for both Android and Web.
2. **Tenant Dashboard & Browse Properties (`tenant_dashboard_screen.dart`, `browse_properties_screen.dart`):** Personalized `"Welcome, <Name>"` header, smart monthly rent status card respecting future move-in months (e.g., applying for Feb 2027 won't falsely show Dec 2026 due), quick action bar (`Lease`, `Pay`, `History`, `Verify NID`), and property cards showing **`● On Your Active Lease`** for the tenant's own residence, **`ON CONTRACT`** (disabling apply) for other occupied flats, or **`● Ready for Lease`**.
3. **Lease Review & Negotiation Sheet (`lease_review_screen.dart`, `lease_communication_sheet.dart`):** Displays full Bangladesh Rent Control Act clauses, dynamic monthly rent + service charge + security deposit breakdown, optional pre-approval phone sharing, inline negotiation message thread with two-way counter-offers, and `"Apply with Verified NID"` biometric confirmation.
4. **Owner Portfolio, Templates & Tenant Screening (`owner_dashboard_screen.dart`, `add_property_screen.dart`, `owner_leases_screen.dart`, `owner_tenant_profile_screen.dart`):** Displays real-time occupied unit counts, total monthly receivable, incoming application cards with timestamps and clickable Tenant Profiles showing **Trust Score (0–100)**, completed lease history, and masked NID status, plus editable lease templates that automatically lock clauses while an active lease exists.
5. **Bidirectional Payment Ledger & Proof Viewer (`payment_submission_screen.dart`, `owner_payments_screen.dart`, `payment_proof_dialog.dart`):** Supports both **Tenant -> Owner** (Monthly Rent / Security Deposit) and **Owner -> Tenant** (Security Deposit Return) payment flows, auto-compresses payment slips under `700 KB` via `ImageCompressor`, and renders full compressed slip images inside a modal preview dialog for verification or rejection with a mandatory reason.

---

## 8. Feature Implementation

| Feature | How It Was Built |
| :--- | :--- |
| **Unified Multi-Role Auth & Profile Sync** | `FirebaseAuthRepository` manages email/password, Google OAuth, and Firestore `users/{uid}` bootstrapping without overwriting user-entered `fullName` from Google/email prefixes. Users can enable and switch between `tenant` and `propertyOwner` roles seamlessly. |
| **NID Verification & Masked Identity** | `UploadNidScreen` captures front and back NID photos via `image_picker`, runs `NidOcrService` on-device, lets users inspect and confirm extracted fields, stores masked NID (`****1234`) in `users/{uid}.nid`, and prevents cross-user raw NID exposure unless viewing one's own private `"Show NID"` toggle. |
| **Property Creation, Shareable Lease Links & Editable Templates** | `AddPropertyScreen` builds `OwnerPropertyItem` + default `OwnerLeaseTemplate`, persists both to `properties/{id}`, generates a shareable `rentley://lease/{token}` link copied to clipboard, and enables `LeaseLinkScreen` lookup by token or property ID. Templates allow full editing when vacant and restrict silent edits during active occupancy. |
| **Multi-Lease Application, Counter-Offer & Handover Confirmation** | Tenants can submit applications across multiple properties (`applications` collection), cancel any pending request, and exchange rent/move-in counter-offers (`messages` list). When an owner clicks **Approve**, status transitions to `ownerApproved`; the **tenant** then confirms handover, triggering an atomic conversion into `agreements/{id}` (`active`), updating `properties/{id}.occupied = true`, updating `applications/{id}.status = 'completed'`, and strictly enforcing the **One Active Lease Rule**. |
| **Vacate Notice & Move-Out Workflow** | Tenants on an active lease can submit a formal vacate notice (`vacateNoticeSubmitted = true`); Owners receive real-time alerts and can acknowledge/adjust move-out handling (`vacateAcceptedByOwner = true`), closing out deposits and transitioning the lease upon completion. |
| **Bidirectional Payments & Deposit Returns** | Tenants submit `tenantToOwner` payments (`Monthly Rent` or `Security Deposit`) with optional slip compression to `payment_proofs/{paymentId}`. Owners submit `ownerToTenant` **`Deposit Return`** entries with return slip uploads. Only the receiving counterparty can Confirm or Reject (with rejection reason), syncing immediately to both `TenantHistoryScreen` and `OwnerPaymentsScreen`. |
| **Mutual Ratings & Accessible Trust Score** | After tenancy/approval, Owners and Tenants submit one immutable rating (`ratings/{agreementId}_{fromUid}`) via `RateUserSheet`. `computeTenantTrustScore` computes a clear `0–100` score (`50` neutral for new users; `round((avgRating / 5) * 80 + min(ratingCount, 10) * 2)`) while keeping labels plain and understandable for everyday Bangladeshi users. |
| **Real-Time In-App & OS Notifications** | `CrossUserNotificationService` writes `notifications/{id}` on every application, counter-offer, approval, payment submission/confirmation/rejection, and vacate notice. `NotificationsNotifier` streams live changes into the in-app Notifications tab with accurate relative timestamps (`Just now`, `5m ago`, `2h ago`, `Dec 14`) and pushes new incoming alerts to `NotificationService` (OS status bar). |

---

## 9. Device Features

| Device Capability | Package / API | Implementation Summary |
| :--- | :--- | :--- |
| **Camera & Photo Gallery** | `image_picker: ^1.1.2` | Used in `UploadNidScreen` (front/back NID photos), `AddPropertyScreen` (optional cover image), `PaymentSubmissionScreen` (rent/deposit proof slip), and `OwnerPaymentsScreen` (deposit return slip). Gracefully handles both Android native file paths and Web byte buffers (`readAsBytes()`). |
| **On-Device Optical Character Recognition (OCR)** | `google_mlkit_text_recognition: ^0.13.0` | Runs `TextRecognizer(script: TextRecognitionScript.latin)` directly on picked Android camera/gallery `InputImage` paths without sending raw ID images to third-party servers. |
| **Biometric Authentication** | `local_auth: ^2.3.0` | `BiometricService` checks hardware/biometric availability and supports biometric + device-credential authentication with graceful fallback dialog where hardware is unavailable (e.g., desktop Web / emulators). |
| **Local Status-Bar Notifications** | `flutter_local_notifications: ^18.0.1` | Initializes `@mipmap/ic_launcher` Android channel (`rentley_channel`), requests Android 13+ `POST_NOTIFICATIONS` runtime permission on first startup, and triggers native status-bar notifications whenever `NotificationsNotifier` receives a new unread Firestore notification from the counterparty. |
| **Native Share Sheet & Clipboard** | `share_plus: ^10.1.4`, `flutter/services.dart` | Owners copy or natively share `rentley://lease/...` links via the system share sheet; tenants and owners copy shared phone numbers with one tap (`Clipboard.setData`). |

---

## 10. AI / Smart Features

1. **On-Device Bangladesh Smart NID OCR & Regex Extraction Engine (`lib/core/services/nid_ocr_service.dart`):**
   - **Technique:** Google ML Kit `TextRecognizer` paired with a multi-pattern domain parser tailored to Bangladesh Election Commission Smart NID and laminated NID cards (`10`, `13`, or `17` digit NID numbers even when space-separated, `Name:`/`নাম`, `Father:`/`পিতা`, `Date of Birth:` across `DD MMM YYYY` and `DD/MM/YYYY` formats, and back-side address extraction across `Address:`/`ঠিকানা`/`Village`/`Road`/`House`/`Upazila`/`District`).
   - **Anti-Hallucination Guardrail:** After early user testing revealed that unreadable handwritten images fell back to sample demo data, all demo fallbacks were removed on real image scans — unreadable fields return empty strings (`fromRealOcr: true`) and prompt the user cleanly to inspect/complete manually, while keeping `fromRealOcr: false` strictly for desktop/Web non-ML-Kit notice banner.
2. **Automated Tenant Trust Score Engine (`lib/core/services/profile_firestore_mapper.dart`):**
   - Evaluates verified owner endorsements dynamically: new/unrated tenants begin at a neutral **50 / 100**, scaling up to **100 / 100** using an 80% rating-quality + 20% experience-volume formula (`round((avgRating / 5) * 80 + min(reviewCount, 10) * 2)`), clearly labeled for non-technical landlords and tenants.
3. **Rule-Aware Digital Lease Generator (`property_firestore_mapper.dart` & `lease_firestore_mapper.dart`):**
   - Automatically synthesizes property metadata, utility rules, move-in month schedules, 2-month notice periods, and Bangladesh Premises Rent Control Act 1991 clauses into structured live agreements while enforcing one-active-lease conflict prevention.

---

## 11. Testing

Rentley maintains automated unit, contract, mapper, service, and end-to-end widget tests verified after the final build using `flutter analyze` and `flutter test --reporter expanded`.

### 11.1 Test Suite Breakdown (10 Files — 66 Tests Total)

| Test File | Scope Covered |
| :--- | :--- |
| [`test/phase1_contracts_test.dart`](../../test/phase1_contracts_test.dart) | Tenant dashboard, browse filter, property detail, history, payments, profile model & repository contracts. |
| [`test/phase1_e2e_widget_test.dart`](../../test/phase1_e2e_widget_test.dart) | Full Phase 1 & 2 widget user journeys: Auth validation, Demo Owner 5-tab navigation, rating tenant, Dark Mode toggle, role switch to Tenant, Browse -> Detail -> Lease Review -> Payment submission. |
| [`test/phase2_owner_ui_test.dart`](../../test/phase2_owner_ui_test.dart) | Owner dashboard, pending actions, add property, lease template editing, NID tenant search, reminders. |
| [`test/phase3_auth_bootstrap_test.dart`](../../test/phase3_auth_bootstrap_test.dart) | Auth repository contracts, role persistence, bootstrap user profile creation & `fullName` preservation. |
| [`test/phase3_properties_sync_test.dart`](../../test/phase3_properties_sync_test.dart) | Canonical `propertyToFirestoreMap` / `templateFromFirestoreMap` / `listingFromFirestoreMap` / `detailFromFirestoreMap` round-trips. |
| [`test/phase3_leases_sync_test.dart`](../../test/phase3_leases_sync_test.dart) | Application negotiation thread serialization, `ownerApproved` -> tenant confirm -> `active` agreement conversion, vacate notice rules. |
| [`test/phase3_payments_ratings_test.dart`](../../test/phase3_payments_ratings_test.dart) | Bidirectional `tenantToOwner` / `ownerToTenant` payment mapping, rejection reason handling, deterministic `{agreementId}_{fromUid}` rating score & Trust Score calculation. |
| [`test/phase4_services_test.dart`](../../test/phase4_services_test.dart) | `NidOcrService` regex parsing on Bangladesh Smart NID front & back text (10/13/17-digit NIDs, DOB variants, no-demo-fallback on blank/handwritten input), `FirestoreBlobStorageService` 750 KB guard, relative time formatting. |
| [`test/phase4_fullstack_sync_test.dart`](../../test/phase4_fullstack_sync_test.dart) | End-to-end provider integration checks across notifications, owner/tenant lease sync, and occupied status updates. |
| [`test/widget_test.dart`](../../test/widget_test.dart) | Root `RentleyApp` smoke boot test. |

### 11.2 Verification Summary
- **Static Analysis (`flutter analyze`):** **0 errors, 0 warnings** (`No issues found!` beyond standard informational SDK deprecation notices).
- **Automated Test Run (`flutter test --reporter expanded`):** **66 / 66 tests passed (100% pass rate)**.
- **Live Multi-Device System Verification:** Verified two distinct real user accounts simultaneously across **Android Debug APK** (Owner/Tenant) and **Chrome Web** (Tenant/Owner) connected to live Cloud Firestore `rentley-sync` — confirming property creation, lease-link lookup, multi-lease applications, negotiation counter-offers, handover confirmation, bidirectional rent + deposit-return slips, mutual endorsements, and real-time notifications.

---

## 12. Challenges & Solutions

1. **Challenge 1 — Firebase Spark Free Plan Media Storage & Owner Property Cover Photo Limitation**
   - **Problem:** Firebase Cloud Storage requires upgrading to the paid **Blaze** billing plan, which was outside the project's free-tier deployment scope. On top of that, `image_picker` on Flutter Web (`image_picker_web`) ignores `imageQuality` and `maxWidth` parameters, returning uncompressed multi-megabyte files, and an owner adding a property cover photo from the Android APK or Web did not show up on Tenant Browse/Property Detail.
   - **Solution:** Implemented `FirestoreBlobStorageService` (`750 KB` cap per document across `payment_proofs`, `nid_documents`, `property_photos`, and `user_avatars`) plus `ImageCompressor.compressToLimit()` using `dart:ui` progressive downscaling (`960 -> 240 px`) for payment proof slips. On **`AddPropertyScreen`**, photos exceeding `750 KB` cleanly skip Blob upload inside a non-fatal guard so property creation and lease link generation never fail, while `property_firestore_mapper.dart` (`listingFromFirestoreMap` / `detailFromFirestoreMap`) keeps `photoUrl: ''` and renders lightweight apartment cards on Browse instead of downloading up to `750 KB` blobs for every property on scroll (protecting Spark daily `50k` read & bandwidth quotas). Conversely, `payment_proofs` downloads on demand only when an Owner or Tenant taps `"View Uploaded Proof"`.

2. **Challenge 2 — Balancing Strict `firestore.rules` Security with Multi-User Lifecycle Transitions**
   - **Problem:** Early real-device APK tests threw `[cloud_firestore/permission-denied]` when saving new properties, confirming tenant lease handovers, rejecting payment slips, or uploading payment proofs, because strict schema allow-lists blocked newly added fields (`ownerPhone`, `moveInMonth`, `rejectionReason`, `vacateAcceptedByOwner`, `occupied`) or cross-party updates (`properties/{id}.occupied` by an approved tenant).
   - **Solution:** Collaboratively audited and deployed 8 iterations of `firestore.rules` (using Firebase CLI on `rentley-sync`), explicitly permitting only valid state-machine transitions: counterparties can update `applications` (`ownerApproved -> completed`), tenants confirming an `ownerApproved` application can update `properties/{id}.occupied` & `tenantName` (and only `occupied`/`status`/`statusNote`/`tenantName`/`updatedAt`), and counterparty `payment_proofs` read rules check `resource.data.metadata.partnerUid == request.auth.uid`.

3. **Challenge 3 — Real-Time Sync Latency, Duplicate Endorsements & Demo Data Leakage**
   - **Problem:** Initially, one-shot `get()` calls required manual refreshes between Web and Android devices, a tenant rating on Web appeared duplicated due to optimistic + streamed merge collisions, and fallback strings still showed demo names (`"Engr. Rafiqul Islam"`) on fresh owner/tenant cards.
   - **Solution:** Converted all dual-user providers (`TenantHistoryNotifier`, `OwnerLeasesNotifier`, `OwnerPaymentsNotifier`, `TenantPaymentsNotifier`, `NotificationsNotifier`) to live Firestore `.snapshots()` subscriptions, enforced deterministic rating IDs (`{agreementId}_{fromUid}`), scoped all `demo_account.dart` fixtures strictly behind `isDemoAccount(email)`, and converted completed `applications` from `approved` to `completed` once converted into an active lease.

4. **Challenge 4 — Cross-Platform Google Sign-In & Sign-Up Name Overwrite**
   - **Problem:** Clicking **Continue with Google** on Flutter Web threw an assertion (`ClientID not set` for `google_sign_in_web`), and returning email sign-ins overwrote user-chosen profile names with email prefixes (e.g., `rafiun7` from `rafiun7@gmail.com`).
   - **Solution:** Routed Web Google Sign-In directly through Firebase Auth's native `signInWithPopup(GoogleAuthProvider())` (requiring zero Web `CLIENT_ID` meta-tag hardcoding while keeping `google_sign_in` for Android) and updated `_ensureUserProfile()` to preserve any existing non-empty Firestore `fullName` (`existingName.isNotEmpty`) rather than overwriting with email prefixes.

5. **Challenge 5 — NID OCR False Demo Fallback & Android 13+ Notification Bar Delivery**
   - **Problem:** Scanning a blurry or handwritten test card triggered a silent demo fallback filling in `"KAMRUL HASAN"`, and cross-user Firestore notifications appeared inside the app tab without popping onto the Android mobile status bar.
   - **Solution:** Removed all hardcoded demo fallback paths from `NidOcrService` when OCR runs on real image bytes (`fromRealOcr: true`), and wired `NotificationsNotifier`'s live `.snapshots()` stream to `NotificationService.show()`, requesting `POST_NOTIFICATIONS` runtime permission on Android 13+ while formatting timestamps dynamically (`Just now`, `Xm ago`, `Xh ago`).

---

## 13. Individual Contributions

| Team Member | Assigned Phases | Modules Owned & Key Deliverables |
| :--- | :--- | :--- |
| **Saiada** | **Phase 1: Tenant Frontend** | Designed and implemented the 5-tab Tenant experience (`TenantShell`, `TenantDashboardScreen`, `BrowsePropertiesScreen`, `PropertyDetailScreen`, `LeaseReviewScreen`, `TenantHistoryScreen`, `PaymentSubmissionScreen`, `TenantProfileScreen`, `TenantActiveLeaseDetailScreen`), responsive mobile/wide layout widgets (`Responsive`, `StatusBadge`, `LoadingView`, `ErrorView`, `EmptyView`), Light/Dark theme (`AppTheme`, `AppColors`), and Phase 1 widget/contract tests. |
| **Hrishika** | **Phase 2: Owner Frontend** | Analyzed and rebuilt the Owner workspace cleanly to mirror Phase 1 architecture (`OwnerShell`, `OwnerAppBar`, `OwnerDashboardScreen`, `PendingActionsScreen`, `OwnerPropertiesScreen`, `AddPropertyScreen`, `OwnerLeasesScreen`, `OwnerLeaseDetailScreen`, `OwnerPaymentsScreen`, `OwnerRemindersScreen`, `TenantNidSearchScreen`, `OwnerTenantProfileScreen`, `OwnerProfileScreen`), full editable lease templates, and Phase 2 owner UI tests. |
| **Rafi** | **Phase 3 (NID OCR & Device Services), Phase 5 (Properties, Leases, Sync & Media), Phase 7 (Testing, Debug & Deployment)** | Implemented on-device Google ML Kit `NidOcrService` + Bangladesh Smart NID parser, `UploadNidScreen`, `BiometricService`, `FirestoreBlobStorageService` + `ImageCompressor`, `LeaseLinkScreen`, `OwnerProfileScreen` (tenant-side owner review view), canonical property & lease Firestore mappers (`property_firestore_mapper.dart`, `lease_firestore_mapper.dart`), live `.snapshots()` lease/application handover & vacate-notice workflows, custom logo & app icon integration, Git repo cleanup, Android APK builds, and end-to-end integration tests (`66/66`). |
| **Samia** | **Phase 4 (Auth, Profile & Notifications), Phase 6 (Payments, Deposit Returns, Ratings & Security Rules)** | Implemented `FirebaseAuthRepository` (Email/Password, Google Sign-In Web+Android, Password Reset, dual-role switching, `fullName` persistence), `CrossUserNotificationService` + `NotificationService` (Android 13+ local alerts + relative timestamps), bidirectional `payments` & deposit-return proof workflows (`payment_rating_mapper.dart`, `PaymentProofDialog`), mutual `ratings` & simplified Trust Score (`profile_firestore_mapper.dart`, `RateUserSheet`), and authored/deployed the 728-line `firestore.rules` schema and security validation suite. |

---

## 14. Future Work (Planned for v2.0)

1. **Firebase Blaze + Cloud Storage CDN for Multi-Photo Property Galleries:** Upgrade storage from 750 KB Firestore Blobs to Firebase Cloud Storage (`gs://rentley-sync.appspot.com`) with progressive WebP thumbnails so owners can upload 5–8 high-resolution room photos displayed directly inside Browse cards and the `PropertyDetailScreen` carousel.
2. **Firebase Cloud Messaging (FCM) Background Push Notifications:** Add Cloud Functions + FCM device tokens in `users/{uid}.fcmTokens` so cross-user notifications arrive on mobile even when the app process is terminated.
3. **Digital Payment Gateway Integration (bKash / Nagad / SSLCommerz):** Automate instant rent & security-deposit settlement with transaction ID webhook verification instead of manual slip review.
4. **Legally Formatted PDF Lease Export & QR Verification:** Generate downloadable signed PDF rental agreements (`pdf` package) containing property specs, biometric timestamps, and a scannable verification QR code.
5. **Interactive Map & Proximity Search:** Integrate Google Maps (`google_maps_flutter`) with Dhaka area geofencing (Banani, Dhanmondi, Uttara, Gulshan, Mirpur) and rent-range heatmaps.

---

## 15. References

1. **Flutter Documentation:** [https://docs.flutter.dev/](https://docs.flutter.dev/) (Material 3, `dart:ui` Codec Compression, Android & Web Build Pipelines)
2. **Riverpod State Management (v2.5):** [https://riverpod.dev/](https://riverpod.dev/) (`AsyncNotifierProvider`, `StateProvider`, Dependency Overrides)
3. **GoRouter Declarative Routing:** [https://pub.dev/packages/go_router](https://pub.dev/packages/go_router)
4. **Firebase for Flutter & Cloud Firestore Security Rules:** [https://firebase.google.com/docs/flutter/setup](https://firebase.google.com/docs/flutter/setup) and [https://firebase.google.com/docs/firestore/security/get-started](https://firebase.google.com/docs/firestore/security/get-started)
5. **Google ML Kit Text Recognition (`google_mlkit_text_recognition`):** [https://developers.google.com/ml-kit/vision/text-recognition/v2](https://developers.google.com/ml-kit/vision/text-recognition/v2)
6. **Flutter Local Notifications (`flutter_local_notifications`):** [https://pub.dev/packages/flutter_local_notifications](https://pub.dev/packages/flutter_local_notifications)
7. **Local Auth (`local_auth`) & Image Picker (`image_picker`):** [https://pub.dev/packages/local_auth](https://pub.dev/packages/local_auth) and [https://pub.dev/packages/image_picker](https://pub.dev/packages/image_picker)
8. **Bangladesh Legal Reference:** *The Premises Rent Control Act, 1991* (Act No. III of 1991, Government of the People's Republic of Bangladesh) — basis for notice periods, advance deposit norms, and tenant-landlord receipt clauses.
