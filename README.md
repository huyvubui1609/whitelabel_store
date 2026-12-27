# White-Label Store Platform
*An offline-first, multi-tenant retail and POS platform built with Flutter, Drift, and Supabase.*

**[English](README.md) | [Tiếng Việt](README.vi.md)**

[![CI Quality Gate](https://github.com/huyvubui1609/whitelabel_store/actions/workflows/ci.yml/badge.svg)](https://github.com/huyvubui1609/whitelabel_store/actions/workflows/ci.yml)
[![Tests](https://img.shields.io/badge/Tests-44%2F44%20Passed-success)](test/)
[![Analyze](https://img.shields.io/badge/Analyze-0%20Issues-brightgreen)](AGENTS.md)
[![Database](https://img.shields.io/badge/Database-Drift%20SQLite%20%2B%20Supabase%20Postgres-blue.svg)](docs/architecture/DEEP_DIVE_CONCURRENCY_AND_OFFLINE.md)
[![Concurrency](https://img.shields.io/badge/Concurrency-Ordered%20Row%20Locks-orange.svg)](docs/architecture/DEEP_DIVE_CONCURRENCY_AND_OFFLINE.md)
[![License: PolyForm Noncommercial](https://img.shields.io/badge/License-PolyForm%20Noncommercial-blue.svg)](LICENSE)
[![Platforms](https://img.shields.io/badge/Platforms-Android%20%7C%20iOS%20%7C%20Web%20%7C%20macOS%20%7C%20Windows-lightgrey)](#-cross-platform-matrix--navigation)

---

### [Launch Live Web Demo](https://huyvubui1609.github.io/whitelabel_store/)
> Open the interactive app in your browser, featuring customer storefronts and merchant desktop POS consoles.
> 📦 **Release Builds:** Download prebuilt binaries for [Android (.apk)](https://github.com/huyvubui1609/whitelabel_store/releases/download/v1.0.5/whitelabel-store-android.apk) and [Windows (.zip)](https://github.com/huyvubui1609/whitelabel_store/releases/download/v1.0.5/whitelabel-store-windows-x64.zip) from the [Releases](https://github.com/huyvubui1609/whitelabel_store/releases) tab.

---

## Preview

<table>
  <tr>
    <td width="35%" align="center">
      <img src="docs/screenshots/whitelabel_mobile.png" alt="Mobile Customer Storefront" width="280"><br>
      <b>Mobile Storefront (Bakery Preset)</b>
    </td>
    <td width="65%" align="center">
      <img src="docs/screenshots/whitelabel_desktop.png" alt="Desktop Storefront & POS Interface" width="560"><br>
      <b>Desktop Storefront & Multi-Preset Console</b>
    </td>
  </tr>
</table>

---

## Project Overview

**White-Label Store Platform** is a multi-tenant retail and point-of-sale platform built on **Flutter**, addressing a core enterprise challenge: **A single unified codebase that dynamically clones into hundreds of independent retail applications** (F&B, Bakeries, Specialty Coffee, Fashion Boutiques, Convenience Stores).

The repository is source-available for architecture study, system design demonstration, and technical reference.

---

## Technical Highlights

| Technical Area | Real-World Challenge | Engineering Solution Implemented |
| :--- | :--- | :--- |
| **Zero Hardcoded Domain Coupling** | Source code tightly coupled to a single niche (e.g., hardcoded `BakeryScreen`, `CoffeeScreen`). | Dynamic visual identity, color tokens, currency, branding, and catalog configuration driven centrally by `StoreConfig.active`. |
| **Offline-First Resilience** | Unstable network connectivity at checkout counters or outdoor pop-up events halting POS operations. | Local persistence via **Drift (SQLite Engine)** with seamless fallback and background synchronization to Supabase Cloud. |
| **Concurrent Checkout Contention** | Multiple simultaneous transactions attempting to purchase scarce inventory during flash sales. | PostgreSQL Stored Procedure `create_order_with_items` enforcing strictly ascending Product ID ordering prior to acquiring `SELECT FOR UPDATE` row locks, eliminating deadlocks. |
| **Mobile Retry Storm Idempotency** | Packet drop on spotty mobile networks leading to client retries, duplicate charges, and double inventory deduction. | **Idempotency Key (`x-idempotency-key`)**: Caches and replays previous orders without re-executing inventory decrements. |
| **Smart Payments & POS Receipts** | Manual bank transfer entry or dependency on bulky proprietary POS hardware. | Automated **VietQR Napas 247** dynamic payment payload generation with embedded order IDs; thermal receipt formatting compliant with **ESC/POS (80mm/58mm)** standards. |
| **Role & Platform Routing** | Cashiers and retail customers require distinct navigation hierarchies. | Desktop platforms (Windows/macOS) launch directly into Admin POS; Mobile and Web clients load the Customer Storefront with an admin gateway. |

---

## Architecture Diagram

```mermaid
flowchart TD
    subgraph Presentation ["Presentation Layer (Flutter Multiplatform)"]
        Storefront["Customer Storefront<br/>(Catalog, Filters, Cart, VietQR Checkout)"]
        AdminPOS["Merchant Admin POS<br/>(Inventory CRUD, Order Lifecycle, Thermal Receipt)"]
    end

    subgraph StateAndContracts ["State Management & Abstraction"]
        StoreConfig["StoreConfig.active<br/>(Theme, Colors, Currency, Brand Presets)"]
        StoreServiceContract["Abstract StoreService Contract"]
    end

    subgraph DataLayer ["Data & Sync Engine"]
        DriftService["DriftStoreService<br/>(Local SQLite Engine / Offline Cache)"]
        SupabaseService["SupabaseStoreService<br/>(PostgreSQL + Row-Level Security)"]
    end

    subgraph BackendEngine ["Supabase Cloud & Concurrency Engine"]
        PostgresRPC["RPC create_order_with_items<br/>(Ordered Row Locks + Atomic Decrement)"]
        RLS["Multi-Tenant RLS Policies<br/>(Tenant Isolation & Role Guard)"]
        Realtime["Postgres Realtime Channels<br/>(Instant Stock Updates)"]
    end

    Presentation --> StateAndContracts
    StateAndContracts --> StoreServiceContract
    StoreServiceContract -->|Offline / Fallback| DriftService
    StoreServiceContract -->|Online Cloud Mode| SupabaseService
    SupabaseService --> PostgresRPC
    SupabaseService --> RLS
    SupabaseService --> Realtime

    style Storefront fill:#7c3aed,stroke:#c084fc,stroke-width:2px,color:#fff
    style AdminPOS fill:#0284c7,stroke:#38bdf8,stroke-width:2px,color:#fff
    style PostgresRPC fill:#ea580c,stroke:#fb923c,stroke-width:2px,color:#fff
    style DriftService fill:#16a34a,stroke:#4ade80,stroke-width:2px,color:#fff
```

---

## Concurrency Control & Deadlock Prevention

Concurrent transactions during high-volume sales are serialized using deterministic row locking:

```mermaid
sequenceDiagram
    autonumber
    actor ClientA as Client A (Items 1, 2)
    actor ClientB as Client B (Items 2, 1)
    participant RPC as Postgres RPC (create_order_with_items)
    participant DB as Postgres Table: products

    Note over RPC,DB: Algorithm: Sort item IDs ascending prior to acquiring row locks
    ClientA->>RPC: Begin Transaction A
    ClientB->>RPC: Begin Transaction B
    
    RPC->>DB: Client A locks Product 1 (SELECT FOR UPDATE WHERE id = 1)
    RPC->>DB: Client B must also request Product 1 lock first -> Client B waits for A
    Note over ClientB,DB: All transactions acquire row locks in deterministic ascending order
    
    RPC->>DB: Client A validates stock & decrements atomically
    RPC-->>ClientA: Order #A Placed Successfully!
    
    Note over ClientB,DB: Lock released -> Client B acquires lock on Product 1
    RPC->>DB: Client B checks stock -> Product 1 Sold Out
    RPC-->>ClientB: Safe business rejection: 'Item out of stock!'
```

> **Deep-Dive Engineering Document:** See [`docs/architecture/DEEP_DIVE_CONCURRENCY_AND_OFFLINE.md`](docs/architecture/DEEP_DIVE_CONCURRENCY_AND_OFFLINE.md) for full SQL stored procedures and isolation benchmarks.

---

## Brand Presets

Switch brand presets instantly with a single tap from the AppBar:

| Preset Brand | Industry | Palette | Currency | VietQR Account Sample |
| :--- | :--- | :--- | :---: | :---: |
| **Sweet Store** | Artisan Bakery & Patisserie | Honey Amber (`#FF8F00`) | `₫` (VND) | MBBank - `SWEET STORE` |
| **Aura Coffee & Tea** | Specialty Coffee Roasters | Warm Coffee Timber (`#6D4C41`) | `₫` (VND) | Vietcombank - `AURA COFFEE` |
| **Urban Style** | Apparel & Accessories | Deep Indigo (`#1A237E`) | `$` (USD) | Techcombank - `URBAN STYLE` |

---

## Cross-Platform Matrix & Navigation

```mermaid
flowchart TD
    Start["Launch main.dart"] --> PlatformCheck{"isDesktopAdmin?"}
    
    PlatformCheck -->|Windows / macOS / Linux| DesktopPath["AdminDashboardScreen<br/>(Dedicated Merchant POS & Inventory Console)"]
    PlatformCheck -->|Android / iOS / Web| MobilePath["StoreHomeScreen<br/>(Customer E-Commerce Storefront)"]
    
    MobilePath -.->|Admin button on AppBar| AdminGateway["Switch to Admin Console"]
    DesktopPath -.->|Preview button| CustomerGateway["Preview Customer Storefront"]

    style DesktopPath fill:#0284c7,stroke:#38bdf8,stroke-width:2px,color:#fff
    style MobilePath fill:#7c3aed,stroke:#c084fc,stroke-width:2px,color:#fff
```

---

## Project Structure

```text
lib/
├── config/                     # Multi-brand presets (StoreConfig) & Supabase keys
├── database/                   # Drift (SQLite) tables, DAOs & platform connectors (native, web)
├── models/                     # Core domain entities: Category, Product, Order
├── providers/                  # Riverpod state notifiers: Catalog, Cart, Auth, Config
├── screens/
│   ├── admin/                  # Merchant Admin POS, login & inventory management
│   └── customer/               # Storefront catalog, product details, cart, checkout
├── services/                   # Abstract StoreService contract, Drift & Supabase impls
└── widgets/                    # VietQR Napas card, ESC/POS receipt dialog, product cards
```

---

## Running Locally

```bash
# Clone the repository
git clone https://github.com/huyvubui1609/whitelabel_store.git
cd whitelabel_store

# Fetch dependencies & generate Drift code
flutter pub get
dart run build_runner build -d

# Run on Chrome (Web Storefront)
flutter run -d chrome

# Run on Windows / macOS (Desktop POS Console)
flutter run -d windows # or macos

# Run unit and widget test suite
flutter test
```

---

## License

Source-available under the [PolyForm Noncommercial 1.0.0](LICENSE) license.
