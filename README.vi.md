# White-Label Store Platform
*Một nền tảng bán lẻ đa tenant, ưu tiên hoạt động offline, xây dựng bằng Flutter, Drift và Supabase.*

**[English](README.md) | [Tiếng Việt](README.vi.md)**

[![CI Quality Gate](https://github.com/huyvubui1609/whitelabel_store/actions/workflows/ci.yml/badge.svg)](https://github.com/huyvubui1609/whitelabel_store/actions/workflows/ci.yml)
[![Tests](https://img.shields.io/badge/Tests-44%2F44%20Passed-success)](test/)
[![Analyze](https://img.shields.io/badge/Analyze-0%20Issues-brightgreen)](AGENTS.md)
[![Database](https://img.shields.io/badge/Database-Drift%20SQLite%20%2B%20Supabase%20Postgres-blue.svg)](docs/architecture/DEEP_DIVE_CONCURRENCY_AND_OFFLINE.md)
[![Concurrency](https://img.shields.io/badge/Concurrency-Ordered%20Row%20Locks-orange.svg)](docs/architecture/DEEP_DIVE_CONCURRENCY_AND_OFFLINE.md)
[![License: PolyForm Noncommercial](https://img.shields.io/badge/License-PolyForm%20Noncommercial-blue.svg)](LICENSE)
[![Platforms](https://img.shields.io/badge/Platforms-Android%20%7C%20iOS%20%7C%20Web%20%7C%20macOS%20%7C%20Windows-lightgrey)](#-ma-trận-nền-tảng--điều-hướng-cross-platform)

---

### [Trải nghiệm trên web](https://huyvubui1609.github.io/whitelabel_store/)
> Liên kết mở ứng dụng trong trình duyệt, gồm giao diện Storefront và bảng điều khiển Thu ngân Desktop POS.

---

## Giới thiệu dự án

**White-Label Store Platform** là một nền tảng bán lẻ đa ngành hàng xây dựng trên **Flutter**, giải quyết bài toán: **Một cơ sở mã nguồn duy nhất (Single Unified Codebase) có thể nhân bản thành hàng trăm ứng dụng thương mại điện tử độc lập** (F&B, Tiệm Bánh, Quán Cà Phê, Chuỗi Thời Trang, Cửa hàng Tiện lợi, v.v.).

Dự án là source-available, phục vụ mục đích học tập, nghiên cứu kiến trúc hệ thống bán lẻ và trình bày kỹ năng kỹ thuật.

---

## Điểm nổi bật kỹ thuật

| Tính Năng Kỹ Thuật | Vấn Đề Thực Tế & Thách Thức | Giải Pháp Kỹ Thuật Được Triển Khai |
| :--- | :--- | :--- |
| **Zero Hardcoded Domain Logic** | Mã nguồn bị phụ thuộc chặt vào một ngành hàng cụ thể (ví dụ: hardcode `BanhScreen`, `CoffeeScreen`). | Toàn bộ nhận diện thương hiệu, mã màu, tiền tệ, logo và catalog vận hành hoàn toàn động từ cấu hình trung tâm `StoreConfig.active`. |
| **Offline-first** | Mạng chập chờn tại quầy thu ngân hoặc hội chợ có thể làm POS ngưng trệ. | Lưu trữ cục bộ bằng **Drift (SQLite Engine)** và chuyển sang Supabase fallback khi có kết nối. |
| **Đồng thời đặt hàng** | Nhiều giao dịch có thể cùng mua sản phẩm cuối cùng và gây race condition. | Stored Procedure Postgres `create_order_with_items` sắp xếp ID sản phẩm tăng dần trước khi gọi `SELECT FOR UPDATE`, giảm tranh chấp khóa dòng. |
| **Mobile Retry Storm Idempotency** | Thiết bị di động rớt mạng giữa chừng, client retry liên tục gây trừ kho 2 lần và trùng đơn. | Cơ chế **Idempotency Key (`x-idempotency-key`)**: Kiểm tra và hoàn trả đúng đơn hàng cũ nếu request retry từ client. |
| **Smart Payments & POS Receipt** | Phải nhập thủ công số tiền chuyển khoản hoặc mua máy in cồng kềnh. | Tự động sinh mã **VietQR Napas 247** chuẩn định dạng ngân hàng kèm mã đơn hàng; định dạng hóa đơn nhiệt chuẩn **ESC/POS (80mm/58mm)**. |
| **Điều hướng theo vai trò và nền tảng** | Chủ quán và khách hàng cần giao diện sử dụng khác nhau. | Desktop mở Admin Dashboard; Mobile và Web mở Customer Storefront. |

---

## Sơ đồ kiến trúc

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

### Mẫu thiết kế được sử dụng

Hệ thống áp dụng Clean Architecture nhẹ và các nguyên tắc sau:

1. **Layered / Clean-Lite Architecture & SOLID Principles:**
   - **Presentation Layer (`screens/`, `widgets/`):** Giao diện thích ứng trên nhiều nền tảng, tách biệt giao diện Khách hàng và Thu ngân POS.
   - **Application / State Layer (`providers/`):** Quản lý trạng thái bằng Riverpod theo nguyên lý **MVI / Uni-directional Data Flow (UDF)**: $\text{Action} \to \text{Notifier} \to \text{Immutable State} \to \text{UI Rebuild}$.
   - **Domain / Contract Layer (`models/`, `services/store_service.dart`):** Định nghĩa thực thể trừu tượng (`Category`, `Product`, `Order`), cam kết **Zero Hardcoded Domain Coupling**.
   - **Data Layer (`database/`, `services/`):** Động cơ dữ liệu kép (Dual-Engine) kết hợp CSDL nhúng và đám mây.
   - **SOLID:** Tách UI, logic và dữ liệu theo Single Responsibility; UI phụ thuộc hợp đồng `StoreService` thay cho một triển khai cụ thể.

2. **Service-Repository Pattern (Mẫu kho lưu trữ dịch vụ):**
   - Mọi thao tác truy xuất dữ liệu đều được đóng gói qua giao diện hợp đồng `StoreService`. Các widget giao diện hoàn toàn độc lập với nguồn dữ liệu (In-Memory, Drift SQLite, hoặc Supabase Cloud).

3. **Offline-First Architecture with Transparent Fallback:**
   - Khi mất kết nối, các truy vấn có thể chuyển sang `DriftStoreService` (SQLite Engine).

4. **Ordered Row-Level Locking & Idempotent Transaction Pattern:**
   - Giao dịch đồng thời dùng Stored Procedure Postgres và sắp xếp ID sản phẩm tăng dần trước khi khóa dòng (`SELECT FOR UPDATE`) để tránh tranh chấp khóa chéo.
   - Cơ chế **Idempotency Key (`x-idempotency-key`)** ngăn chặn lỗi tạo đơn trùng lặp và trừ kho 2 lần khi mạng di động rớt gói giữa chừng.

5. **Metadata-Driven White-Label Engine (Single Source of Truth):**
   - Định hướng toàn bộ nhận diện thương hiệu, mã màu, logo, hotline, đơn vị tiền tệ và thông số VietQR Napas 247 từ cấu hình trung tâm `StoreConfig.active`.

---

## Kiểm soát tải đồng thời

Các giao dịch có thể cùng đặt hàng trong đợt Flash Sale. Stored Procedure khóa các sản phẩm theo cùng thứ tự ID để tránh tranh chấp khóa chéo.

```mermaid
sequenceDiagram
    autonumber
    actor ClientA as Khách A (Mua Item 1, 2)
    actor ClientB as Khách B (Mua Item 2, 1)
    participant RPC as Postgres RPC (create_order_with_items)
    participant DB as Postgres Table: products

    Note over RPC,DB: Thuật toán: Sắp xếp ID sản phẩm tăng dần trước khi khóa dòng
    ClientA->>RPC: Bắt đầu giao dịch A
    ClientB->>RPC: Bắt đầu giao dịch B
    
    RPC->>DB: Khách A khóa Sản phẩm 1 (SELECT FOR UPDATE WHERE id = 1)
    RPC->>DB: Khách B cũng phải yêu cầu khóa Sản phẩm 1 trước -> B phải xếp hàng chờ A!
    Note over ClientB,DB: Các giao dịch khóa dòng theo cùng thứ tự
    
    RPC->>DB: Khách A kiểm tra tồn kho & trừ kho nguyên tử
    RPC-->>ClientA: Đặt hàng thành công!
    
    Note over ClientB,DB: Giải phóng khóa -> Khách B tiếp tục
    RPC->>DB: Khách B kiểm tra tồn kho -> Phát hiện Item 1 đã hết hàng
    RPC-->>ClientB: Trả về lỗi thân thiện: 'Sản phẩm đã hết hàng!'
```

> **Phân tích kỹ thuật:** [docs/architecture/DEEP_DIVE_CONCURRENCY_AND_OFFLINE.md](docs/architecture/DEEP_DIVE_CONCURRENCY_AND_OFFLINE.md)

---

## Các thương hiệu mẫu

Chuyển đổi thương hiệu tức thì chỉ bằng 1 chạm trên thanh AppBar:

| Thương hiệu | Ngành hàng | Bảng màu chủ đạo | Đơn vị tiền tệ | Tài khoản VietQR mẫu |
| :--- | :--- | :--- | :---: | :---: |
| **Sweet Store** | Tiệm Bánh & Tráng Miệng | Vàng mật ong (`#FF8F00`) | `₫` (VND) | MBBank - `SWEET STORE` |
| **Aura Coffee & Tea** | Quán Cà Phê & Trà Đặc Sản | Nâu cà phê gỗ (`#6D4C41`) | `₫` (VND) | Vietcombank - `AURA COFFEE` |
| **Urban Style** | Thời Trang & Phụ Kiện | Xanh Indigo đậm (`#1A237E`) | `$` (USD) | Techcombank - `URBAN STYLE` |

---

## Nền tảng và điều hướng

```mermaid
flowchart TD
    Start["Khởi động main.dart"] --> PlatformCheck{"isDesktopAdmin?"}
    
    PlatformCheck -->|Windows / macOS / Linux| DesktopPath["AdminDashboardScreen<br/>(Dành riêng cho Merchant vận hành POS & Kho)"]
    PlatformCheck -->|Android / iOS / Web| MobilePath["StoreHomeScreen<br/>(Storefront mua sắm cho Khách)"]
    
    MobilePath -.->|Nút Admin trên AppBar| AdminGateway["Chuyển sang Admin Console"]
    DesktopPath -.->|Nút Chuyển Giao Diện| CustomerGateway["Xem thử Storefront"]

    style DesktopPath fill:#0284c7,stroke:#38bdf8,stroke-width:2px,color:#fff
    style MobilePath fill:#7c3aed,stroke:#c084fc,stroke-width:2px,color:#fff
```

---

## Cấu trúc thư mục (`lib/`)

```
lib/
├── config/                  # White-label configurations & Dynamic theme data
│   ├── store_config.dart    # Brand metadata, color palette & VietQR Napas specs
│   └── supabase_config.dart # Supabase client credentials & URL resolver
├── models/                  # Domain entity definitions
│   ├── category.dart        # Dynamic categories
│   ├── product.dart         # Products, variants & inventory tracking
│   └── order.dart           # Orders, cart items & order lifecycle status
├── database/                # Offline-First Drift SQLite Database
│   ├── drift_store_database.dart # Drift tables, schema versioning & DAOs
│   └── drift_store_database.g.dart
├── services/                # Decoupled Data Layer
│   ├── store_service.dart          # Abstract repository contract
│   ├── drift_store_service.dart    # Drift SQLite implementation
│   ├── supabase_store_service.dart # Cloud implementation with auto-fallback
│   └── mock_store_service.dart     # In-memory reactive implementation
├── providers/               # State management (Riverpod & ChangeNotifier)
│   ├── auth_provider.dart   # Merchant authentication & offline login
│   ├── store_provider.dart  # Active catalog & cart mutations
│   └── theme_provider.dart  # Dynamic runtime theming
├── screens/                 # Screen-level views
│   ├── customer/            # Customer discovery, cart, details, VietQR checkout
│   └── admin/               # Desktop/Merchant dashboard, inventory CRUD, POS receipt
├── widgets/                 # Reusable atomic UI components
│   ├── vietqr_card.dart     # VietQR dynamic payment rendering
│   ├── product_card.dart    # Adaptive card with errorBuilder
│   └── empty_state.dart     # Accessible empty state indicator
└── main.dart                # Application bootstrap & capability routing
```

---

## Khởi chạy dự án

Dự án có thể chạy offline và không yêu cầu cấu hình cloud để thử một số luồng cơ bản:

```bash
# 1. Clone repository
git clone https://github.com/huyvubui1609/whitelabel_store.git
cd whitelabel_store

# 2. Cài đặt dependencies
flutter pub get

# 3. Khởi chạy ứng dụng
flutter run -d chrome     # Trải nghiệm Storefront khách hàng trên trình duyệt Web
flutter run -d windows    # Trải nghiệm Bảng điều khiển Thu ngân POS trên Windows Desktop
```

---

## Kiểm soát chất lượng

* **Static Code Analysis:** `flutter analyze`.
* **Test Suite:** Unit test cho logic giỏ hàng, widget test cho màn hình tương tác và test offline fallback.
* **Automated CI/CD:** Toàn bộ PR và commit được kiểm tra tự động qua GitHub Actions và tự động deploy Web Demo lên GitHub Pages.

```bash
# Chạy static analyzer
flutter analyze

# Chạy toàn bộ test suite
flutter test
```

---

## Tài liệu kỹ thuật

* **[Kiến trúc tải đồng thời và offline-first](docs/architecture/DEEP_DIVE_CONCURRENCY_AND_OFFLINE.md)**
* **[Hướng dẫn đóng góp (CONTRIBUTING.md)](CONTRIBUTING.md)**
* **[Sơ đồ UI flows và REST/RPC calls](docs/flows/ui_flows_and_api.html)**
* **[Quy chuẩn AI agent và triết lý ponytail (AGENTS.md)](AGENTS.md)**

---

## Giấy phép

Dự án được phát hành theo giấy phép **[PolyForm Noncommercial License 1.0.0](LICENSE)**:

* **Phi thương mại:** Dùng cho học tập, nghiên cứu và phát triển phi thương mại.

---

*Tác giả / Maintainer: [Vũ Bùi (huyvubui1609)](https://github.com/huyvubui1609)*
