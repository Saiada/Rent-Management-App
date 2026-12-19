<div align="center">

<img src="assets/logo.png" alt="Rentley Logo" width="110" />

# Rentley — Unified Owner & Tenant Rental Management Platform

**Smart Rental Lease, On-Device NID Verification, Negotiation & Payment Ledger Built for Bangladesh.**

One account, dual role-switching (`Tenant` ↔ `Property Owner`), real-time Cloud Firestore sync, and offline-capable Google ML Kit Smart NID OCR — running completely on the free Firebase Spark plan.

![Flutter](https://img.shields.io/badge/Flutter-3.47.9-02569B?style=for-the-badge&logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-3.13.7-0175C2?style=for-the-badge&logo=dart&logoColor=white)
![Firebase](https://img.shields.io/badge/Firebase-Firestore%20%2B%20Auth-FFCA28?style=for-the-badge&logo=firebase&logoColor=black)
![Riverpod](https://img.shields.io/badge/Riverpod-2.5.1-0F2544?style=for-the-badge)
![Security Rules](https://img.shields.io/badge/Rules-728%20Lines-4A90D9?style=for-the-badge)
![Tests](https://img.shields.io/badge/Tests-66%2F66%20Passing-16A34A?style=for-the-badge)
![Platform](https://img.shields.io/badge/Platform-Android%20%7C%20Chrome%20Web-0F2544?style=for-the-badge)

<br/>

[Overview](#1-overview) ·
[Features](#3-features--screen-showcase) ·
[Screenshots](#32-screenshot-gallery) ·
[Architecture](#4-system-architecture) ·
[Database](#6-database-design-cloud-firestore) ·
[Rules & States](#7-domain-rules-formulas--state-machines) ·
[Security](#8-security--privacy-architecture) ·
[Getting Started](#10-getting-started) ·
[Testing](#11-testing--quality) ·
[Team](#16-team)

<br/>

<img src="docs/play_store_assets/feature_graphic_1024x500.png" alt="Rentley Feature Graphic" width="900" />

<br/><br/>
<p align="center">
  <img src="docs/media/walkthrough.gif" width="280" alt="Rentley App Walkthrough: sign in, browse flats, review lease, apply with OS notification, switch to owner dashboard & verify payment proof" /><br/>
  <sub><i>Live Walkthrough: Sign In → Browse → Lease Review &amp; Apply → Role Switch → Owner Payment Verification</i></sub>
</p>

</div>

---

## Contents

1. [Overview](#1-overview)
2. [Download & Demo Access](#2-download--demo-access)
3. [Features & Screen Showcase](#3-features--screen-showcase)
4. [System Architecture](#4-system-architecture)
5. [Key Design Decisions](#5-key-design-decisions)
6. [Database Design (Cloud Firestore)](#6-database-design-cloud-firestore)
7. [Domain Rules, Formulas & State Machines](#7-domain-rules-formulas--state-machines)
8. [Security & Privacy Architecture](#8-security--privacy-architecture)
9. [Tech Stack](#9-tech-stack)
10. [Getting Started](#10-getting-started)
11. [Testing & Quality](#11-testing--quality)
12. [Project Structure](#12-project-structure)
13. [Design System](#13-design-system)
14. [Documentation Index](#14-documentation-index)
15. [Known Limitations & Roadmap](#15-known-limitations--roadmap)
16. [Team](#16-team)

---

## 1. Overview

### 1.1 The Problem

Urban residential renting in Dhaka and major Bangladeshi cities still relies heavily on paper notebooks, verbal promises, and unverified payment screenshots scattered across chat apps. This creates four recurring problems for both landlords and tenants:

1. **Identity & Trust Deficit:** Landlords have no standardized way to verify a prospective tenant's National ID (NID) or tenancy track record without keeping insecure raw photocopies, while tenants cannot evaluate a landlord's reliability before paying a large security deposit.
2. **Double-Booking & Multi-Application Friction:** Tenants often need to apply to multiple apartments in parallel while nearing the end of a current lease, yet the system must prevent two tenants from finalizing on one unit or one tenant from holding two active leases simultaneously.
3. **Disputed Payment & Deposit History:** Security deposits, monthly rent receipts, and move-out deposit refunds frequently lack immutable, timestamped verification (`pending → confirmed / rejected`).
4. **Disconnected Owner & Tenant Tools:** Most rental apps only serve property listings; once keys change hands, there is no shared workspace for lease clauses, negotiated counter-offers, vacate notices, or mutual end-of-tenancy ratings.

### 1.2 The Solution & Core Principles

**Rentley** brings both sides of a Bangladeshi tenancy — **Tenant** and **Property Owner** — into a single role-switchable Flutter app backed by Firebase Authentication and Cloud Firestore (`rentley-sync`). Six principles run through every module:

| Principle | What It Means in the Code |
| :--- | :--- |
| **One Account, Dual Roles** | A single Firebase UID holds `roles: ['tenant', 'propertyOwner']` and switches seamlessly between workspaces without creating duplicate accounts. |
| **One Active Lease Rule** | Tenants may submit parallel applications, but confirming one `ownerApproved` offer atomically blocks concurrent active leases until a valid vacate window is submitted. |
| **No Self-Rental** | Both client-side filters (`filterVacantExcludingOwner`) and `firestore.rules` strictly enforce `ownerId != tenantId` across applications, agreements, payments, and ratings. |
| **Privacy-First On-Device OCR** | Bangladesh Smart NID scanning runs locally on Android via Google ML Kit — raw card text is parsed on-device, never sent to third-party OCR servers, and stored masked (`****1234`) for counterparty views. |
| **Zero-Cost Spark Architecture** | Designed to operate entirely on the Firebase **Spark (Free)** plan by compressing payment slips below `700 KB` into private Firestore Blob documents instead of requiring paid Cloud Storage (`Blaze`). |
| **Explainable Trust Score** | Tenant and owner ratings use a fixed, transparent `0–100` formula backed by deterministic composite keys (`{agreementId}_{fromUid}`) — never opaque black-box scoring. |

### 1.3 Who Uses It

| Role | What They Get |
| :--- | :--- |
| **Tenant** | Browse verified flats with real-time occupancy status, scan Bangladesh Smart NID on-device, apply and negotiate rent/move-in terms across multiple properties, confirm handover under the One Active Lease Rule, submit rent/deposit proof slips, confirm deposit refunds, submit vacate notices, and rate owners. |
| **Property Owner (Landlord)** | Publish listings with auto-generated shareable `rentley://lease/<token>` links, edit lease templates when vacant (automatically locked during active occupancy), screen applicants with Trust Score and masked NID status, approve or counter-offer requests, verify payment proof slips in a modal viewer, upload outgoing **Deposit Return** slips, manage reminders, and rate outgoing tenants. |

### 1.4 Project at a Glance

| Metric | Value |
| :--- | :--- |
| **Framework & SDK** | Flutter `3.47.9` (Stable) · Dart `3.13.7` |
| **Platforms** | Android APK + Flutter Web (Chrome) |
| **Backend Project** | Firebase Auth + Cloud Firestore (`rentley-sync`, **Spark Free Plan**) |
| **Firestore Collections** | `11` total (`7` core domain + `4` Spark-plan media blob collections) |
| **Security Rules** | [`firestore.rules`](firestore.rules) — `728` lines of schema & transition enforcement |
| **Automated Tests** | `10` test suites · `66 / 66` passing (`flutter analyze`: 0 errors, 0 warnings) |

---

## 2. Download & Demo Access

- **Latest Release APK (GitHub Releases):** [Download v1.0.0 Release APK (GitHub Releases)](https://github.com/Saiada/Rent-Management-App/releases/tag/v1.0.0)
- **Local Build Outputs (generated via Flutter CLI):**
  - Release APK: `build/app/outputs/flutter-apk/app-release.apk` (`89.4 MB`, already built locally; ignored by `.gitignore`)
  - Debug APK: `build/app/outputs/flutter-apk/app-debug.apk`
- **Connected Firebase Project:** `rentley-sync`
- **Demo Mode Containment:** Built-in demo fixtures (`demo@rentley.app` / `demo.tenant@rentley.app`) are strictly isolated in `lib/core/constants/demo_account.dart` and never contaminate real authenticated user accounts.

---

## 3. Features & Screen Showcase

### 3.1 Feature Matrix

| | Feature | Role | What It Does |
| :---: | :--- | :---: | :--- |
| 🔐 | **Dual-Role Auth & Profile Sync** | Both | Email/Password sign-up/sign-in, password reset, Google Sign-In (Android native OAuth + Web `signInWithPopup`), seamless `Tenant` ↔ `Owner` mode switching, and persistent `fullName` (never overwritten by email prefixes). |
| 🪪 | **On-Device Smart NID OCR** | Tenant | Camera/gallery capture (`image_picker`) + offline Google ML Kit recognition (`NidOcrService`) parsing `10`/`13`/`17`-digit Bangladesh NIDs, Name, Father's Name, DOB, and back-side address — with strict anti-demo-fallback validation. |
| 🏠 | **Browse & Smart Occupancy Badges** | Tenant | Area and rent filtering with live status badges: **`● On Your Active Lease`** for your current flat, **`ON CONTRACT`** (apply disabled) for flats occupied by others, and **`● Ready for Move-in`** for vacant units. |
| 💬 | **Multi-Lease Applications & Negotiation** | Both | Dynamic rent + service charge + security deposit breakdown, Bangladesh Premises Rent Control Act 1991 clauses, optional pre-approval phone share toggle, and inline two-way counter-offer chat threads. |
| 🤝 | **Handover & Vacate Notice Workflow** | Both | Owner approval moves requests to `ownerApproved`; tenant handover confirmation atomically creates an `active` agreement, marks the property `occupied`, completes the application, and supports formal vacate notices. |
| 🔗 | **Shareable Lease Links & Lockable Templates** | Owner | Auto-generates `rentley://lease/<token>` deep links resolved by `LeaseLinkScreen`. Lease templates are fully editable while vacant and automatically protect active contract clauses once occupied. |
| 🛡️ | **Applicant Screening & Trust Score** | Owner | Inspect clickable applicant profiles with a transparent **Trust Score (`0–100`)**, past completed leases, timestamps, and masked NID verification status (`****1234`) before approving. |
| 💸 | **Bidirectional Rent & Deposit Ledger** | Both | Supports **`tenantToOwner`** (`Monthly Rent`, `Security Deposit`) and **`ownerToTenant`** (**`Deposit Return`**) entries. Proof slips auto-compress below `700 KB` and open on-demand inside `PaymentProofDialog` for confirmation or rejection with reason. |
| ⭐ | **Mutual End-of-Tenancy Ratings** | Both | One immutable rating per party per agreement (`ratings/{agreementId}_{fromUid}`) via `RateUserSheet`, updating aggregate star ratings and tenant Trust Scores in real time. |
| 🔔 | **Real-Time In-App & OS Notifications** | Both | Firestore `.snapshots()` stream powers the in-app Notifications tab with relative timestamps (`Just now`, `5m ago`, `2h ago`) and pushes live Android 13+ status-bar alerts via `flutter_local_notifications`. |
| 👆 | **Biometric Gating** | Both | Hardware fingerprint / Face ID / device credential gating via `local_auth` before critical NID-verified lease actions, with graceful fallback dialogs on unsupported devices/Web. |
| 🌗 | **Light & Dark Material 3 Theme** | Both | Full Light and Dark `ThemeData` persisted via `SharedPreferences` (`themeModeProvider`), toggleable from both Tenant and Owner Profile screens. |

### 3.2 Screenshot Gallery

<table>
  <tr>
    <td align="center"><img src="docs/screenshots/01-welcome-auth.jpeg" width="180" alt="Welcome and Auth" /><br/><sub><b>01.</b> Welcome & Role Auth</sub></td>
    <td align="center"><img src="docs/screenshots/02-tenant-dashboard.jpeg" width="180" alt="Tenant Dashboard" /><br/><sub><b>02.</b> Tenant Dashboard</sub></td>
    <td align="center"><img src="docs/screenshots/03-browse-properties.jpeg" width="180" alt="Browse Properties" /><br/><sub><b>03.</b> Browse & Badges</sub></td>
    <td align="center"><img src="docs/screenshots/04-nid-ocr.jpeg" width="180" alt="NID OCR Verification" /><br/><sub><b>04.</b> On-Device NID OCR</sub></td>
  </tr>
  <tr>
    <td align="center"><img src="docs/screenshots/05-lease-review.jpeg" width="180" alt="Lease Review and Negotiation" /><br/><sub><b>05.</b> Lease Review & Chat</sub></td>
    <td align="center"><img src="docs/screenshots/06-active-lease-history.jpeg" width="180" alt="Active Lease and History" /><br/><sub><b>06.</b> Active Lease & Vacate</sub></td>
    <td align="center"><img src="docs/screenshots/07-tenant-payments.jpeg" width="180" alt="Tenant Payments" /><br/><sub><b>07.</b> Tenant Rent & Deposit</sub></td>
    <td align="center"><img src="docs/screenshots/08-dark-mode-profile.jpeg" width="180" alt="Dark Mode and Role Switch" /><br/><sub><b>08.</b> Dark Mode & Role Switch</sub></td>
  </tr>
  <tr>
    <td align="center"><img src="docs/screenshots/09-owner-dashboard.jpeg" width="180" alt="Owner Dashboard" /><br/><sub><b>09.</b> Owner Dashboard</sub></td>
    <td align="center"><img src="docs/screenshots/10-add-property-link.jpeg" width="180" alt="Add Property and Shareable Link" /><br/><sub><b>10.</b> Add Property & Link</sub></td>
    <td align="center"><img src="docs/screenshots/11-owner-applicant-trust.jpeg" width="180" alt="Applicant Screening and Trust Score" /><br/><sub><b>11.</b> Applicant Trust Score</sub></td>
    <td align="center"><img src="docs/screenshots/12-owner-payment-proof.jpeg" width="180" alt="Payment Proof Verification Modal" /><br/><sub><b>12.</b> Proof Verification Modal</sub></td>
  </tr>
</table>

---

## 4. System Architecture

Rentley uses a **Feature-First Clean Architecture** with unidirectional data flow driven by **Riverpod (`AsyncNotifier` / `Provider`)** and declarative routing via **`go_router`**. Screens depend on repository abstractions instead of direct Firestore SDK calls, enabling seamless switching between live Firebase and deterministic mock mode during `flutter test`.

### 4.1 Layered Architecture

```mermaid
flowchart TD
    subgraph UI["Presentation Layer (Flutter Material 3 + GoRouter)"]
        direction LR
        AuthUI["Auth & Onboarding<br/>Welcome, Login, Register, Forgot"]
        TenantUI["Tenant Shell (5 Tabs)<br/>Home, Browse, History, Payments, Profile<br/>+ LeaseReview, PropertyDetail, NID Scan"]
        OwnerUI["Owner Shell (5 Tabs)<br/>Dashboard, Properties, Leases, Payments, Profile<br/>+ AddProperty, TenantSearch, Reminders"]
    end

    subgraph State["State Management Layer (Riverpod 2.5.1)"]
        direction LR
        AuthState["authStateProvider<br/>AuthNotifier + Role Switcher"]
        TenantProv["tenantDashboardProvider<br/>browsePropertiesProvider<br/>tenantHistoryProvider<br/>paymentSubmissionProvider"]
        OwnerProv["ownerDashboardProvider<br/>ownerPropertiesProvider<br/>ownerLeasesProvider<br/>ownerPaymentsProvider"]
        SharedProv["notificationsProvider<br/>ratingsProvider<br/>themeModeProvider"]
    end

    subgraph Services["Domain & Device Service Layer"]
        direction LR
        OcrSvc["NidOcrService<br/>Google ML Kit + BD Regex"]
        BioSvc["BiometricService<br/>local_auth"]
        NotifSvc["NotificationService &<br/>CrossUserNotificationService"]
        MediaSvc["ImageCompressor &<br/>FirestoreBlobStorageService"]
        Mappers["Canonical Mappers<br/>lease, property, payment_rating, profile"]
    end

    subgraph Data["Data & Persistence Layer"]
        direction LR
        AuthRepo["FirebaseAuthRepository /<br/>MockAuthRepository"]
        FireRepos["Firebase Feature Repositories<br/>.snapshots() Streams & Updates"]
        Firestore[("Cloud Firestore<br/>rentley-sync + firestore.rules")]
        LocalPrefs[("SharedPreferences<br/>Light / Dark Theme Mode")]
    end

    UI -->|"ref.watch / ref.read"| State
    State --> Services
    State --> AuthRepo
    State --> FireRepos
    Services --> Firestore
    AuthRepo --> Firestore
    FireRepos --> Firestore
    SharedProv --> LocalPrefs
```

### 4.2 End-to-End Lease & Handover Sequence

```mermaid
sequenceDiagram
    autonumber
    actor T as Tenant
    participant TA as Tenant App (Flutter)
    participant FS as Cloud Firestore (rentley-sync)
    participant OA as Owner App (Flutter)
    actor O as Property Owner

    T->>TA: Review lease clauses & counter-offer rent
    TA->>FS: Write applications/{id} (status: pending / counterOffer)
    FS-->>OA: Real-time .snapshots() + notification
    O->>OA: Inspect Trust Score & masked NID, click Approve
    OA->>FS: Update applications/{id} (status: ownerApproved)
    FS-->>TA: Real-time .snapshots() + OS notification
    T->>TA: Confirm handover (biometric check via local_auth)
    TA->>FS: Create agreements/{id} (status: active)
    TA->>FS: Update properties/{id} (occupied: true, tenantName)
    TA->>FS: Update applications/{id} (status: completed)
    FS-->>OA: Live Occupied Units count & active lease lock update
```

### 4.3 Riverpod State Management & Dual-Mode Testability

```mermaid
flowchart TB
    W["Screens (ConsumerWidget)<br/>ref.watch & call notifier methods"] --> N["AsyncNotifier / Notifier<br/>auth, leases, payments, notifications"]
    N --> R["Repository Abstractions<br/>Auth, Properties, Leases, Payments, Ratings"]
    R -->|"Live App (FirebaseBootstrap.isReady)"| FB["Firebase Repositories<br/>.snapshots() streams on rentley-sync"]
    R -->|"Automated Tests (isFlutterTest)"| MK["Deterministic Mock Repositories<br/>Zero network dependency in CI"]
```

### 4.4 Unified User Journey

```mermaid
flowchart LR
    SI(["Welcome & Auth<br/>Email / Google"]) --> SW{"Role Switch<br/>(Single UID)"}
    SW -->|Tenant Mode| TB["Browse Flats"] --> NID["Scan Smart NID<br/>(ML Kit OCR)"] --> LR["Lease Review &<br/>Counter-Offer"]
    SW -->|Owner Mode| OP["Add Property &<br/>Share Lease Link"] --> OA["Screen Applicants<br/>(Trust Score)"] --> AP["Approve Offer"]
    LR --> HO["Handover Confirm<br/>(Active Agreement)"]
    AP --> HO
    HO --> PY["Bidirectional Payments<br/>(Rent / Deposit Return)"] --> RT["Mutual Ratings &<br/>Vacate Notice"]
```

---

## 5. Key Design Decisions

| Decision | Why | Trade-off |
| :--- | :--- | :--- |
| **Top-level Firestore collections + client-side sorting** | Single-field queries (`where('ownerId' / 'tenantId', isEqualTo: uid)`) work immediately on both Web and Android without manual composite-index setup delays (`sortByCreatedAtDesc`). | Sorting happens in Dart after snapshot delivery; acceptable for per-user rental portfolios. |
| **Spark-plan `FirestoreBlobStorageService` (`<= 750 KB`) + `ImageCompressor`** | Eliminates the paid Firebase **Blaze** Cloud Storage billing requirement by storing compressed JPEG/PNG proof slips inside private Firestore Blob docs with progressive `dart:ui` downscaling (`960 → 240 px`). | Property cover photos are kept lightweight (`photoUrl: ''`) on Browse cards to conserve daily Spark read/bandwidth quotas. |
| **On-device ML Kit OCR with anti-demo-fallback guardrail** | Runs Bangladesh Smart NID parsing offline with zero external API latency or PII uploads. Unreadable/blurry scans return empty fields (`fromRealOcr: true`) instead of faking sample data. | Native ML Kit runs on Android/iOS only; Chrome Web shows a clear manual-entry fallback. |
| **Deterministic composite rating IDs (`{agreementId}_{fromUid}`)** | Makes duplicate endorsements structurally impossible at the database layer across concurrent devices. | One rating per party per agreement; subsequent edits aren't appended as new docs. |
| **Controlled denormalization** | Stores `ownerName`, `ownerRating`, `ownerRatingCount`, `tenantName`, and `leaseTemplate` on `properties` / `agreements` so listing cards and signed clauses render in a single read. | Aggregate rating updates propagate back to denormalized summaries when reviews are submitted. |
| **Dual-mode testability (`isFlutterTest` + `FirebaseBootstrap.isReady`)** | Allows all 66 unit, contract, mapper, and widget E2E tests to run offline via `flutter test` with zero emulator or live-account setup. | Live Firebase rule transitions still require separate multi-device verification against `rentley-sync`. |

---

## 6. Database Design (Cloud Firestore)

Rentley uses **11 Cloud Firestore collections** — **7 core domain collections** (`users`, `properties`, `applications`, `agreements`, `payments`, `ratings`, `notifications`) plus **4 Spark-plan binary blob collections** (`payment_proofs`, `nid_documents`, `property_photos`, `user_avatars`). Every collection is schema-validated inside [`firestore.rules`](firestore.rules).

```mermaid
erDiagram
    USERS {
        string id PK "Firebase Auth UID"
        string fullName
        string email
        string accountType "tenant | propertyOwner"
        list roles "tenant, propertyOwner"
        string phone
        number avgRating "0..5"
        int ratingCount
        bool profileSetupComplete
        map nid "nidNumber immutable, masked, dob, verified"
        bool hasActiveLease
        string activeLeaseTitle
        bool vacateNoticeSubmitted
        timestamp createdAt
        timestamp updatedAt
    }

    PROPERTIES {
        string id PK "prop-{ts}"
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
        string id PK "app-{ts}"
        string propertyId FK "properties.id"
        string ownerId FK "users.id"
        string tenantId FK "users.id != ownerId"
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
        string id PK "agr-{ts}"
        string applicationId FK "applications.id"
        string propertyId FK "properties.id"
        string ownerId FK "users.id"
        string tenantId FK "users.id != ownerId"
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
        string id PK "pay-{ts}"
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
        string toUid FK "users.id != fromUid"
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
        map metadata "partnerUid for shared proof reads"
    }

    USERS ||--o{ PROPERTIES : "owns (ownerId)"
    USERS ||--o{ APPLICATIONS : "applies or receives"
    PROPERTIES ||--o{ APPLICATIONS : "targets (propertyId)"
    APPLICATIONS ||--o| AGREEMENTS : "confirms into"
    AGREEMENTS ||--o{ PAYMENTS : "tracks rent and deposit"
    AGREEMENTS ||--o{ RATINGS : "enables mutual review"
    USERS ||--o{ NOTIFICATIONS : "receives (recipientUid)"
    USERS ||--o{ MEDIA_BLOBS : "uploads compressed blobs"
```

### Modelling & Query Rules

| Rule | Detail |
| :--- | :--- |
| **Root-level operational collections** | `applications`, `agreements`, `payments`, and `ratings` live at top level for fast single-field Tenant/Owner listeners without collection-group indexes. |
| **Frozen clause snapshots** | Converting an offer to `agreements/{id}` copies negotiated terms into `clausesSnapshot`, preventing future template edits from altering signed contracts. |
| **Strict field allow-lists** | `firestore.rules` validates keys via `hasOnly(...)` so unexpected or spoofed fields are rejected server-side. |
| **Binary isolation** | Media blobs (`<= 750 KB`) live in separate collections and are fetched on demand rather than embedded in list documents. |

---

## 7. Domain Rules, Formulas & State Machines

### 7.1 Fixed Formulas

| Rule | Formula / Behavior | Source |
| :--- | :--- | :--- |
| **Tenant Trust Score (`0–100`)** | Unrated/new accounts start at neutral **`50`**. Rated accounts compute **`round((avgRating / 5) * 80 + min(ratingCount, 10) * 2)`** (80% rating quality + 20% experience volume, capped at `100`). | `lib/core/services/profile_firestore_mapper.dart` |
| **Smart Rent Due-Date Logic** | `parseMoveInMonth()` evaluates the lease's scheduled move-in month so future leases (e.g., Feb 2027) never falsely display overdue rent for the current month. | `lib/core/services/lease_firestore_mapper.dart` |

### 7.2 Lease Application & Agreement Lifecycle

```mermaid
stateDiagram-v2
    [*] --> pending: Tenant applies
    pending --> negotiating: Message sent
    pending --> counterOffer: Rent / move-in proposed
    negotiating --> counterOffer: Counter-offer sent
    counterOffer --> negotiating: Reply sent
    pending --> ownerApproved: Owner approves
    negotiating --> ownerApproved: Owner approves
    counterOffer --> ownerApproved: Owner approves
    pending --> rejected: Owner rejects
    pending --> cancelled: Tenant cancels
    negotiating --> cancelled: Tenant cancels
    counterOffer --> cancelled: Tenant cancels
    state "completed (application)" as app_completed
    state "active" as agr_active
    state "vacated" as agr_vacated
    state "completed (lease ended)" as agr_completed
    state "terminated" as agr_terminated

    ownerApproved --> app_completed: Tenant confirms handover

    state "Agreement Lifecycle" as Agr {
        [*] --> agr_active: Created from ownerApproved
        agr_active --> agr_vacated: Vacate notice completed
        agr_active --> agr_completed: Lease term ended
        agr_active --> agr_terminated: Early termination
    }

    app_completed --> agr_active
```

### 7.3 Bidirectional Payment Lifecycle

```mermaid
stateDiagram-v2
    [*] --> pending: Upload receipt (< 700 KB)
    pending --> confirmed: Counterparty confirms
    pending --> rejected: Counterparty rejects (with reason)
    confirmed --> [*]
    rejected --> [*]
```

- **`tenantToOwner` (`Monthly Rent` / `Security Deposit`):** Only the **Property Owner** can transition `pending → confirmed | rejected`.
- **`ownerToTenant` (`Deposit Return`):** Only the **Tenant** can transition `pending → confirmed | rejected`.

### 7.4 Business Invariants Enforced by Code & Rules

- **No Self-Rental:** `ownerId != tenantId` enforced on browse queries, applications, agreements, payments, and ratings.
- **One Active Lease Rule:** A tenant with an active lease cannot confirm a second concurrent handover until satisfying the 2-month vacate-notice validation.
- **Immutable Verified NID:** Once `users/{uid}.nid.nidNumber` is verified, it cannot be silently overwritten.
- **Vacant-Only Template Editing:** Full lease template edits are enabled only while `occupied == false`; active lease clauses remain locked.
- **Counterparty-Only Payment Verification:** Submitters cannot confirm their own rent slip or deposit-return entry.
- **Demo Account Isolation:** Fixtures in `demo_account.dart` apply strictly when `isDemoAccount(email)` is true and never leak into real accounts.

---

## 8. Security & Privacy Architecture

All backend access control is enforced server-side in [`firestore.rules`](firestore.rules) (**728 lines**) deployed to `rentley-sync`:

| Layer | Guarantee |
| :--- | :--- |
| **Schema & Field Allow-Lists** | Every write validates allowed keys using `hasOnly(...)`, value types, and bounds (e.g., `rating score 1..5`, `noticeDays 0..365`, `messages <= 100`). |
| **State-Machine Guards** | Only valid transitions are permitted (`ownerApproved → completed`, `pending → confirmed \| rejected`), and tenants confirming an `ownerApproved` application may update only `occupied`, `status`, `statusNote`, `tenantName`, and `updatedAt` on `properties/{id}`. |
| **Partner-Scoped Private Blobs** | `payment_proofs`, `nid_documents`, `property_photos`, and `user_avatars` enforce `byteLength` in `1..768000` (`<= 750 KB`), `image/jpeg` or `image/png`, and counterparty proof reads require `resource.data.metadata.partnerUid == request.auth.uid`. |
| **On-Device NID Privacy** | Raw NID photos are scanned locally by ML Kit (`google_mlkit_text_recognition`); other users only see verification status and masked digits (`****1234`), never raw ID numbers. |
| **Biometric & Credential Gating** | `BiometricService` (`local_auth`) protects sensitive lease confirmation actions with fingerprint, Face ID, or device credentials. |

---

## 9. Tech Stack

| Category | Technology / Package | Version | Purpose |
| :--- | :--- | :--- | :--- |
| **Framework & SDK** | Flutter (Stable) / Dart | `3.47.9` / `3.13.7` | Cross-platform Material 3 UI for Android & Chrome Web |
| **State Management** | `flutter_riverpod` | `^2.5.1` | Reactive `AsyncNotifier`, `Notifier`, `Provider`, testable DI |
| **Navigation** | `go_router` | `^14.2.0` | Declarative routing, auth guards, `rentley://lease/...` links |
| **Backend & Auth** | `firebase_core`, `firebase_auth`, `cloud_firestore`, `google_sign_in` | `^3.13.0`, `^5.5.2`, `^5.6.6`, `^6.2.2` | Email/Password + Google OAuth + real-time `.snapshots()` sync |
| **On-Device AI / OCR** | `google_mlkit_text_recognition` | `^0.13.0` | Offline Bangladesh Smart NID front/back text extraction |
| **Device Features** | `image_picker`, `local_auth`, `flutter_local_notifications`, `share_plus` | `^1.1.2`, `^2.3.0`, `^18.0.1`, `^10.1.4` | Camera/gallery, biometrics, Android 13+ alerts, native share |
| **Utilities & Storage** | `shared_preferences`, `intl`, `cached_network_image` | `^2.3.2`, `^0.19.0`, `^3.4.1` | Persisted Light/Dark mode, `৳` BDT formatting, image cache |

---

## 10. Getting Started

### Prerequisites

- **Flutter SDK:** `3.47.9` (or compatible `Dart ^3.13.7` — verify with `flutter --version`)
- **Android Studio / SDK Platform Tools** (for Android APK builds & USB/emulator testing)
- **Chrome** (optional — ideal for testing simultaneous Tenant + Owner sync in two sessions)
- **Firebase CLI** (optional — for deploying `firestore.rules`)

### 1. Clone & Install Dependencies

```bash
git clone https://github.com/Saiada/Rent-Management-App.git
cd Rent-Management-App
flutter pub get
```

### 2. Firebase Configuration (`rentley-sync`)

Ensure platform config files are in place before building:

1. **Android:** Place `google-services.json` at `android/app/google-services.json` (Firebase Console → Project Settings → Android App).
2. **iOS (if building for iOS/macOS):** Place `GoogleService-Info.plist` at `ios/Runner/GoogleService-Info.plist`.
3. **Dart Firebase Options:** Generate or verify `lib/firebase_options.dart` with `flutterfire configure`.
4. **Deploy Security Rules:**
   ```bash
   firebase login
   firebase use rentley-sync
   firebase deploy --only firestore:rules
   ```

### 3. Run Locally

```bash
# Run on connected Android device or emulator
flutter run

# Run on Chrome Web (great for dual Owner + Tenant live sync testing)
flutter run -d chrome
```

### 4. Build Debug / Release APK

```bash
# Debug APK
flutter build apk --debug
# Output: build/app/outputs/flutter-apk/app-debug.apk

# Release APK
flutter build apk --release
# Output: build/app/outputs/flutter-apk/app-release.apk
```

---

## 11. Testing & Quality

```bash
# Static analysis (0 errors, 0 warnings)
flutter analyze --no-fatal-infos

# Full automated test suite (10 files, 66 tests — runs offline via Mock* repositories)
flutter test --reporter expanded
```

| Test Suite | Coverage |
| :--- | :--- |
| `test/widget_test.dart` | Root `RentleyApp` smoke boot & Riverpod `ProviderScope` |
| `test/phase1_contracts_test.dart` | Tenant domain models & repository state invariants |
| `test/phase1_e2e_widget_test.dart` | Auth error handling, Owner 5-tab nav, rating, Dark Mode, role switch, Tenant browse → pay E2E |
| `test/phase2_owner_ui_test.dart` | Owner Dashboard, Pending Actions, NID Search, Reminders, Add Property, Template editing |
| `test/phase3_auth_bootstrap_test.dart` | `AuthRepository` contracts, dual-role `switchRole()`, `fullName` persistence, relative timestamps |
| `test/phase3_properties_sync_test.dart` | Property/template/listing mappers, No Self-Rental, vacant-only editing, `rentley://lease/...` links |
| `test/phase3_leases_sync_test.dart` | 8 application states, negotiation threads, `ownerApproved → active`, One Active Lease Rule, `parseMoveInMonth` |
| `test/phase3_payments_ratings_test.dart` | Bidirectional payments (`tenantToOwner` / `ownerToTenant`), 700 KB cap, `{agreementId}_{fromUid}` ratings & Trust Score |
| `test/phase4_services_test.dart` | `NidOcrService` BD Smart NID regex (10/13/17-digit), anti-demo-fallback, 750 KB Blob guard |
| `test/phase4_fullstack_sync_test.dart` | Live notification streaming, multi-user lease sync, occupied unit updates |

**Live Multi-Device Sync Verification:** Verified end-to-end across **Android APK** and **Chrome Web** simultaneously connected to `rentley-sync` — covering Email/Google auth, NID OCR, listing creation, lease-link lookup, counter-offers, handover confirmation, compressed rent & deposit-return slips, mutual ratings, and real-time notifications. Full report: [`docs/TESTING_REPORT.md`](docs/TESTING_REPORT.md).

---

## 12. Project Structure

```text
Rent-Management-App-main/
├── assets/                          # logo.png, app_icon.png, google_logo.png, welcome_rental.jpeg
├── docs/                            # Final Report, Testing Report, Firebase/Git/Team guides & store assets
│   ├── play_store_assets/           # 1024x1024 icon, 1024x500 feature graphic, listing copy, screenshots/
│   ├── media/                       # live walkthrough 
│   ├── screenshots
│   ├── TESTING_REPORT.md
│   ├── FIREBASE_SETUP.md
│   ├── GIT_WORKFLOW.md
│   └── TEAM_DEVELOPMENT.md
├── firestore.rules                  # 728-line Cloud Firestore Security Rules
├── firestore.indexes.json           # Firestore index configuration
├── firebase.json                    # Firebase CLI project config
├── lib/
│   ├── main.dart                    # App bootstrap, ThemeMode, Firebase + Notification init
│   ├── firebase_options.dart        # Generated Firebase platform options (rentley-sync)
│   ├── core/
│   │   ├── constants/               # formatters.dart, validators.dart, demo_account.dart
│   │   ├── models/                  # Immutable domain & Firestore models
│   │   ├── routing/                 # GoRouter configuration & auth/role guards
│   │   ├── services/                # NidOcrService, BiometricService, ImageCompressor,
│   │   │                            # FirestoreBlobStorageService, NotificationService, Mappers
│   │   ├── theme/                   # Material 3 Light & Dark theme + colors + themeProvider
│   │   └── widgets/                 # AppLogo, PaymentProofDialog, LeaseCommunicationSheet, etc.
│   └── features/
│       ├── auth/                    # Welcome, Login, Register, Forgot Password + FirebaseAuthRepo
│       ├── lease_link/              # Deep-link & token lease lookup (rentley://lease/...)
│       ├── notifications/           # Real-time Firestore + OS status-bar notification stream
│       ├── ratings/                 # Bidirectional RateUserSheet & Trust Score updates
│       ├── tenant/                  # dashboard, browse_properties, property_detail, lease_review,
│       │                            # history, payments, nid_verification, owner_profile, profile, widgets
│       └── owner/                   # dashboard, properties, leases, payments, tenant_search,
│                                    # reminders, profile, widgets
└── test/                            # 10 unit, mapper, service & widget E2E test suites (66 tests)
```

---

## 13. Design System

- **Brand Palette:**
  - **Deep Navy (`#0F2544`)** — legal trust, headers, primary brand authority
  - **Sky Blue (`#4A90D9`)** — interactive links, focus accents, verified states
  - **Emerald Green (`#16A34A`)** — confirmed payments, ready-to-move-in badges
  - **Warm Amber** — active contracts, pending counter-offers
- **Typography & Modes:** Material 3 Light and Dark themes (`lib/core/theme/`) persisted via `SharedPreferences`.
- **Brand Identity:** Custom logo (`assets/logo.png` + `assets/app_icon.png`) rendered via `AppLogo` across Welcome, Auth, Android launcher icons, and Web favicon.
- **Figma Prototype:** [RentSync Mobile App UI V2 (Figma)](https://www.figma.com/design/NA8tVVAnpM4zURylT7fw44/RentSync-Mobile-App-UI-V2?node-id=0-1)

---

## 14. Documentation Index

| Document | Contents |
| :--- | :--- |
| [`docs/TESTING_REPORT.md`](docs/TESTING_REPORT.md) | Automated test breakdown (66/66), static analysis & live multi-device sync results |
| [`docs/FIREBASE_SETUP.md`](docs/FIREBASE_SETUP.md) | Firebase Console & CLI setup instructions for `rentley-sync` |
| [`docs/GIT_WORKFLOW.md`](docs/GIT_WORKFLOW.md) | Branching, PR conventions & team git workflow |
| [`docs/TEAM_DEVELOPMENT.md`](docs/TEAM_DEVELOPMENT.md) | 4-member phase ownership matrix & shared contract rules |
| [`docs/play_store_assets/PLAY_STORE_LISTING.md`](docs/play_store_assets/PLAY_STORE_LISTING.md) | Play Store copy, short/full descriptions, icon & feature graphic links |
| [`firestore.rules`](firestore.rules) | 728-line production Cloud Firestore Security Rules |

---

## 15. Known Limitations & Roadmap

### Known Limitations (Spark Free-Plan Release)

1. **Property Cover Photos on Browse/Detail:** Rentley runs 100% on the free Firebase **Spark** plan without paid Cloud Storage (`Blaze`). `AddPropertyScreen` validates selected images (`<= 750 KB`) and skips oversized Web uploads non-fatally, while `BrowsePropertiesScreen` renders lightweight cards (`photoUrl: ''`) to conserve daily Firestore read/bandwidth quotas. *(Payment proof slips **do** auto-compress via `ImageCompressor` and load on demand inside `PaymentProofDialog`.)*
2. **Killed-State Push Notifications:** Real-time alerts sync to both the in-app Notifications tab and Android OS status bar while the app session is active; delivery when the app is terminated requires Cloud Functions + FCM on Blaze.
3. **Web Native Feature Fallback:** On-device ML Kit OCR (`NidOcrService`) and hardware biometrics (`local_auth`) are Android/iOS native APIs; Chrome Web displays clean manual-entry / confirmation fallback dialogs.

### Roadmap (v2.0)

| Priority | Planned Feature |
| :---: | :--- |
| **P0** | Upgrade to **Firebase Cloud Storage + CDN** for multi-image apartment galleries (`5–8` WebP photos per listing) |
| **P1** | Integrate **Firebase Cloud Messaging (FCM)** + Cloud Functions for killed-state background push notifications |
| **P1** | Add **bKash / Nagad / SSLCommerz** checkout with transaction webhook verification |
| **P2** | Export signed **PDF Rental Agreements** with QR verification codes |
| **P2** | Add **Google Maps** neighborhood exploration & Dhaka area geofencing (Banani, Dhanmondi, Uttara, Gulshan, Mirpur) |

---

## 16. Team

`Mobile App Development Course` · `East Delta University` · December 2026

<!-- Optional: Save a team photo at docs/media/team.png and uncomment the line below
<p align="center"><img src="docs/media/team.png" alt="Rentley Team" width="100%" /></p>
-->

| # | Member | Role & Phase Ownership | Key Deliverables | Student ID | GitHub |
| :---: | :--- | :--- | :--- | :---: | :--- |
| 01 | **Saiada** | **Phase 1 — Tenant Frontend** | 5-tab Tenant Shell, Dashboard, Browse, Property Detail, Lease Review, History, Payments UI, Theme & Shared Widgets | `232008612` | [@Saiada](https://github.com/Saiada) |
| 02 | **Hrishika** | **Phase 2 — Owner Frontend** | 5-tab Owner Shell, Dashboard, Properties & Add Property UI, Lease Templates, Tenant Search, Payments & Reminders UI | `232008312` |[@HDTisha](https://github.com/HDTisha) |
| 03 | **Rafi** | **Phase 3 — Device Services, Lease Sync & Deployment**<br/>*(3.1 · 3.2 · 3.3)* | **3.1:** Google ML Kit NID OCR, Biometrics & Spark Blob Media<br/>**3.2:** Canonical Property/Lease Mappers & Handover/Vacate Sync<br/>**3.3:** Branding, 66-Test Suite & APK Release Build | `232007412` | [@Rafi-Un-Nisa](https://github.com/Rafi-Un-Nisa) |
| 04 | **Samia** | **Phase 4 — Auth, Payments, Ratings & Security**<br/>*(4.1 · 4.2)* | **4.1:** Email/Google Auth, Dual-Role Switch, `fullName` Persistence & Real-Time/Android 13+ Alerts<br/>**4.2:** Bidirectional Rent/Deposit Return Ledger, Mutual Ratings, Trust Score & 728-line `firestore.rules` | `232008512` | [@Tasnia-Amin-Samia](https://github.com/Tasnia-Amin-Samia)|

---

<div align="center">
  <sub><b>Rentley</b> — Transparent, verified residential renting for Bangladesh.</sub>
</div>
