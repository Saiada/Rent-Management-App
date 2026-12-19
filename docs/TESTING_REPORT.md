# Rentley — Testing Report (Section 2.7)

**Application:** Rentley (`rentley_app`) — Unified Owner & Tenant Rental Management Platform  
**SDK & Toolchain:** Flutter `3.47.9` (Stable) | Dart `3.13.7`  
**Firebase Backend:** `rentley-sync` (Cloud Firestore + Firebase Authentication)  
**Test Execution Command:** `flutter test --reporter expanded`  
**Static Analysis Command:** `flutter analyze --no-fatal-infos`

---

## 1. Executive Test Summary

| Verification Type | Command / Method | Result | Coverage Summary |
| :--- | :--- | :---: | :--- |
| **Static Code Analysis** | `flutter analyze --no-fatal-infos` | **PASSED** | **0 errors, 0 warnings** (52 informational SDK deprecation hints) |
| **Automated Test Suite** | `flutter test --reporter expanded` | **PASSED (66 / 66)** | 100% pass rate across **10 test files** (Unit, Widget, & E2E) |
| **Android Release APK** | `flutter build apk --release` | **PASSED** | Built `build/app/outputs/flutter-apk/app-release.apk` (89.3 MB) |
| **Live Multi-Device Sync** | Android APK + Chrome Web on `rentley-sync` | **PASSED** | End-to-end 2-user tenancy, negotiation, payment & rating flows verified |

All automated tests run offline with a single command (`flutter test`) by automatically switching repository bindings via `isFlutterTest` (`Mock*Repository` implementations for deterministic execution), while pure Firestore mappers and parsers validate live production serialization.

---

## 2. Automated Test Suite Breakdown (10 Files — 66 Tests)

### A. Unit & Business-Logic Tests
1. **`test/phase1_contracts_test.dart`** — Verifies Tenant domain contracts (`TenantDashboardData`, `PropertyListing`, `PropertyDetail`, `TenantHistoryData`, `PaymentSubmissionData`, `TenantProfileData`) and repository state invariants.
2. **`test/phase3_auth_bootstrap_test.dart`** — Tests `AuthRepository` contracts, multi-role `switchRole()` retention, `users/{uid}` bootstrapping, preserving registered `fullName` on re-login (preventing email-prefix overwrites), and relative notification timestamp formatting (`formatNotificationTime`).
3. **`test/phase3_properties_sync_test.dart`** — Validates canonical `propertyToFirestoreMap`, `templateFromFirestoreMap`, `listingFromFirestoreMap`, and `detailFromFirestoreMap` round-trips, **No Self-Rental** (`filterVacantExcludingOwner`), vacant-only template editing (`OwnerPropertiesNotifier.updatePropertyFromTemplate`), shareable `rentley://lease/...` resolution (`LeaseLinkResolverScreen`), and `ON CONTRACT` mapping.
4. **`test/phase3_leases_sync_test.dart`** — Validates 8 lease application lifecycle states, negotiation message threads, `ownerApproved -> confirmApprovedOffer -> active` agreement transitions, **One Active Lease Rule** enforcement with 2-month vacate-notice validation, future move-in month due-date calculation (`parseMoveInMonth`), and `approved -> completed` transitions.
5. **`test/phase3_payments_ratings_test.dart`** — Tests bidirectional `tenantToOwner` (Monthly Rent / Security Deposit) and `ownerToTenant` (**Deposit Return**) payment mappers, rejection reason tracking, `ImageCompressor` 700 KB size caps, deterministic `{agreementId}_{fromUid}` mutual ratings, and `computeTenantTrustScore` (`0–100`) calculations.
6. **`test/phase4_services_test.dart`** — Tests `NidOcrService` Bangladesh Smart NID regex parsing (`10`, `13`, `17`-digit NIDs, spaced digits, Name/Father/DOB extraction, back-card address parsing), strict **no-demo-fallback** behavior on blurry/blank scans, and `FirestoreBlobStorageService` 750 KB validation guards.

### B. Widget, Component & End-to-End Integration Tests
7. **`test/widget_test.dart`** — Root `RentleyApp` smoke boot test verifying initial Welcome screen mount and Riverpod `ProviderScope`.
8. **`test/phase1_e2e_widget_test.dart`** — Full end-to-end UI flows across mobile viewport (`412x915`):
   - Inline authentication error handling without splash-trap loops.
   - Demo Owner 5-tab navigation, rating a tenant, Light/Dark theme persistence, role switch to Tenant, Browse -> Property Detail -> Lease Review -> Payment submission.
9. **`test/phase2_owner_ui_test.dart`** — Verifies `OwnerDashboardScreen` metrics, `PendingActionsScreen`, `TenantNidSearchScreen`, `OwnerRemindersScreen` with date picking, `AddPropertyScreen`, and `OwnerLeasesScreen` template editing.
10. **`test/phase4_fullstack_sync_test.dart`** — Integration verification across real-time notification streaming, multi-user lease synchronization, and live `occupied` unit count updates.

---

## 3. Multi-Device Live Firebase Integration Testing

Alongside automated CI tests, Rentley was tested end-to-end across two separate physical/browser accounts simultaneously connected to live Firebase project **`rentley-sync`** (Android Release/Debug APK + Chrome Web):

- **Identity & Auth:** Verified Email/Password sign-up/sign-in, Google Sign-In on Android and Chrome Web, dual-role switching (`Tenant` ↔ `Property Owner`), and on-device ML Kit NID scanning.
- **Listing to Active Lease Lifecycle:** Owner created a property (`Rent + Deposit + Service Charge`), shared its lease link, Tenant applied with verified NID & counter-offer, Owner inspected applicant Trust Score (`50/100` for new account) and approved (`ownerApproved`), and Tenant confirmed handover—atomically updating `Occupied Units`, showing `● On Your Active Lease` for the resident tenant and `ON CONTRACT` for other browsers.
- **Bidirectional Payments & Security Rules:** Tenant submitted compressed (`< 700 KB`) rent & deposit proof slips verified live in Owner's modal proof dialog; Owner uploaded **`Deposit Return`** slip confirmed by Tenant; `firestore.rules` (728 lines) blocked unauthorized self-rentals and counterparty tampering.

**Conclusion:** All 66 automated tests pass without skipped or relaxed assertions, static analysis reports 0 errors/warnings, and the release APK runs verified against production Firebase rules.
