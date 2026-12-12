# Rentley — 4-Member Team Development & File Ownership Matrix

## Project Root
All active development happens inside `rentley_app/`.
`tenant/` and `owner/` in the parent folder are kept untouched as read-only references.

---

## 4 Big Phases = 4 Team Member Contributions

| Phase | Member | Git Branch | Deliverable & Exclusive Scope |
|---|---|---|---|
| **Phase 1** *(Current Baseline)* | **Member 2** | `feature/tenant-frontend` | **Tenant Frontend Base (Owner-Proof & Backend-Proof)**<br>Preserved `rentley/tenant` UI/UX (with `// UPDATED SECTION` & `// NEW UPDATE` markers), Tenant ↔ Owner switch, Dark Mode, Request Negotiation input, Mutual Ratings UI, Locked Scanned NID UI, Working buttons, Shared domain models/validators/routing/theme.<br>**Files:** `lib/features/tenant/**/presentation/**`, `lib/features/tenant/widgets/**`, `lib/core/**`, `lib/features/ratings/**`, `lib/features/notifications/presentation/**`, `test/phase1_*_test.dart` |
| **Phase 2** | **Member 1** | `feature/owner-frontend` | **Complete Owner Frontend**<br>Replaces `lib/features/owner/presentation/owner_placeholder_screens.dart` with full Owner Dashboard, Properties + Lease Link generator (`rentley://lease/<token>`), Lease Applications / Negotiations review, Payment Verification, Tenant Search (NID lookup), and Owner Profile.<br>**Files:** `lib/features/owner/**/presentation/**`, `lib/features/owner/widgets/**`, `test/phase2_owner_ui_test.dart` |
| **Phase 3** | **Member 3** | `feature/auth-owner-backend` | **Shared Firebase Auth + Owner Backend + Security Rules**<br>Firebase Auth (Email/Password + Google Sign-In), Firestore Auth profile persistence, Owner Firestore repositories, Private Firestore Blob media storage (`<= 750 KB` on Spark free plan), `firestore.rules`, `firestore.indexes.json`.<br>**Files:** `lib/main.dart`, `lib/core/services/firebase_bootstrap.dart`, `lib/core/services/storage_service.dart`, `lib/features/auth/**`, `lib/features/owner/**/providers/**`, `firestore.rules`, `firestore.indexes.json`, `test/phase3_auth_owner_backend_test.dart` |
| **Phase 4** | **Member 4** | `feature/tenant-nid-lease-backend` | **Tenant Backend + NID OCR + Biometrics + Lease Link + Ratings + QA**<br>Google ML Kit on-device NID OCR, `local_auth` biometric signing, Lease Deep Link (`rentley://lease/<token>`), Tenant & Notifications Firestore repositories, Mutual Ratings Firestore persistence, Local Rent Reminders, and final E2E Android QA.<br>**Files:** `lib/core/services/{nid_ocr,biometric,notification}_service.dart`, `lib/features/tenant/**/providers/**`, `lib/features/ratings/providers/**`, `lib/features/notifications/providers/**`, `test/phase4_e2e_backend_test.dart` |

---

## Shared Contracts (Change Only via Coordinated PR to `develop`)
- `pubspec.yaml`
- `lib/core/models/*.dart`
- `lib/core/routing/app_router.dart`
- `lib/core/theme/*.dart`
- `lib/core/constants/*.dart`
- `lib/core/widgets/*.dart`

---

## Key Logical Rules Across All Phases
1. **No Self-Rental:** `ownerId` and `tenantId` must never be the same user on any property, application, lease, payment, or rating (`validateDistinctParties`).
2. **One Account, Dual Roles:** A user may hold both `tenant` and `propertyOwner` roles under one Firebase UID and switch seamlessly, without creating duplicate accounts.
3. **Preserved Tenant UI:** Existing `rentley/tenant` UI components and flows are preserved unless a logical or backend/owner-connection fix is required; every modification is marked with `// UPDATED SECTION (<feature name>)` or `// NEW UPDATE (<feature name>)`.
4. **Spark Free Plan:** No Firebase Storage (requires Blaze billing card); compressed media uses Private Firestore `Blob` documents (`<= 750 KB`).
