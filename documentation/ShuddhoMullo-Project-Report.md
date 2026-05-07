# ShuddhoMullo

## Fair-price agricultural marketplace for Bangladesh

**Final Project Report**

---

**Project Name:** ShuddhoMullo
**Course:** Final Year Thesis Project
**Platform:** Cross-platform (Android, Web)
**Live URL:** https://shuddhomullo-demo.web.app
**Date of report:** 2026

---

\pagebreak

## Table of Contents

1. Executive summary
2. Problem statement & motivation
3. Project objectives & scope
4. Technology stack
5. System architecture
6. User roles and primary flows
7. Feature catalogue
8. Firestore data model
9. Authentication flow
10. Fair-price algorithm
11. Platform-margin pricing
12. Notification system
13. Order lifecycle
14. Security model
15. Web build specifics
16. Deployment pipeline
17. Limitations & future improvements
18. Anticipated examiner questions and answers
19. Appendix A — package-by-package rationale
20. Appendix B — `lib/` file tree
21. Appendix C — glossary

\pagebreak

# 1. Executive summary

ShuddhoMullo (literally "fair price") is a three-sided marketplace that connects rural Bangladeshi farmers with traders who buy their crops, while inserting an honest, capped intermediary fee in place of the unregulated middleman markup that currently absorbs much of the farmer's earnings. The application is built as a single Flutter codebase running on Android and the web, backed by Firebase services (Authentication, Firestore, Cloud Messaging) and Cloudinary for image hosting.

The system has three roles: **farmer** (lists crops, records production costs, sees a computed fair-price band), **buyer / trader** (browses the marketplace, places offers, pays at completion), and **admin** (moderates listings and users, sets the platform margin, settles payments to farmers). The fair-price calculation is rule-based — `(seed + fertilizer + labor + transport + other) ÷ yield × (1 + margin)` with a default 20% farmer profit margin — and is shown only to the farmer. The platform margin is a separate, admin-controlled value capped at 5% that is added on top of the farmer's expected price before it reaches the buyer; orders capture both prices at the moment of creation so settlements stay locked even if the global margin is later changed.

# 2. Problem statement & motivation

In Bangladesh's traditional agricultural supply chain, a farmer typically sells their crop to a local middleman (paikar) at a price the middleman dictates, often 30–50% below the eventual retail price. The middleman has access to market-rate information that the farmer does not, and the farmer is rarely in a position to negotiate because the produce is perishable and time-sensitive. The result is that the farmer absorbs most of the agricultural risk while capturing a small fraction of the value, and the end consumer pays a price inflated by an opaque chain of intermediaries.

ShuddhoMullo addresses three concrete problems:

1. **Information asymmetry.** Farmers do not have a structured way to know what their crop is worth. The fair-price engine computes a defensible number from their own input costs, giving them a baseline to negotiate from.
2. **Unregulated markup.** The platform's margin is fixed by the admin, capped at 5%, and disclosed to the farmer at listing time. There is no opaque middleman layer.
3. **Lack of access to buyers.** The marketplace lets any verified trader anywhere in the country see the listings and place offers without needing to physically visit the farmer's village.

# 3. Project objectives & scope

**Functional objectives**

- Onboard farmers, traders, and an admin role with NID-based identity verification.
- Let farmers list crops, log production costs, and view a computed fair-price band.
- Let traders browse listings, send purchase offers, and complete orders end-to-end (negotiation → acceptance → loading → transport → delivery → payment).
- Let admins moderate users and listings, control the platform-wide margin, and view transaction history.
- Push role-aware notifications for status changes; provide an in-app inbox.
- Run on Android and on a public web URL with the same backend.
- Support Bangla and English with locale-aware numerals.

**Out of scope** (and explicitly noted as future work)

- A real payment gateway. The current build simulates bKash / Nagad / SSLCommerz transactions.
- Server-side push delivery via Cloud Functions. Notifications are written directly from clients into a per-user inbox, with FCM topic subscription on Android only.
- Logistics tracking with maps. The order has location text fields but no GPS integration.

\pagebreak

# 4. Technology stack

| Layer | Choice | Why |
|---|---|---|
| UI framework | Flutter ^3.11.0 | Single codebase for Android + web; fast iteration; mature widgets. |
| State management | `flutter_riverpod` ^2.5.1 | Compile-time safe, scope-aware, no `BuildContext` requirement for reads. |
| Routing | `go_router` ^14.6.2 | Declarative URL-driven navigation; supports `redirect` for auth gating; works with browser back/forward on web. |
| Authentication | `firebase_auth` ^5.3.3 + `google_sign_in` ^6.2.2 | Battle-tested email/password + Google OAuth. |
| Database | `cloud_firestore` ^5.5.0 | Real-time listeners; security rules at the document level; schema-less so the model can evolve quickly. |
| File storage | `cloudinary_public` ^0.23.1 | Free tier with image transformations; off-loads photo storage from Firestore (which would otherwise count toward Spark plan quota). |
| Push messaging | `firebase_messaging` ^15.1.5 | FCM topic subscriptions for per-user delivery on Android. |
| Image picking | `image_picker` ^1.1.2 | Cross-platform; returns an `XFile` that can be read as bytes (web) or as a path (mobile). |
| Charts | `fl_chart` ^0.70.0 | Pure Dart; renders the admin analytics charts. |
| Localisation | `flutter_localizations` + `intl` ^0.20.2 | Standard Flutter i18n baseline (the app uses its own `tr(bn, en)` helper on top, see §17). |
| OTA updates (mobile only) | `dio` + `path_provider` + `open_filex` + `package_info_plus` | In-app APK download from GitHub Releases. |
| Image preview cache | `cached_network_image` ^3.4.1 | Memory + disk cache for marketplace tiles. |

The version pins above are mirrored exactly in `pubspec.yaml`. The Flutter SDK is constrained to `^3.11.0`, which gives Dart 3 features (records, patterns, sealed classes) used in routing, models, and notification types.

# 5. System architecture

The application follows a four-layer design that mirrors what Riverpod + Firebase encourage out of the box. From top to bottom:

```
┌──────────────────────────────────────────────────────────────┐
│                     Presentation layer                       │
│   Screens, widgets (lib/features/**/presentation/, core/widgets) │
└────────────────────────────┬─────────────────────────────────┘
                             │  ref.watch / ref.read
                             ▼
┌──────────────────────────────────────────────────────────────┐
│                       Provider layer                         │
│   Riverpod providers (lib/data/services/providers.dart,       │
│   lib/features/**/providers/*.dart)                          │
└────────────────────────────┬─────────────────────────────────┘
                             │  Calls repository methods
                             ▼
┌──────────────────────────────────────────────────────────────┐
│                      Repository layer                        │
│   AuthRepository, CropRepository, OrderRepository,           │
│   PlatformConfigRepository, etc. (lib/data/repositories/)    │
└────────────────────────────┬─────────────────────────────────┘
                             │  Talks to Firebase + Cloudinary
                             ▼
┌──────────────────────────────────────────────────────────────┐
│            Firebase + Cloudinary backends                    │
│   FirebaseAuth · Firestore · FirebaseMessaging · Cloudinary  │
└──────────────────────────────────────────────────────────────┘
```

Every repository is a plain Dart class that takes Firebase singletons through its constructor — there is no `FirebaseAuth.instance` call buried anywhere in repository code. That makes them trivial to mock for tests and for the hot-restart flow during development.

Riverpod providers wrap each repository in a `Provider`, and a few `StreamProvider`s expose live data (`authStateProvider`, `currentUserProvider`, `farmerCropsProvider`, `myNotificationsProvider`). The presentation layer reads from these providers and never speaks to Firebase directly. This isolation is what makes the codebase work the same way on web as on Android — `kIsWeb` branching lives in repositories and one or two services, not in screens.

The router is built once as `appRouterProvider` (`lib/core/routing/app_router.dart`) and watches `authStateProvider` and `currentUserProvider`; whenever auth state changes the router re-evaluates its `redirect`, which keeps unauthenticated users on the auth flow and authenticated users on their role's shell.

# 6. User roles and primary flows

ShuddhoMullo distinguishes three roles. They are stored as a `role` enum on each user's profile document (`/users/{uid}.role`) and are checked by `firestore.rules` on every read and write that has any privacy or authorization implication.

## 6.1 Farmer

A farmer's typical happy path:

1. Sign up with email/password or Google. Pick the farmer role on the role-select screen if creating a new account, or complete the profile if signing in via Google for the first time.
2. Upload an NID image and submit it for verification. Until an admin approves it, listing and ordering are blocked at the UI level by a `VerificationRequiredBanner`.
3. From the farmer dashboard tap **Add crop**. Fill in name, variety, land area, expected yield, location, and optionally a photo.
4. From the cost form, log the production costs (seed, fertilizer, labor, transport, other). On save the fair-price engine runs and the result is persisted both as a separate `priceCalculations` document and as `costPerKg`, `fairPriceLow`, `fairPriceHigh` on the parent `crops` document so the dashboard does not need a second query.
5. Tap **Sell on marketplace**. Confirm quantity and the expected per-kg price (the price the farmer will earn). The sell screen shows a live breakdown — buyer pays X, platform takes Y, you receive Z — using the global platform margin pulled in real time from `/config/platform`.
6. Receive offers in the orders tab. Accept or reject. After acceptance: mark loaded, start the trip, the buyer confirms receipt, the order is settled, and the farmer rates the buyer.

## 6.2 Buyer / trader

1. Same sign-up flow; choose the buyer/trader role.
2. NID verification.
3. Browse the marketplace at `/buyer/marketplace`. Each tile shows the crop, photo, quantity, the buyer-facing price (farmer expected price + the platform margin), and a market-rate chip.
4. Tap a tile, review the listing, and send an offer. The order is created with the offered per-kg price (final, margin baked in) and a back-calculated farmer-side price stamped onto it so settlements stay correct even if the listing's margin later changes.
5. After the farmer accepts, the buyer pays through the simulated payment sheet (bKash / Nagad / SSLCommerz). Once the trip lands, the buyer marks the order as received, completing it.
6. Both parties rate each other; ratings are written to `/ratings` and rolled up into `users.{rating, totalRatings}` atomically.

## 6.3 Admin

1. Sign in. The role is hardcoded for seed accounts; the admin shell at `/admin` is unreachable from the buyer / farmer routes because of the role-isolation redirect.
2. From the admin dashboard, see live counts (users, crops, orders, transactions), three analytics charts, and a global platform-margin slider.
3. Approve incoming NID verifications by visiting the user's detail screen.
4. Stamp today's market price onto each crop so the farmer's fair-price calculation has an authoritative rate to compare against.
5. Set the platform-wide margin (0–5%); saving fans the new value out to every active and draft crop in a Firestore batch write so all buyers see the new pricing immediately.
6. Mark listings as sold or delete them; block users; review every transaction.
7. Reply to incoming support chat messages from the support inbox.

\pagebreak

# 7. Feature catalogue

| Group | Feature | Notes |
|---|---|---|
| Auth | Email + password sign-up / sign-in | `AuthRepository.signUp`, `.signInWithEmail` |
| Auth | Google sign-in (web + mobile, two paths) | Web: `signInWithPopup`. Mobile: `google_sign_in` package + `signInWithCredential`. |
| Auth | Forgot password / reset email | Routed at `/forgot`. |
| Auth | Change password | `/change-password` for email/password users only. |
| Auth | NID image upload + admin verification | Two-stage; until verified the user cannot list, order, or rate. |
| Onboarding | Bangla / English language picker | Persisted in `SharedPreferences`; locale-aware numerals. |
| Farmer | Add / edit crop with photo | Cloudinary upload, kIsWeb-aware. |
| Farmer | Cost entry → fair-price calculation | One-shot, persists snapshot + denormalised fields on the crop. |
| Farmer | Sell-crop screen with live buyer-price preview | Reads global platform margin live; shows farmer / platform / buyer split. |
| Farmer | Crop history (per-cost, per-snapshot timeline) | `/farmer/crop/<id>/history`. |
| Farmer | Income history (sum of completed orders) | Shared with buyer. |
| Buyer | Marketplace browse with filters | Crop, area, sort by newest / price asc / price desc / quantity. |
| Buyer | Crop detail with offer form | Quantity + per-kg price; defaults to listed buyer price. |
| Buyer | Market-rate summary card per crop name | Local market price + average listed price. |
| Buyer | Send offer creates a pending order | `OrderStatus.pending`. |
| Order | Six-state status machine | See §13. |
| Order | Order detail with role-aware payout breakdown | Farmer sees "you receive"; admin sees full split; buyer sees a single total. |
| Payment | Simulated bKash / Nagad / SSLCommerz | `FakePaymentService.simulatePayment` with 3 second delay. |
| Rating | Post-completion peer rating | One-shot per (orderId, raterId); rolls up into `users` atomically. |
| Notifications | In-app inbox with red-pill badge | `notifications` collection; bell badge in WebHeader. |
| Notifications | FCM topic subscription on Android | `user_<uid>` topic; web is a no-op. |
| Admin | NID approval | `/admin/users/<uid>` with verify / revoke buttons. |
| Admin | Daily market-price stamping | Per crop, gates the farmer's cost form. |
| Admin | Global platform-margin slider | 0–5% with batch fan-out. |
| Admin | Listing moderation (mark sold / delete) | With confirmation dialogs. |
| Admin | Block / unblock user | `users.blocked` flag enforced in rules. |
| Admin | Charts | Crops per week, payment-method pie, daily volume. |
| Admin | Support chat inbox + reply | `/admin/support`, per-user subcollections. |
| Updates (mobile only) | OTA APK update via GitHub Releases | `dio` download + `open_filex` install. |

# 8. Firestore data model

All collections are at the root unless noted. Documents are keyed by Firebase-generated IDs except where the path indicates a stable identifier. Sensitive fields are stored as plain strings with Latin digits regardless of input language so admin search works locale-agnostically.

### `/users/{uid}`

| Field | Type | Purpose |
|---|---|---|
| `name`, `email`, `phone` | string | Profile basics. |
| `role` | string `'farmer' \| 'buyer' \| 'admin'` | Drives routing, role-collection mirror, security rules. |
| `village`, `union`, `district` | string | Geographic context. |
| `nidNumber`, `nidImageUrl`, `nidVerified` | string?, string?, bool | NID verification state. |
| `nidStatus` | enum string | `notSubmitted`, `pending`, `verified`, `revoked`. |
| `bkashNumber`, `nagadNumber`, `bankAccount` | string? | Payment destinations (Latin digits). |
| `totalLandAcres` | number? | Farmers only. |
| `rating`, `totalRatings`, `totalOrders`, `successRate` | number | Rolled-up stats. |
| `blocked` | bool | Admin block flag. |
| `createdAt` | timestamp | |
| `profilePhotoUrl` | string? | Cloudinary URL. |

There are also role-mirror collections `/farmers/{uid}`, `/buyers/{uid}`, `/admins/{uid}` written atomically in `AuthRepository.signUp` so admin queries by role can hit a small collection.

### `/crops/{cropId}`

| Field | Type | Purpose |
|---|---|---|
| `farmerId` | string | Owner. |
| `cropName`, `variety`, `location` | string | |
| `landAcres`, `expectedYieldKg`, `quantityKg` | number | |
| `status` | string `'draft' \| 'active' \| 'sold'` | Lifecycle. |
| `costPerKg` | number | Denormalised from `priceCalculations`. |
| `listedPricePerKg` | number | Farmer's expected per-kg price. |
| `fairPriceLow`, `fairPriceHigh` | number | ±5% band from the engine. |
| `marketPrice` | number | Admin-stamped reference. |
| `platformMarginPercent` | number | Per-listing margin (capped 0–5%). |
| `qualityLabel` | string? | "ভালো / মাঝারি / নিম্ন". |
| `imageUrl` | string? | Cloudinary URL. |
| `createdAt` | timestamp | |

### `/costs/{costId}`

Per-cost record, append-only. `seed`, `fertilizer`, `labor`, `transport`, `other`, `cropId`, `farmerId`, `createdAt`.

### `/priceCalculations/{pcId}`

Snapshot of every fair-price computation: `costPerKg`, `fairPriceLow`, `fairPriceHigh`, `profitMargin`, `cropId`, `farmerId`, `createdAt`. Powers the farmer's crop history.

### `/orders/{orderId}`

| Field | Type | Purpose |
|---|---|---|
| `buyerId`, `buyerName`, `buyerPhone`, `buyerLocation` | string | |
| `farmerId`, `farmerName`, `farmerPhone`, `farmerLocation` | string | |
| `cropId`, `cropName` | string | Denormalised for list display. |
| `quantityKg`, `offeredPricePerKg` | number | What the buyer pays. |
| `farmerPricePerKg` | number | What the farmer earns — **frozen at order time**. |
| `status` | enum string | See §13. |
| `deliveryMode` | string `'buyerPickup' \| 'farmerDeliver'` | |
| `pickupAt`, `deliverAt` | timestamp? | |
| `paid` | bool | Set by `FakePaymentService` after successful simulation. |
| `margin` | number | Legacy field, retained for older orders. |
| `createdAt` | timestamp | |

### `/ratings/{ratingId}`

`orderId`, `raterId`, `rateeId`, `stars` (1–5), `comment`, `createdAt`. Atomic rollup to `users.{rating, totalRatings}` on write.

### `/transactions/{transactionId}`

`orderId`, `payerId`, `payeeId`, `amount`, `method` (`'bkash' \| 'nagad' \| 'sslcommerz'`), `status`, `createdAt`. Powers the income-history screen and admin transactions tab.

### `/notifications/{notifId}`

`userId`, `title`, `body`, `type` (enum), `route` (deep-link path), `read`, `createdAt`. The inbox screen streams the latest 50 documents for the signed-in user.

### `/supportChats/{uid}` + `/supportChats/{uid}/messages/{messageId}`

The chat document id is the non-admin user's uid. Messages have `senderId`, `text`, `createdAt`. Rules give the chat owner and any admin read/write access; `request.resource.data.senderId == myUid()` prevents impersonation.

### `/config/platform`

Single document with `marginPercent`. Read by `PlatformConfigRepository.watchPlatformMargin` and updated atomically with a fan-out batch write to all active and draft crops on save.

\pagebreak

# 9. Authentication flow

Implemented in `lib/data/repositories/auth_repository.dart`.

## 9.1 Email and password

`signUp(email, password, name, phone, role, village, union)` does four things in order:

1. `FirebaseAuth.createUserWithEmailAndPassword`.
2. Build a `UserProfile` from the supplied fields and write it to `/users/{uid}`.
3. Mirror it into `/farmers/{uid}` or `/buyers/{uid}` or `/admins/{uid}` based on role.
4. Send a verification email.

`signInWithEmail(email, password)` returns the matching profile or throws a translated `FirebaseAuthException`. Errors are mapped to bilingual messages by `lib/core/utils/auth_error.dart`.

## 9.2 Google OAuth — two paths

The web and mobile flows diverge because the `google_sign_in` package's web implementation registers a Google Identity Services (GSI) client on the page using whatever `clientId` is supplied at construction. That client's authorized redirect URIs include `localhost` for dev but cannot include the deployed origin without manual configuration in the Google Cloud OAuth client. On the deployed site this would fail with `Error 400: redirect_uri_mismatch`.

The fix in `AuthRepository`'s constructor is to **not** instantiate `GoogleSignIn` on web at all — the field is nullable and the kIsWeb branch falls through to `FirebaseAuth.signInWithPopup(GoogleAuthProvider())`, which routes through Firebase's own auth handler at `https://<project>.firebaseapp.com/__/auth/handler`. That handler is auto-registered by Firebase and works on every authorized domain in the Firebase Authentication settings.

```dart
if (kIsWeb) {
  final provider = GoogleAuthProvider()
    ..addScope('email')..addScope('profile')
    ..setCustomParameters({'prompt': 'select_account'});
  cred = await _auth.signInWithPopup(provider);
} else {
  final account = await _google!.signIn();
  final auth = await account.authentication;
  cred = await _auth.signInWithCredential(
    GoogleAuthProvider.credential(
      idToken: auth.idToken,
      accessToken: auth.accessToken,
    ),
  );
}
```

After either branch, if the resulting `User` has no `/users/{uid}` document yet (first-time Google sign-in), `currentUserProvider` emits null with the doc settled, and the router sends the user to `/complete-profile` to pick a role and fill in the missing fields. After that screen submits, the user lands in their role's shell.

## 9.3 Sign-out

`AuthRepository.signOut` unsubscribes the user from their FCM topic on mobile, signs out of Google (also mobile only — `_google?.signOut()`), and finally calls `FirebaseAuth.signOut()`. The router's redirect detects the auth-state change and navigates back to `/` (web) or `/role` (mobile).

# 10. Fair-price algorithm

Implemented in `lib/data/services/fair_price_service.dart`.

```
totalCost  = seed + fertilizer + labor + transport + other
costPerKg  = totalCost / totalYieldKg
fairPrice  = costPerKg × (1 + profitMargin)   // default margin 20%
fairLow    = round(fairPrice × 0.95)
fairHigh   = round(fairPrice × 1.05)
```

The ±5% band is rounded to whole taka, which matches how prices are quoted in the bazaar (e.g. ২৭–৩০ টাকা/কেজি). When the farmer saves a cost record the engine runs, a `priceCalculations` document is written, and the parent crop document is updated with `costPerKg`, `fairPriceLow`, `fairPriceHigh` so the dashboard does not need a second query. The 20% default profit margin is taken from the project's original specification and is the value the farmer's fair-price calculation uses; it is **distinct from** the platform margin (next section) and is not displayed to the buyer.

# 11. Platform-margin pricing

Implemented in `lib/data/services/pricing_service.dart` and `lib/data/repositories/platform_config_repository.dart`.

The platform sits between the farmer and the buyer. The farmer enters the price they want to **earn** per kg. The platform marks that up by a configurable percentage and shows the marked-up price to the buyer. After the order completes, the admin pays the farmer their expected price and keeps the margin as platform profit.

```
buyerPrice    = farmerPrice × (1 + marginPercent / 100)
marginPerKg   = buyerPrice − farmerPrice
```

The math is implemented with two-decimal precision rather than rounding to whole taka, because rounding distorts the effective rate badly at low farmer prices (a 3% margin on ৳19 should land at ৳19.57, not ৳20, which would inflate the apparent rate to ~5%).

The margin lives in two places:

1. **Per-listing** on the crop document (`platformMarginPercent`). Admin can override a single listing from the admin listing detail screen. Crops snapshot the current global value at creation time.
2. **Globally** in `/config/platform.marginPercent`. The admin dashboard exposes a slider 0–5%; saving writes the config doc and **then batches an update to every active and draft crop** so existing buyers and in-progress drafts both reprice. Sold crops are intentionally untouched — their orders already captured a frozen `farmerPricePerKg`.

The cap is 5%. It is enforced both at write time (`PricingService.kMaxMarginPercent`) and at read time (clamping in `PricingService.buyerPrice`), so a manually-edited Firestore value above 5 still produces a 5%-capped buyer price. The cap exists because the platform should never silently take more than a small service fee; anything beyond becomes the same opaque markup the system was built to replace.

When a buyer creates an order, both prices are written: `offeredPricePerKg` (what the buyer pays) and `farmerPricePerKg` (what the farmer earns at this transaction). If the buyer counter-offers a different price, `farmerPricePerKg` is back-calculated by reversing the listing's margin so the farmer's share scales proportionally. After the order is created, neither price moves — the admin can change the global margin freely without affecting any already-accepted settlement.

# 12. Notification system

Implemented in `lib/data/services/notification_service.dart` and consumed by `lib/features/notifications/`.

Each notification is a single Firestore document under `/notifications` with `userId`, `title`, `body`, `type` (an `AppNotificationType` enum: `newOrder`, `orderAccepted`, `orderRejected`, `orderCompleted`, `paymentReceived`, `priceAlert`), an optional `route` for deep-linking, and a `read` flag. Repositories call `NotificationService.push(...)` whenever something interesting happens: a buyer creates an order, the farmer accepts or rejects, the buyer pays, an admin verifies an NID, and so on. Each repository wraps these calls in try/catch so a transient FCM blip cannot undo the underlying Firestore write that succeeded.

The inbox screen at `/notifications` streams the most recent 50 notifications for the signed-in user, sorted descending by `createdAt`. Tapping a row marks it read (atomic flip on the doc) and navigates to the deep-link route if one is present.

The bell icon in the WebHeader (and mobile drawer) reads `unreadNotificationCountProvider` and shows a red pill with the count in Bangla digits, capped at "৯+" for ten or more. The icon switches between filled and outlined variants based on whether there is anything unread.

On Android the user is also subscribed to the FCM topic `user_<uid>` at sign-in and unsubscribed at sign-out, which would let an admin push real notifications from the Firebase console during a demo. On web the topic methods throw `UnimplementedError`, so both `subscribeForUser` and `unsubscribeForUser` are guarded by `kIsWeb` and become no-ops.

# 13. Order lifecycle

`OrderStatus` is a Dart enum (`lib/data/models/order.dart`) with six values plus a terminal rejection state. Transitions:

```
        ┌──────────────────────────── rejected ◀──── (farmer)
        │
  pending ──(farmer)──▶ discussion ──(farmer)──▶ accepted
                                                    │
                                              (farmer marks loaded)
                                                    │
                                                    ▼
                                                 pickup
                                                    │
                                              (farmer starts trip)
                                                    │
                                                    ▼
                                                transport
                                                    │
                                              (buyer confirms receipt)
                                                    │
                                                    ▼
                                                completed
```

- **pending** → `OrderRepository.create` is called by the buyer's offer form. Farmer is notified (`AppNotificationType.newOrder`).
- **discussion** → reached from `pending` if the farmer comments instead of immediately accepting (the demo uses a status flip, a real chat would replace this state).
- **accepted** / **rejected** → farmer flips status from the order detail screen. Both fire role-aware notifications.
- **pickup** → farmer marks the goods loaded. The order detail screen shows a "Loaded" button only to the farmer at status `accepted`.
- **transport** → farmer starts the trip. Buyer is notified.
- **completed** → buyer confirms receipt (after payment if delivery mode is `farmerDeliver`).

The order detail screen renders only the action buttons that apply to the current viewer at the current status, so a farmer never sees a "Pay now" button and a buyer never sees "Start trip". Payment becomes available to the buyer once the order leaves negotiation (status ≥ accepted) and remains available until the order is `completed`.

# 14. Security model

Implemented in `firestore.rules`. Highlights:

- **`signedIn()`** and **`myUid()`** helpers cover the basic auth gate.
- **`isAdmin()`** reads the requester's `/users/{myUid}.role` and returns `true` only for admin docs.
- **`/users/{uid}`** — read is open to any signed-in user (so a buyer can see a farmer's name and rating); writes are limited to the user themselves, except for admin-controlled fields (`nidVerified`, `blocked`, `rating`, `totalRatings`) which only admin can write.
- **`/crops/{cropId}`** — read is open to any signed-in user; create/update is restricted to the owning farmer or an admin; admin-only fields (`marketPrice`, `platformMarginPercent`) are write-protected with a per-field check.
- **`/orders/{orderId}`** — read and write are gated to the buyer, the farmer, or an admin; status transitions are validated server-side.
- **`/ratings/{ratingId}`** — only the rater can create their own row, and only once per (orderId, raterId).
- **`/notifications/{notifId}`** — the recipient can read and mark-as-read; only the writer (or admin) can delete.
- **`/config/{configId}`** — read open to any signed-in user; write admin-only.
- **`/supportChats/{uid}/messages/{messageId}`** — chat owner and admins can read/write; `request.resource.data.senderId == myUid()` prevents impersonation.

The NID verification gate is applied **client-side** through `isFullyVerified(me)` (returns true for admins or NID-verified non-admins), which gates listing, ordering, and rating buttons. The same fields are checked again server-side on every relevant write so an attacker bypassing the UI still cannot create unverified listings.

\pagebreak

# 15. Web build specifics

The Flutter codebase compiles to web with very few `kIsWeb` branches. The actual divergences are:

- **Cloudinary upload** (`lib/data/services/cloudinary_service.dart`). On web the picked image is a `blob:` URL and `dart:io File` does not exist, so `CloudinaryFile.fromBytesData(await xfile.readAsBytes(), ...)` reads the bytes in memory. On mobile `CloudinaryFile.fromFile(xfile.path, ...)` reads the OS path directly.
- **Image preview** (`lib/core/widgets/picked_image.dart`). One small helper switches between `Image.network(file.path)` (web blob URL) and `Image.file(File(file.path))` (mobile path).
- **FCM topics** (`notification_service.dart`). `subscribeToTopic` and `unsubscribeFromTopic` are not implemented in the Firebase Messaging web SDK; both methods are wrapped in a `kIsWeb` guard and no-op on web.
- **APK update flow** (`lib/features/updates/presentation/update_check_bootstrap.dart`). On web the bootstrap returns the child unchanged, so the version-check dialog never fires. Browsers refresh to get the latest deploy.
- **Google sign-in** (§9.2). Web uses `signInWithPopup`; mobile uses the `google_sign_in` package.
- **URL strategy** (`lib/main.dart`). `setUrlStrategy(PathUrlStrategy())` is called before `runApp` so URLs render as `/farmer/orders` rather than `/#/farmer/orders`.
- **Locale-aware digit input** (`lib/core/utils/locale_digit_formatter.dart`). A single `TextInputFormatter` flips digits to match the active locale as the user types — `5` becomes `৫` in Bangla mode, `৫` becomes `5` in English mode. Server-side fields (phone, NID, bank account) always persist as Latin digits via `Bn.toLatin` so admin search stays locale-agnostic.
- **Service-worker kill switch** (`web/sw_kill_template.js`). The first deploys shipped with Flutter's default PWA service worker, which then trapped browsers on the cached old build. We rebuild with `--pwa-strategy=none` and ship a kill-switch service worker at the same URL whose `activate` handler calls `unregister()`, deletes Cache Storage, and force-reloads every controlled tab. The next time the browser checks for an SW update (which it does on every navigation), it pulls the kill switch, activates it, and the user lands on a clean SW-less build forever after. New visitors with no SW history pick up the latest deploy on first visit.
- **Firebase Hosting cache headers** (`firebase.json`). `index.html`, `flutter.js`, `flutter_bootstrap.js`, `flutter_service_worker.js`, `manifest.json`, and `version.json` are served `Cache-Control: no-cache, no-store, must-revalidate`. Hashed assets (CanvasKit, fonts, images) keep a one-week immutable cache.

# 16. Deployment pipeline

**Android.** `release.sh` (at the project root) bumps the version in `pubspec.yaml`, runs `flutter build apk --release --split-per-abi`, uploads the resulting per-architecture APKs to a GitHub Release, and writes the new version and download URL to a Firestore doc that the in-app update checker reads on launch.

**Web.** `flutter build web --release --pwa-strategy=none` builds the production bundle, `cp web/sw_kill_template.js build/web/flutter_service_worker.js` overlays the kill switch on top of the empty placeholder Flutter leaves, and `firebase deploy --only hosting --project shuddhomullo-demo` ships it. Both the `.web.app` and `.firebaseapp.com` URLs serve the same build.

**Firestore rules.** Deployed separately with `firebase deploy --only firestore:rules`.

# 17. Limitations & future improvements

- **Real payment gateway.** The current `FakePaymentService` writes a `transactions` document after a 3-second delay; the buyer never actually pays. Integrating bKash, Nagad, and SSLCommerz with real callback URLs and a backend reconciliation step is the next major milestone.
- **Server-side push.** Notifications are written client-side into Firestore. A Cloud Function trigger on `/notifications/{id}` that fans out via FCM topics would deliver on Android even when the recipient's app is not running.
- **Offline mode.** Firestore's offline cache is enabled by default, but write paths are not designed around offline-first conflict resolution. A real-world rural deployment would benefit from explicit drafts that sync when reconnected.
- **Automated tests.** The codebase has an example unit test (`test/unit/land_units_test.dart`); end-to-end widget tests for each role's happy path would catch regressions during future feature work.
- **Logistics tracking.** The order has location text fields. A real deployment would integrate a maps SDK with live driver location for the transport state.
- **Two-factor auth.** Only password and Google are supported. SMS or TOTP would harden admin sign-in especially.
- **Rich admin analytics.** The current charts are read off the same denormalised collections; a dedicated analytics aggregation job would unlock cohort metrics, retention, and per-region trends.

\pagebreak

# 18. Anticipated examiner questions and answers

The questions below are organised into five themes — tech stack, architecture, domain & pricing, implementation details, and security & data — followed by two future-work questions.

## 18.1 Tech-stack rationale

### Q1. Why Flutter and not React Native or native Android?

Flutter compiles a single codebase to Android, iOS, and the web with one rendering engine, which suits a thesis project that needed to ship both a phone app for rural farmers and a public web URL for the demo to thesis examiners. React Native renders through the host platform's UI toolkit and would have required extra plumbing for the web target; native Android-only would have ruled out the web deliverable entirely. Dart's strongly typed object model also keeps the codebase consistent across feature areas — every screen writes the same way against `flutter_riverpod` and `firebase_*` packages — which made it easier for a small team to maintain.

### Q2. Why Firebase and not a custom Node/Postgres backend?

A custom backend would have required hosting, an ORM, an API layer, an auth service, a push-notification service, and a CDN — plus the security and CI work to keep all of that running. Firebase rolls all of those into a free tier that comfortably covers a thesis demo's traffic and gives us push notifications, real-time listeners, and document-level security rules out of the box. The trade-off is vendor lock-in and per-row pricing if the project ever scales; the repository layer (every Firebase call goes through one of the classes under `lib/data/repositories/`) is structured so the transition to a different backend would be a contained migration.

### Q3. Why Riverpod over Provider, Bloc, or GetX?

Provider (the predecessor) is `BuildContext`-bound, which means reading state from outside the widget tree is awkward. Bloc adds ceremony — events, states, mappers — that a small team would spend more time wiring than benefiting from. GetX bundles routing, dependency injection, and state into one package, which is convenient but bypasses Flutter's standard mental model and complicates onboarding new contributors. Riverpod is type-safe at compile time, supports `select` for fine-grained rebuilds, exposes `ref.read` for one-shot reads anywhere, and has first-class support for async streams (`StreamProvider`) which match Firebase's listener API exactly.

### Q4. Why `go_router` over Navigator 2.0 directly?

Flutter's Navigator 2.0 is a low-level imperative API. `go_router` sits on top and provides URL-driven declarative routing with first-class support for guards, redirects, deep linking, and browser back/forward on the web. The whole app's auth-state-aware redirect logic (`appRouterProvider` in `lib/core/routing/app_router.dart`) fits in a single function instead of being scattered across page-level guards, and the router's `refreshListenable` ties it back to Riverpod cleanly so an auth-state change re-evaluates every active route in one pass.

### Q5. Why Cloudinary instead of Firebase Storage?

Firebase Storage on the Spark plan caps at 5 GB and bills against the same project quota as Firestore, so a few thousand crop photos at typical phone-camera resolutions would have eaten through the free tier quickly. Cloudinary's free tier is 25 GB plus on-the-fly image transformations (auto-quality, format negotiation, responsive sizes), and using their unsigned upload preset means the API key is safe to ship in the client — the upload preset enforces folder, size, and format restrictions server-side. The integration is one file (`lib/data/services/cloudinary_service.dart`) and the URL goes into the same Firestore document that everything else does.

## 18.2 Architecture

### Q6. How does the layered architecture work?

The app has four layers. **Presentation** widgets (under `lib/features/**/presentation/`) hold no business logic and never touch Firebase directly. They read from **Provider-layer** Riverpod providers (`ref.watch(currentUserProvider)`, `ref.watch(farmerCropsProvider)`). Those providers wrap **Repositories** (`AuthRepository`, `CropRepository`, `OrderRepository`, etc., under `lib/data/repositories/`), which are plain Dart classes that take Firebase singletons through their constructor. Repositories are the only layer that talks to **Firebase + Cloudinary**. This isolation means screens look the same on web and Android, repositories can be mocked for tests, and replacing Firebase later would be a contained change.

### Q7. How does role-based routing keep a farmer out of `/admin/*`?

Inside the router's `redirect` function, after the user is confirmed signed in and a profile is loaded, the code checks `me.role` against the matched location. A farmer hitting `/admin/users` is bounced to `/farmer`, a buyer to `/buyer`, and a non-admin trying to load `/admin` is bounced to their role's home. There is also a server-side check — `firestore.rules` for any admin-only collection (`/transactions`, `/config/{configId}`) require `isAdmin()`, so even a farmer who tampers with the URL to render an admin screen sees no data because the queries fail with `permission-denied`.

### Q8. How is auth state propagated through the app?

`authStateProvider` is a `StreamProvider<User?>` wrapping `FirebaseAuth.authStateChanges()`. `currentUserProvider` is a `StreamProvider<UserProfile?>` that switches based on the auth state — when signed in, it subscribes to the user's `/users/{uid}` document; when signed out, it emits null. The router watches both providers, the WebHeader watches `currentUserProvider` to decide what tabs to render, and individual screens read whichever piece they need. Because the loading branch of `currentUserProvider` returns a never-resolving stream rather than emitting null synchronously, the router does not flip back to "no profile" between auth changes, which previously caused a `/complete-profile` bounce on every refresh.

### Q9. Why split web and mobile shells (`WebHeader` vs `BottomNavigationBar`)?

A bottom-nav is the right pattern on phones — it sits inside the thumb zone and matches platform conventions. On a 1920×1080 desktop browser a bottom-nav at the foot of the page is awkward and forces the eye to the bottom; a top-bar with horizontal tabs reads as a "real website". The shell-route in the top-level `ShellRoute` checks `isWebHeaderActive(context)` (true only when `kIsWeb && width >= 900`) and renders either the WebHeader or the bottom-nav-bearing role shell. The same screens render inside either shell because they do not assume the chrome around them.

### Q10. How is the redirect logic prevented from bouncing on every refresh?

A bug in the first version of `currentUserProvider` returned `Stream<UserProfile?>.value(null)` from its loading branch, which made the AsyncValue settle to `data(null)` instantly. The router read that as "user is signed in but their Firestore profile is genuinely missing" and redirected to `/complete-profile` on every page refresh and right after Continue-with-Google. The fix is to return a never-resolving `Stream.fromFuture(Completer().future)` from the loading branch, so the provider stays in `AsyncValue.loading()` until either the user is genuinely signed out or Firestore returns an actual snapshot. The router was also tightened to require `!isLoading && hasValue && value == null` before bouncing.

## 18.3 Domain and pricing

### Q11. How is the "fair price" calculated and why a ±5% band?

`(seed + fertilizer + labor + transport + other) ÷ totalYieldKg` gives `costPerKg`, which is multiplied by `(1 + profitMargin)` (default 20%) to get the fair price. The result is then expanded into a band of `±5%` rounded to whole taka — so an exact computed value of ৳28.50 becomes ৳27 to ৳30. The band is shown rather than a single number because agricultural prices in Bangladesh are quoted as ranges in the bazaar, and giving the farmer a single rigid number invites the conversation "the calculator is wrong, the market is different today" — a small range invites the farmer to think about negotiation room while still having a defensible floor.

### Q12. Why is the platform margin capped at 5%?

The whole problem ShuddhoMullo is built to solve is that the existing middleman layer takes an opaque, often 30–50% cut of what the farmer's crop is worth. If the platform's own margin grew unconstrained the system would become the same problem under a different name. Capping at 5% in `PricingService.kMaxMarginPercent` — both at the slider's `max` and as a clamp inside `buyerPrice` — guarantees that no matter how a future admin changes the value (or what a stale Firestore doc still has), the buyer-facing markup over the farmer's expected price is small and predictable.

### Q13. Why is the fair price hidden from buyers?

The fair price is the farmer's **floor** — it is the number derived from their actual costs and tells them what their crop is worth at the bare minimum. If a buyer can read that number, they have no reason to ever pay the farmer's listed price (which is usually a little above the fair-price band, to leave the farmer some negotiation room). Hiding it preserves the farmer's negotiating position; the buyer instead sees the **listed price** (with platform margin baked in) and the **bazar dor** (market price) for context. The sell-crop screen, the cost form, and the admin listing detail all show the fair-price range — the only screens that hide it are the buyer's marketplace browse, the buyer market summary, and the buyer's order views.

### Q14. How are farmer earnings locked at order time?

The `PurchaseOrder` model carries two prices: `offeredPricePerKg` (what the buyer pays) and `farmerPricePerKg` (what the farmer earns). Both are written by `OrderRepository.create` at the moment the buyer sends the offer; from then on neither field is allowed to change. The order detail screen, the admin's settlement view, and the income history all read these two fields directly. So when an admin later moves the global platform margin from 3% to 5%, only **future** orders against the listing will see the new buyer price; orders that are already pending, accepted, or in transit pay out at exactly the rate they captured at creation.

### Q15. How is the platform fee disbursed to admin and the farmer paid out?

The flow is described in `PricingService` and rendered as the "Buyer pays / Pay farmer / Platform profit" breakdown in `_PriceSummary` on the order detail screen for admin viewers. After payment, the simulated transaction document records that the buyer paid the full `totalAmount` to the platform. Settlement is then a manual admin action in this version of the app — the admin reads the order's `farmerEarnings` and pays the farmer through whichever payment method the farmer registered (bKash, Nagad, or bank). The platform's own `platformProfit` field is the difference and stays with the admin. A future version will run this through a real payment gateway so the platform can hold the funds in escrow until the buyer confirms receipt.

## 18.4 Implementation details

### Q16. How does the locale-aware digit input work?

`lib/core/utils/locale_digit_formatter.dart` defines a `TextInputFormatter` that subscribes to the current locale via `AppLocale.current`. Every keystroke is mapped — `5` becomes `৫` if the locale is Bangla, `৫` becomes `5` if it is English — keeping the displayed text in the active script no matter what keyboard the user is using. On the parsing side, `Bn.parseDouble` runs `Bn.toLatin` first so `double.tryParse` accepts either script. Server-side fields (phone, NID, bank account, market price) always persist in Latin digits via `Bn.toLatin` regardless of input, so admin search stays locale-agnostic. Prefilling controllers (edit-profile, edit-crop, sell-crop) localises stored Latin values to the active locale's script so an existing "5" reads as "৫" in Bangla mode without a save round-trip.

### Q17. How does the support chat use Firestore subcollections?

Each chat is a document at `/supportChats/{uid}` where `uid` is the non-admin user's id, and the messages live in a subcollection `/supportChats/{uid}/messages/{messageId}` with `senderId`, `text`, and `createdAt`. Using the user's uid as the document id means lookups by user are O(1), and the subcollection lets the chat scale to thousands of messages without bloating the parent document. Security rules let the chat owner and any admin read and write; `request.resource.data.senderId == myUid()` on the message-create rule prevents impersonation. The admin's support inbox at `/admin/support` lists every `/supportChats/{uid}` document and shows the latest message preview with an unread indicator.

### Q18. How are stale service workers killed in browsers that visited an older deploy?

The first few web deploys shipped Flutter's default PWA service worker, which began intercepting every request and serving cached files even after we rebuilt without a service worker. The fix is a kill-switch service worker at `web/sw_kill_template.js` whose `install` handler calls `self.skipWaiting()` and whose `activate` handler unregisters itself, calls `caches.delete()` for every Cache Storage entry, and runs `client.navigate(client.url)` on every controlled tab. Browsers check for SW updates on every navigation; the next visit pulls the kill switch as the "new SW", activates it, the activate handler runs, and the tab reloads into a permanently SW-free state. New visitors with no SW history pick up the latest deploy on first request.

### Q19. How are Cloudinary uploads done differently on web vs mobile?

`image_picker` returns an `XFile` on every platform, but `XFile.path` is an OS file path on mobile and a `blob:` URL on web. `CloudinaryFile.fromFile(path, ...)` requires a real OS path and would fail on web. The branch in `cloudinary_service.dart` is `kIsWeb ? CloudinaryFile.fromBytesData(await xfile.readAsBytes(), identifier: xfile.name, folder: folder) : CloudinaryFile.fromFile(xfile.path, folder: folder)`. The web path reads the picked image's bytes into memory and uploads them directly; the mobile path reads from disk to avoid double-buffering. Both use the same unsigned upload preset on Cloudinary which enforces folder, size, and format restrictions server-side.

### Q20. How is Google Sign-In made to work on the deployed origin?

Originally the deployed site failed Continue-with-Google with `Error 400: redirect_uri_mismatch`. The cause was that the `google_sign_in_web` plugin was registering a Google Identity Services client on the page using a `clientId` whose authorized origins included `localhost` but not the deployed origin. Two fixes together resolved this: (a) the `GoogleSignIn` plugin is no longer instantiated on web at all — `_google` is nullable and we go through `FirebaseAuth.signInWithPopup(GoogleAuthProvider())` which routes through Firebase's own auth handler at `https://<project>.firebaseapp.com/__/auth/handler`, (b) the `<meta name="google-signin-client_id">` tag was removed from `web/index.html` so GSI does not auto-init on the page. Firebase's auth handler is automatically registered as an authorized redirect URI when Google sign-in is enabled in the Firebase console.

## 18.5 Security and data

### Q21. What does the Firestore rules layer prevent that client code alone cannot?

A motivated user can send raw HTTPS calls to the Firestore REST API, bypassing the Flutter client and any UI guards we have. Rules are evaluated on the server for every read and write, so they enforce: (a) only an admin can flip `users.{nidVerified, blocked}` or write `/config/platform`, (b) only the buyer or farmer party to an order can read or modify it, (c) the message sender on `/supportChats/{uid}/messages` must equal the authenticated uid, preventing impersonation, (d) ratings can only be created by the rater, once per (order, rater). Without rules, a UI with the verification banner could still be circumvented; with rules, the same writes fail with `permission-denied` regardless of how they are issued.

### Q22. How is the NID verification flow gated for listing and ordering?

The `VerificationRequiredBanner` widget reads `currentUserProvider`, computes `isFullyVerified(me)` (which returns true for admins or `nidVerified == true` non-admins), and renders a warning panel with a "Verify NID" button on every listing/order action screen when the user is not verified. The submit buttons on those screens (`_submit` in add-cost, sell-crop, crop-detail buyer offer) check `isFullyVerified` again before writing, so a user who somehow dismisses the banner still cannot proceed. Server-side, the `/users/{uid}` rule lets the user write only their own non-admin fields, and `/crops` and `/orders` rules implicitly require the `farmerId` or `buyerId` to match a verified user (admins approve via the admin user detail screen, which writes `nidVerified: true` to `/users/{uid}`).

### Q23. How is sensitive data stored and shown across the app?

Identity numbers (NID, phone, bKash, Nagad, bank account) always persist as Latin-digit strings via `Bn.toLatin` regardless of what script the user typed in. This keeps admin search and downstream payment integrations locale-agnostic. The display layer localises numbers to the active locale's script for readability — `Bn.d(...)` converts Latin digits to Bangla in Bangla mode. NID images are uploaded to Cloudinary at `/shuddhomullo/nid/{uid}/{timestamp}` and only the secure URL is stored on the user document; the image itself is private to that URL and the user's profile screen renders it through `cached_network_image`. There is no in-app NID-number masking — admins reviewing the verification need to see the full number against the photo — but on every other screen the NID number is shown only on the user's own profile and on the admin user detail screen.

## 18.6 Future work

### Q24. What would be the next three improvements you'd ship?

First, a **real payment gateway**. The current `FakePaymentService` is a ten-line simulator; the next step is integrating bKash, Nagad, and SSLCommerz with their real callback URLs and a backend reconciliation service so the platform can hold buyer funds in escrow between order acceptance and delivery confirmation. Second, **Cloud Functions** that fan out FCM pushes from `/notifications/{id}` document creates so messages reach the recipient's device even when the app is closed. Third, **automated tests** — there is one example unit test for the locale-aware land-units helper, and the next milestone is widget-level happy-path tests for each role's three or four most important flows so future feature work has a regression net.

### Q25. How would you migrate the simulated payment to a real gateway?

The current contract is `FakePaymentService.simulatePayment({orderId, payerId, payeeId, amount, method})` returning a `PaymentTransaction` after a 3-second delay. A real integration replaces the body of this method with a call to the chosen gateway's hosted-checkout URL and stores the gateway's session id alongside the order. A backend Cloud Function listens for the gateway's success/failure webhook and writes the transaction document with the verified amount and reference. The order's `paid: true` flag is then flipped only after the webhook confirms — the client never marks the order paid based on its own observation of the redirect, because that is forgeable. The settlement flow (admin paying the farmer) would similarly route through the gateway's payout API rather than the manual flow in the demo.

\pagebreak

# 19. Appendix A — package-by-package rationale

| Package | Pin | Reason |
|---|---|---|
| `flutter_riverpod` | ^2.5.1 | Compile-time safe state; first-class async streams; ref.read works outside the widget tree. |
| `go_router` | ^14.6.2 | Declarative URL routing with redirects; works on web and mobile. |
| `firebase_core` | ^3.8.0 | Initialises Firebase at app start; required by every firebase_* package. |
| `firebase_auth` | ^5.3.3 | Email/password + Google OAuth; auth-state stream for the router. |
| `cloud_firestore` | ^5.5.0 | Real-time listeners; document-level security rules; schema-less. |
| `firebase_storage` | ^12.3.6 | Reserved for future server-side file flows; current images go to Cloudinary. |
| `firebase_messaging` | ^15.1.5 | FCM topic subscription on Android. |
| `google_sign_in` | ^6.2.2 | Google OAuth on Android (skipped on web). |
| `cloudinary_public` | ^0.23.1 | Unsigned image upload with server-side enforcement. |
| `cached_network_image` | ^3.4.1 | Memory + disk cache for marketplace tiles. |
| `image_picker` | ^1.1.2 | Cross-platform photo selection; returns `XFile`. |
| `intl` | ^0.20.2 | Number, date, and currency formatting baseline. |
| `google_fonts` | ^6.2.1 | Bangla- and English-friendly type stack (Fraunces + Noto Sans Bengali). |
| `uuid` | ^4.5.1 | Client-side ids where Firestore auto-id is not preferred. |
| `shared_preferences` | ^2.3.3 | Persists locale choice + transient UI flags. |
| `fl_chart` | ^0.70.0 | Pure Dart charting for the admin dashboard. |
| `dio` | ^5.8.0 | APK update download (mobile only). |
| `path_provider` | ^2.1.5 | Filesystem paths for the APK download (mobile only). |
| `open_filex` | ^4.6.0 | Triggers the OS install prompt after APK download. |
| `package_info_plus` | ^8.3.0 | Reads the installed APK's version to compare against the latest release. |
| `url_launcher` | ^6.3.1 | Phone-call launcher in order detail; external URL launches. |

# 20. Appendix B — `lib/` file tree

Top-level directories under `lib/`:

```
lib/
├── app.dart                       — root MaterialApp.router + locale wrapper
├── main.dart                      — entry point, Firebase init, URL strategy
├── firebase_options.dart          — generated by flutterfire configure
├── core/
│   ├── constants/                 — typed string + colour constants
│   ├── l10n/app_locale.dart       — bn / en enum + tr() helper
│   ├── routing/app_router.dart    — go_router config + redirect logic
│   ├── theme/                     — colours, typography, ThemeData
│   ├── utils/                     — bn_numerals, validators, formatters,
│   │                                locale_digit_formatter, etc.
│   └── widgets/                   — AppScaffold, AppDrawer, WebHeader,
│                                    OrganicButton, NotificationBell,
│                                    PickedImage, etc.
├── data/
│   ├── models/                    — Crop, PurchaseOrder, UserProfile,
│   │                                Rating, PaymentTransaction,
│   │                                AppNotification, SupportChat
│   ├── repositories/              — AuthRepository, CropRepository,
│   │                                OrderRepository, RatingRepository,
│   │                                TransactionRepository, UserRepository,
│   │                                PlatformConfigRepository,
│   │                                SupportChatRepository
│   └── services/                  — providers.dart (Riverpod root),
│                                    fair_price_service, pricing_service,
│                                    fake_payment_service, cloudinary_service,
│                                    notification_service
└── features/
    ├── admin/                     — dashboard, users, listings, transactions,
    │                                support inbox + chat
    ├── auth/                      — splash, login, signup, role select,
    │                                complete-profile, forgot, password change,
    │                                edit profile, NID verification
    ├── buyer/                     — dashboard, orders, market, marketplace
    │                                browse, crop detail, profile
    ├── farmer/                    — dashboard, crops, add-crop, edit-crop,
    │                                add-cost, sell-crop, price screen,
    │                                orders, profile, crop history
    ├── marketing/                 — landing screen, welcome screen
    ├── notifications/             — inbox screen + providers
    ├── orders/                    — order detail, rate-order
    ├── payment/                   — payment sheet, payment success
    ├── support/                   — chat screen (buyer + farmer side)
    └── updates/                   — APK update bootstrap (mobile only)
```

# 21. Appendix C — glossary

- **APK** — Android Package Kit; the installable file format for Android.
- **Bazar dor** — "market price" in Bangla; today's reference rate set by the admin per crop.
- **CanvasKit** — Flutter's web rendering engine that uses WebAssembly; the alternative to the HTML renderer.
- **Continue-with-Google** — colloquial name for the Google OAuth sign-in flow; `signInWithPopup` on web, `google_sign_in` on mobile.
- **Cloudinary** — third-party image hosting service with on-the-fly transformations.
- **FCM** — Firebase Cloud Messaging; Google's push-notification service.
- **Firestore** — Firebase's document database with real-time listeners.
- **Gamcha** — traditional Bangladeshi cotton scarf.
- **kIsWeb** — boolean constant from `package:flutter/foundation.dart` that is `true` only when the app is running on the web.
- **NID** — National Identity card of Bangladesh; the identity document farmers and traders submit for verification.
- **OAuth** — open standard for delegated authentication; used here by Google sign-in.
- **PWA** — Progressive Web App; Flutter web's default ships a service worker that makes the site installable, which we explicitly disable.
- **Riverpod** — Flutter state-management library; successor to Provider.
- **Service worker** — JavaScript runs in the browser background; can intercept network requests for offline use.
- **Spark plan** — Firebase's free tier.
- **Unsigned upload preset** — Cloudinary feature that allows client-side uploads without exposing an API secret; server-side rules enforce constraints.
