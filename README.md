# Chawa: Design and Development of a Trust-Centered Mobile E-Commerce Application

<p align="center">
  <img src="assets/images/logo.png" alt="Chawa Logo" width="120" />
</p>

<p align="center">
  <strong>A Multi-Role, Trust-Centered Mobile & Web E-Commerce Platform Built with Flutter and Firebase</strong>
</p>

<p align="center">
  <a href="#1-academic-project-information">Academic Info</a> •
  <a href="#5-key-features-and-functionality">Key Features</a> •
  <a href="#6-trust-centered-design-approach">Trust Architecture</a> •
  <a href="#8-system-architecture">System Architecture</a> •
  <a href="#11-setup-and-execution-instructions">Setup & Run</a> •
  <a href="#14-testing-and-implementation-details">Testing</a>
</p>

---

## 1. Academic Project Information

| Attribute | Details |
| :--- | :--- |
| **Project Title** | **Chawa: Design and Development of a Trust-Centered Mobile E-Commerce Application** |
| **Project Type** | Final Year Design Project Report |
| **Degree** | Bachelor of Science in Computer Science and Engineering |
| **Institution** | Daffodil International University |

### Project Authors

1. **Mohini Sultana Mukta**
   - **Student ID:** `201-15-3183`
2. **Md. Zonayed Ahmed**
   - **Student ID:** `222-15-6383`

### Academic Statement

> This project is presented in partial fulfillment of the requirements for the degree of Bachelor of Science in Computer Science and Engineering at Daffodil International University.

---

## 2. Project Overview

**Chawa** (চাওয়া) is a full-stack, cross-platform e-commerce application engineered specifically to address trust deficits in emerging digital marketplaces such as Bangladesh. Rather than allowing unverified listings or opaque fulfillment flows, Chawa integrates **four coordinated role portals** within a single unified codebase:

1. **Customer Portal:** Discovery of verified merchant storefronts, shoppable short-form video reels, bilingual (Bangla & English) search and voice query assistance, conversational AI shopping guidance, single-shop cart protection, real-time order tracking, and post-order digital scratch card rewards.
2. **Seller Portal:** Structured merchant onboarding with National ID (NID) and physical shop verification, catalog and stock management, promotional voucher creation, shoppable video reel publishing, order fulfillment state transitions, and net settlement analytics.
3. **Rider Portal:** Real-time availability toggling, open delivery queue inspection, transactional order claiming, step-by-step pickup and doorstep delivery progression, mandatory Cash-on-Delivery (COD) collection confirmation, and transparent delivery payout tracking.
4. **Admin & Moderation Console:** Multi-stage seller and rider verification workflows (including ground verification status tracking), catalog and video moderation, user account governance, order status override and payment verification, platform analytics, and customer complaint/dispute resolution.

---

## 3. Problem Statement and Motivation

In rapidly growing e-commerce ecosystems, consumers and small businesses face recurring structural challenges:
- **Counterfeit & Unverified Merchants:** Customers frequently encounter fraudulent storefronts with no physical accountability or identity verification.
- **Opaque Fulfillment & Delivery Disputes:** Lack of clear state transitions between seller packaging, rider pickup, and doorstep delivery leads to lost parcels and unverified Cash-on-Delivery collections.
- **Language & Accessibility Barriers:** Many local shoppers prefer searching in Bangla (বাংলা) or using conversational and voice-assisted discovery rather than rigid English keyword filters.
- **Fragmented Role Communication:** Customers, sellers, and delivery riders often lack a contextual, auditable communication channel tied directly to specific orders or shop inquiries.

**Motivation:** Chawa was designed to embed trust directly into the data model, security rules, and user experience—ensuring that merchant verification, inventory reservation, delivery assignment, and dispute escalation follow strict, auditable workflows.

---

## 4. Project Objectives

1. **Establish a Verification-First Merchant Ecosystem:** Require sellers and riders to undergo structured document and identity screening before gaining full operational privileges.
2. **Enforce Deterministic Order & Inventory Lifecycles:** Implement a strict finite-state machine for order progression (`placed` → `accepted` → `packed` → `readyForPickup` → `riderAssigned` → `pickedUp` → `outForDelivery` → `delivered` → `completed`) with atomic stock decrement and cancellation stock restoration.
3. **Deliver an Accessible Bilingual Shopping Experience:** Support both English and Bangla UI localization, bilingual search token expansion, voice search presets, and an AI shopping concierge.
4. **Guarantee Role-Based Security at the Database Layer:** Enforce granular access control and schema validation through Firebase Firestore Security Rules (`firestore.rules`).
5. **Maintain Zero-Cost Academic Reproducibility:** Architect media storage, AI search, and payment flows with graceful local and free-tier fallbacks so evaluators and developers can build, test, and run the entire system without paid cloud subscriptions.

---

## 5. Key Features and Functionality

### 5.1 Customer Experience
- **Verified Mall & Storefront Profiles:** Browse verified shops with trust badges, ratings, follower counts, and product catalogs.
- **Shoppable Short-Form Video Reels:** Watch vertical product showcase reels with instant "Shop Now" product sheets, likes, saves, and shares.
- **Bilingual Search, Voice Search & AI Concierge:**
  - Instant fuzzy search with Bangla-to-English synonym expansion (e.g., `পাঞ্জাবি` ↔ `panjabi`, `শাড়ি` ↔ `saree`, `গ্যাজেট` ↔ `gadgets`) and natural-language budget extraction (e.g., `"under 500"` or `"৫০০ টাকার নিচে"`).
  - Bilingual Voice Search modal supporting live microphone speech recognition with instant preset command fallbacks.
  - Multi-session AI Shopping Assistant powered by Llama 3 (via Groq API) with automatic local catalog search fallback.
- **Interactive Story Highlights & Gamified Rewards:**
  - Circular home-screen story highlights featuring active seller promotions and flash deals.
  - Post-order digital **Scratch Card** widget that unlocks seller or platform coupon codes and saves them for one-tap redemption at checkout.
- **Single-Shop Cart & Multi-Method Checkout:**
  - Enforces single-shop cart consistency to guarantee clean per-shop fulfillment and delivery tracking.
  - Supports Cash on Delivery (COD), Mobile Banking (bKash / Nagad / Rocket transaction verification), and simulated Online Gateway checkout.
  - Dynamic delivery fee calculation (standard Dhaka vs. outside Dhaka, plus free delivery on orders $\ge$ ৳1,500).

### 5.2 Seller Portal
- **KYC & Storefront Verification Dossier:** Submit shop details, physical address, and NID front/back imagery with live application status tracking (`submitted`, `underReview`, `moreInfoRequired`, `groundVerificationScheduled`, `approved`, `rejected`).
- **Product, Discount & Inventory Management:** Create and publish products with automatic search token generation, discount pricing, low-stock alerts, and attached product showcase videos.
- **Seller Vouchers & Scratch Rewards:** Publish shop coupon codes that dynamically appear in customer Story Highlights and post-order Scratch Cards.
- **Order Fulfillment & Financial Ledger:** Accept or reject incoming orders, advance packaging states, dispatch delivery requests to riders, and track net earnings after the 5% platform commission.

### 5.3 Rider Portal
- **Online/Offline Availability & Queue Discovery:** Toggle active duty status and inspect open delivery requests with pickup and drop-off details.
- **Concurrency-Safe Order Claiming:** Claim available deliveries via atomic Firestore transactions that prevent double-assignment race conditions.
- **Active Delivery & COD Confirmation:** Step-by-step status progression (`pickedUp` → `outForDelivery` → `delivered`) with mandatory cash-collection confirmation for COD and unpaid orders, plus direct customer/shop chat and GPS map deep links.

### 5.4 Admin & Moderation Console
- **Seller & Rider Verification Desk:** Review pending merchant and rider dossiers, schedule or record ground verification reports, request additional information, or approve/reject applications with immutable audit logging.
- **Entity & Content Governance:** Monitor customers, sellers, and riders; send official warnings; suspend or restore accounts (automatically syncing seller shop visibility); moderate products, categories, and video reels.
- **Order Override & Help Desk:** Verify mobile banking payments, perform administrative order status overrides or force-cancellations (with automatic stock restoration), and resolve customer complaints and order disputes.

---

## 6. Trust-Centered Design Approach

Chawa operationalizes trust through six technical mechanisms implemented directly in the codebase:

| Trust Pillar | Technical Implementation |
| :--- | :--- |
| **1. Verified Identity & Phone Aliasing** | Bangladeshi phone numbers are normalized to E.164 (`+880...`) via `PhoneUtils` and mapped to deterministic SHA-256 login aliases (`HashUtils`), preventing duplicate phone registrations while protecting raw phone identifiers. |
| **2. Multi-Stage Merchant Verification** | Sellers cannot publish public products until their `sellerApplications/{uid}` and `shops/{uid}` documents transition to `approved` via Admin review (`SellerRepository.reviewApplication`). |
| **3. Atomic Stock & Order Transactions** | `OrderRepository.placeOrder` executes a multi-phase Firestore transaction that verifies active product status and available stock before decrementing `stockQuantity` and creating the order. |
| **4. Concurrency-Safe Rider Claiming** | `OrderRepository.assignRiderToOrder` atomically locks both the order and delivery request documents inside a transaction, ensuring two riders cannot claim the same parcel simultaneously. |
| **5. Doorstep Payment Integrity** | `ActiveDeliveryScreen` requires explicit rider confirmation of cash collection whenever an order is COD or has an `unpaid` online payment status before allowing completion. |
| **6. Immutable Administrative Audit Trail** | High-impact administrative actions (seller approvals, user suspensions, video moderation, force cancellations) write structured records to the append-only `auditLogs` collection. |

---

## 7. Technology Stack

| Layer | Technology / Package | Purpose |
| :--- | :--- | :--- |
| **Frontend Framework** | Flutter (Dart SDK `^3.10.0`) | Cross-platform mobile (Android/iOS) and Web application UI |
| **State Management** | `flutter_riverpod` | Reactive dependency injection, stream providers, and state notifiers |
| **Navigation & Guards** | `go_router` | Declarative routing, deep linking, and role/status route guards |
| **Backend & Database** | Firebase Authentication & Cloud Firestore | Real-time NoSQL document database, authentication, and RBAC security rules |
| **Media & Storage** | Supabase Storage REST API + Base64 Fallback (`image`) | Zero-cost public CDN uploads for product images/reels with offline-safe Data URI compression |
| **AI & Search** | Groq API (`llama-3.3-70b-versatile`) + `SearchRepository` | Conversational shopping assistant with deterministic local bilingual catalog fallback |
| **UI & Visualization** | `fl_chart`, `scratcher`, `flutter_staggered_animations`, `cached_network_image` | Financial charts, interactive post-order scratch cards, and responsive layouts |
| **Edge API (Optional)** | Cloudflare Workers (`workers/chawa-api` with Hono & TypeScript) | Optional edge endpoints for signed media and webhook utilities |
| **Testing & QA** | `flutter_test`, `fake_cloud_firestore`, `mockito` | Automated unit, repository, state-machine, and widget test suites |

---

## 8. System Architecture

The application follows a **layered feature-first + repository architecture**:

```mermaid
flowchart TD
    subgraph Presentation["Presentation Layer (lib/features & lib/core/widgets)"]
        AuthUI["Auth & Onboarding Screens"]
        CustomerUI["Customer Shell & Screens"]
        SellerUI["Seller Shell & Screens"]
        RiderUI["Rider Shell & Screens"]
        AdminUI["Admin Shell & Console"]
        ChatUI["Contextual Chat & Notifications"]
    end

    subgraph Routing["Navigation & Access Guards (lib/app)"]
        Router["GoRouter + Role & Verification Redirect Guards"]
        Theme["Dynamic Accent Theme & Localization (EN / BN)"]
    end

    subgraph DomainData["Domain & Data Layer (lib/data & lib/core/services)"]
        Providers["Riverpod StateNotifiers & StreamProviders"]
        Repos["Repositories (Auth, Order, Product, Seller, Rider, Shop, Video, Wallet, Chat, Promotion, Search)"]
        Services["Core Services (AiSearchService, MediaService, SupabaseStorageService, VoiceSearchService, MockPaymentGatewayService)"]
    end

    subgraph Backend["Cloud & Persistence Layer"]
        FirebaseAuth["Firebase Authentication"]
        Firestore["Cloud Firestore + firestore.rules + Composite Indexes"]
        MediaCDN["Supabase Storage CDN / Compressed Data URI Fallback"]
        GroqLLM["Groq Llama 3 API / Local Bilingual Search Fallback"]
    end

    Presentation --> Routing
    Presentation --> Providers
    Providers --> Repos
    Providers --> Services
    Repos --> FirebaseAuth
    Repos --> Firestore
    Services --> MediaCDN
    Services --> GroqLLM
```

---

## 9. Application Demonstrations

- **Live Web Deployment:** [https://chawa-1.web.app](https://chawa-1.web.app)
- **Cross-Platform Targets:** Android (`.apk`), Web (PWA / Desktop & Mobile responsive viewports), and iOS/Windows/Linux/macOS scaffolding.

---

## 10. Project Directory Structure

```text
chawa/
├── android/                        # Android native project configuration & Gradle scripts
├── Apk_Icons/                      # Application launcher icon source assets
│   └── apk_icon.png
├── assets/                         # Static application assets (branding, images, onboarding)
│   └── images/
│       └── logo.png
├── docs/                           # Technical & architectural documentation
│   ├── architecture.md
│   ├── design_system.md
│   ├── firestore_schema.md
│   ├── requirements_traceability.md
│   ├── screen_checklist.md
│   ├── security_rules.md
│   ├── security_rules_matrix.md
│   ├── setup_free_services.md
│   ├── state_machines.md
│   ├── state_management.md
│   └── testing_strategy.md
├── ios/                            # iOS native runner scaffolding
├── lib/                            # Main Dart/Flutter application source code
│   ├── app/                        # GoRouter configuration, route names, themes, localization
│   ├── core/                       # Constants, services (media, voice, payment, sound), shared widgets
│   ├── data/                       # Models, enums, repositories, and AI search service
│   ├── features/                   # Role-segregated UI modules
│   │   ├── admin/                  # Admin dashboard, verifications, moderation, analytics, help desk
│   │   ├── auth/                   # Splash, onboarding, welcome, login, role registration screens
│   │   ├── chat/                   # Contextual order/shop chat list, threads, and sticker picker
│   │   ├── customer/               # Home, reels, search, AI assistant, cart, checkout, order tracking
│   │   ├── notifications/          # In-app notification center
│   │   ├── rider/                  # Rider dashboard, available queue, active delivery, earnings
│   │   └── seller/                 # Seller verification, dashboard, products, inventory, orders, promos
│   ├── l10n/                       # Localization ARB files & generated translations (English & Bangla)
│   ├── firebase_options.dart       # FlutterFire platform configuration
│   └── main.dart                   # Application entry point & global error boundary
├── test/                           # Automated unit, repository, security rule, and widget tests
├── tools/                          # Administrative & schema auditing utilities
│   └── firebase_audit/
├── web/                            # Web platform entry point, manifest, and icons
├── workers/                        # Optional Cloudflare Worker edge service (TypeScript / Hono)
│   └── chawa-api/
├── .env.example                    # Safe environment variable template with placeholders
├── .gitignore                      # Git exclusion rules for build artifacts and secrets
├── analysis_options.yaml           # Dart analyzer and lint rules
├── CONTRIBUTING.md                 # Contribution and verification guidelines
├── deploy_all.ps1                  # Automated test, build, and deployment pipeline script
├── firebase.json                   # Firebase CLI configuration (Firestore & Hosting)
├── firestore.indexes.json          # Cloud Firestore composite index definitions
├── firestore.rules                 # Cloud Firestore declarative security rules
├── l10n.yaml                       # Flutter localization generator configuration
├── pubspec.yaml                    # Dart/Flutter package dependencies and asset declarations
├── run_all_tests.ps1               # 14-subsystem automated verification test runner
└── SECURITY.md                     # Security policy and credential governance
```

---

## 11. Installation Requirements

- **Flutter SDK:** `>= 3.27.0` (Dart SDK `^3.10.0`)
- **Git:** `>= 2.40`
- **IDE (Recommended):** Visual Studio Code or Android Studio with Flutter & Dart extensions
- **Optional Tools (for cloud deployment):**
  - Firebase CLI (`npm install -g firebase-tools`)
  - Android SDK / Android Studio (for building Android `.apk` binaries)
  - Node.js `>= 20.x` (only if working with `workers/chawa-api` or `tools/firebase_audit`)

---

## 12. Environment Configuration

Chawa is designed to run out-of-the-box without requiring private API keys—all external integrations automatically degrade gracefully to built-in local fallbacks when keys are omitted.

To enable optional live cloud integrations (such as live Groq Llama 3 responses or custom Supabase Storage buckets):

1. Copy the template file:
   ```bash
   cp .env.example .env
   ```
2. Edit `.env` locally (never committed to Git) with your own keys:
   ```dotenv
   GROQ_API_KEY=your_groq_api_key_here
   SUPABASE_URL=https://your-project-ref.supabase.co
   SUPABASE_ANON_KEY=your_supabase_public_anon_key_here
   ```
3. Or pass them directly at runtime/build time via `--dart-define`:
   ```bash
   flutter run -d chrome --dart-define=CHAWA_GROQ_API_KEY=your_groq_api_key_here
   ```

---

## 13. Setup and Execution Instructions

### 13.1 Clone the Repository
```bash
git clone https://github.com/Mohini3183/chawa.git
cd chawa
```

### 13.2 Install Dependencies
```bash
flutter pub get
```

### 13.3 Run the Application
- **Run on Web (Chrome / Edge):**
  ```bash
  flutter run -d chrome
  ```
- **Run on Connected Android Device or Emulator:**
  ```bash
  flutter run
  ```

### 13.4 Build Release Artifacts
- **Web Release Bundle:**
  ```bash
  flutter build web --release
  ```
- **Android Release APK:**
  ```bash
  flutter build apk --release
  ```

---

## 14. Testing and Implementation Details

Chawa includes a comprehensive **14-subsystem automated test pipeline** (`run_all_tests.ps1`) covering unit models, repositories, Firestore security rule invariants, financial calculations, bilingual search scoring, and widget resilience.

### Run Static Analysis
```bash
flutter analyze
```

### Run All Unit & Widget Tests
```bash
flutter test
```

### Run the 14-Subsystem Verification Pipeline (PowerShell)
```powershell
.\run_all_tests.ps1
```

#### Subsystems Verified by `run_all_tests.ps1`:
1. **Auth & Identity Subsystem** (`test/data/repositories/auth_repository_test.dart`)
2. **Product Catalog & Search Tokens** (`test/data/repositories/product_repository_test.dart`, `test/data/models/product_model_test.dart`)
3. **Wallets & Financial Ledger** (`test/data/repositories/wallet_repository_test.dart`)
4. **Wishlist & Shop Follows** (`test/data/repositories/wishlist_repository_test.dart`)
5. **Role-to-Role Chat & Shop Inquiries** (`test/data/repositories/chat_repository_test.dart`)
6. **Rider Logistics & COD Confirmation** (`test/data/repositories/rider_repository_test.dart`, `test/data/repositories/order_repository_test.dart`, `test/data/repositories/storage_and_reporting_test.dart`)
7. **Complaints & Support Ticket Lifecycle** (`test/data/repositories/complaint_repository_test.dart`)
8. **Promotions & Role Filtering Engine** (`test/data/repositories/promotion_repository_test.dart`)
9. **Checkout & Delivery Fee Calculation Invariants** (`test/features/customer/checkout_calculation_test.dart`, `test/features/customer/providers/cart_providers_test.dart`)
10. **Groq AI Search & Multi-Session Persistence** (`test/data/services/ai_search_service_test.dart`, `test/data/models/ai_chat_message_test.dart`)
11. **Security Rules & Strict State Transitions** (`test/firestore_rules_test.dart`)
12. **Pre-Defense End-to-End Order Lifecycle** (`test/pre_defense_walkthrough_test.dart`)
13. **UI Categories, Rating Aggregation & Routing** (`test/category_icons_and_reviews_test.dart`, `test/app/route_names_test.dart`)
14. **Theme Gradients, Ambient Backgrounds & Screen Resilience** (`test/features/customer/product_details_screen_test.dart`, `test/features/auth/onboarding_screen_test.dart`, `test/features/customer/client_features_test.dart`)

---

## 15. Known Limitations

1. **Simulated Online Payment Gateway:** Because live merchant payment aggregator credentials (such as SSLCommerz or Stripe) require commercial business registration, online gateway payments use `MockPaymentGatewayService`, which records transactions with `paymentProvider: 'mock'` and `paymentStatus: 'mockPaid'` / `'mockFailed'` for auditable testing.
2. **Phone-to-Email Alias Authentication:** To operate on the zero-cost Firebase Spark plan without paid SMS OTP billing, phone-based login normalizes Bangladeshi phone numbers (`+880...`) and maps them to deterministic `<sha256>@users.chawa.invalid` Firebase Auth credentials via the `loginAliases` collection.
3. **Client-Side Notification Dispatch:** Without a continuously billed backend push server, in-app notifications are persisted directly to `users/{uid}/notifications` in Cloud Firestore and streamed live to connected clients.

---

## 16. Future Improvements

- **Commercial Payment Gateway Integration:** Replace `MockPaymentGatewayService` with a production SSLCommerz / bKash Merchant API implementation behind the existing `PaymentGatewayService` interface.
- **Automated SMS OTP Verification:** Integrate a local Bangladeshi SMS gateway or Firebase Blaze Phone Auth for hardware SIM ownership verification during registration.
- **Live Rider GPS Telemetry:** Expand the active delivery map view with real-time WebSocket / Firestore GeoPoint location streaming from the rider's device.
- **Server-Side Vector Embeddings for Catalog Search:** Augment the bilingual keyword and Groq LLM search pipeline with vector embeddings for large-scale catalog retrieval.

---

## 17. Academic Project Acknowledgment

We express our sincere gratitude to the faculty members and project evaluators of the **Department of Computer Science and Engineering** at **Daffodil International University** for their academic guidance, constructive feedback, and evaluation of this Final Year Design Project.

---

<p align="center">
  <strong>Chawa: Design and Development of a Trust-Centered Mobile E-Commerce Application</strong><br/>
  Developed by <strong>Mohini Sultana Mukta (201-15-3183)</strong> &amp; <strong>Md. Zonayed Ahmed (222-15-6383)</strong><br/>
  Department of Computer Science and Engineering • Daffodil International University
</p>
