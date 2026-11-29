# Nghiên Cứu Kiến Trúc & Công Nghệ Cho Nền Tảng White-Label Store (Scale-Ready)

> **Mục tiêu:** Xác định ngăn xếp công nghệ (Tech Stack), mô hình kiến trúc (Architecture), và chiến lược vận hành để hệ thống `whitelabel_store` có thể mở rộng từ 1 cửa hàng đơn lẻ lên hàng nghìn thương hiệu (Multi-Tenant) mà không phải viết lại codebase.

---

## 1. Bản Chất Của White-Label & Bài Toán Mở Rộng (The Scaling Challenge)

Trong một hệ thống White-Label bán lẻ, việc scale không chỉ là chịu tải nhiều người dùng (High Concurrency) mà là **mở rộng theo chiều ngang về số lượng thương hiệu (Multi-Brand / Multi-Tenant)**:
1. **Khác biệt về giao diện & thương hiệu:** Mỗi shop có logo, màu sắc, font chữ, banner, thậm chí bố cục khác nhau.
2. **Khác biệt về phân phối (Deployment):**
   - Mô hình **Dedicated App:** Mỗi thương hiệu muốn có 1 app riêng trên Google Play / App Store (ví dụ: "The Coffee House", "Highlands").
   - Mô hình **SaaS Multi-Store:** 1 app duy nhất tải cấu hình động qua subdomain hoặc mã cửa hàng (ví dụ: Shopify Shop App, Base, Haravan).
3. **Khác biệt về thiết bị:** Mobile cho khách hàng, Desktop (Windows/macOS) cho Admin/Thu ngân (POS) cần hoạt động mượt mà, hỗ trợ Offline-First khi mất mạng.

---

## 2. Kiến Trúc Frontend (Flutter Application Architecture)

### 2.1. Kiến Trúc Phân Tầng: Feature-First + Clean Architecture Tinh Gọn
Tránh Clean Architecture quá nhiều lớp boilerplate (Entities vs Models vs DTOs vô nghĩa). Áp dụng **Feature-First kết hợp 3 lớp chuẩn**:

```
lib/
├── core/                        # Nền tảng dùng chung toàn hệ thống
│   ├── config/                  # StoreConfig, Theme tokens, Env
│   ├── network/                 # HTTP client, interceptors
│   ├── storage/                 # Local database (Drift / Hive)
│   └── widgets/                 # Atomic design tokens (Buttons, Cards, Chips)
├── features/                    # Chia theo Domain Feature độc lập
│   ├── catalog/                 # Danh mục & Sản phẩm
│   │   ├── data/                # Data sources, Repository impl
│   │   ├── domain/              # Model, Business rules
│   │   └── presentation/        # Screens, Controllers / Blocs, Widgets
│   ├── cart/                    # Giỏ hàng & Khuyến mãi
│   ├── checkout/                # Đặt hàng & Thanh toán
│   └── admin_management/        # Bảng điều khiển Merchant (Desktop)
└── app.dart                     # Platform routing & Multi-tenant injector
```

### 2.2. Lựa Chọn State Management Khi Scale

| Công nghệ | Đánh giá khi Scale White-Label | Khuyến nghị |
| :--- | :--- | :--- |
| **Flutter BLoC / Cubit** | **Rất mạnh:** Tách biệt tuyệt đối giữa UI và Business Logic. Hỗ trợ luồng Event-driven rất tốt cho luồng đơn hàng, POS và audit log. Dễ viết unit test, phù hợp team lớn từ 5–20 devs. | **Lựa chọn số 1 cho Enterprise** |
| **Riverpod (v2)** | **Rất tốt:** Compile-safe, không phụ thuộc `BuildContext`, xử lý DI (Dependency Injection) và Caching siêu mượt. Code ngắn hơn BLoC. | **Lựa chọn số 1 nếu ưu tiên tốc độ dev** |
| **ChangeNotifier (Hiện tại)** | Đủ tốt cho MVP 1, nhưng khi lên hơn 10 màn hình sẽ dễ gặp vấn đề re-render thừa và khó quản lý side-effects. | Nâng cấp khi bắt đầu làm MVP 2 |

---

## 3. Kiến Trúc Dữ Liệu & Backend Multi-Tenancy

Để phục vụ hàng nghìn cửa hàng với chi phí hạ tầng tối ưu nhất:

### 3.1. Mô Hình Cơ Sở Dữ Liệu: Shared Database, Shared Schema + RLS (Row-Level Security)
Thay vì tạo riêng mỗi shop 1 database (tốn kém và ác mộng khi bảo trì migration):
- Sử dụng **PostgreSQL** với cột `tenant_id` (hoặc `store_id`) trên tất cả các bảng.
- Kích hoạt **Row-Level Security (RLS)** ở tầng cơ sở dữ liệu: Ngăn chặn 100% rò rỉ dữ liệu giữa các cửa hàng, ngay cả khi code backend bị lỗi logic.

```sql
-- Ví dụ: Bảng sản phẩm dùng chung nhưng cách ly tuyệt đối
CREATE TABLE products (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    store_id UUID NOT NULL REFERENCES stores(id),
    name TEXT NOT NULL,
    price NUMERIC(12, 2) NOT NULL,
    category_id UUID REFERENCES categories(id),
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- Bật RLS: Mỗi request chỉ xem/sửa được dữ liệu của store_id tương ứng
ALTER TABLE products ENABLE ROW LEVEL SECURITY;
CREATE POLICY store_isolation_policy ON products
    FOR ALL
    USING (store_id = current_setting('app.current_store_id')::UUID);
```

### 3.2. Lựa Chọn Ngăn Xếp Backend (Backend Stack Recommendation)

#### Phương án A: **Supabase / Firebase (BaaS — Phù hợp Scale giai đoạn 1 đến 3)**
- **Supabase (PostgreSQL Managed):** Cực kỳ phù hợp với Flutter.
  - Có sẵn **PostgreSQL + RLS** chuẩn Multi-tenant.
  - Hỗ trợ **Realtime WebSockets** (Đơn khách đặt lập tức nhảy chuông trên Desktop Admin mà không cần cấu hình Socket server riêng).
  - Tích hợp Auth, Edge Functions (TypeScript), Storage ảnh sản phẩm với CDN toàn cầu.
  - Chi phí cực thấp ở giai đoạn đầu, scale mượt mà tới hàng triệu request/ngày.

#### Phương án B: **Custom Microservices / Modular Monolith (Giai đoạn Enterprise)**
- **Ngôn ngữ:** **Go (Golang)** hoặc **Node.js (NestJS)**.
- **Database:** PostgreSQL + Redis Caching (cache StoreConfig và Product Catalog).
- **Communication:** gRPC cho internal services, REST / GraphQL cho Flutter Client.

---

## 4. Chiến Lược Đóng Gói White-Label & Build Automation (CI/CD)

Khi khách hàng yêu cầu xuất bản app riêng cho từng thương hiệu lên App Store / Google Play:

### 4.1. Flutter Flavors & Asset Overlays
Sử dụng **Flutter Flavors** kết hợp thư mục tài nguyên động:
```
assets/
├── brands/
│   ├── sweetstore/
│   │   ├── config.json          # Tên, hotline, API endpoint, màu sắc
│   │   ├── icon.png             # Logo app
│   │   └── splash.png           # Màn hình chờ
│   ├── auracoffee/
│   │   ├── config.json
│   │   └── icon.png
```

### 4.2. Tự Động Hóa CI/CD (Pipeline Automation)
- **Công cụ:** GitHub Actions / Codemagic kết hợp **Fastlane**.
- **Quy trình:**
  1. File cấu hình thương hiệu (`brand_config.yaml`) khai báo danh sách 10, 50, hay 100 thương hiệu.
  2. Fastlane script tự động:
     - Đổi App ID / Bundle ID (vd: `com.store.sweetstore`, `com.store.auracoffee`).
     - Sinh icon đa độ phân giải (`flutter_launcher_icons`).
     - Đóng gói file `.aab` (Android) và `.ipa` (iOS).
     - Ký số (Signing) và đẩy trực tiếp lên Google Play Console & TestFlight.

---

## 5. Chiến Lược Cho Desktop Admin & POS (Offline-First)

Đối với Desktop (Windows/macOS) của Merchant:
1. **Local Caching & Offline-First:**
   - Sử dụng **Drift (SQLite)** trên Flutter.
   - Khi mất mạng: Thu ngân vẫn tạo đơn, in hóa đơn bình thường. Dữ liệu lưu vào SQLite cục bộ với cờ `sync_status = pending`.
   - Khi có mạng: Hệ thống chạy worker ngầm đồng bộ đơn hàng lên Server theo cơ chế hàng đợi (Sync Queue).
2. **In Hóa Đơn & Phần Cứng Bán Hàng:**
   - Tích hợp các plugin giao tiếp USB / LAN / Bluetooth với máy in nhiệt POS (hỗ trợ lệnh ESC/POS chuẩn).

---

## 6. Lộ Trình Công Nghệ Khuyến Nghị Theo Từng Giai Đoạn

| Giai đoạn | Frontend & State | Backend & Database | Cơ chế White-Label |
| :--- | :--- | :--- | :--- |
| **Giai đoạn 1: MVP 1 (Hiện tại)** | Flutter SDK thuần, `StoreConfig` in-memory, `MockStoreService` | Chưa cần backend (In-memory mock + local RAM) | Preset Switcher trực tiếp trên UI để test mọi kịch bản |
| **Giai đoạn 2: Cloud Sync (MVP 2)** | Flutter + Riverpod / BLoC, Drift (SQLite offline) | Supabase (PostgreSQL + RLS + Realtime websocket) | Remote Config qua API + Dynamic Theme tokens |
| **Giai đoạn 3: Dedicated Production (Multi-App)** | Flutter Feature-First, Dynamic UI Remote Widgets | Backend Go / Node.js + PostgreSQL Cluster + Redis | Fastlane CI/CD Matrix tự động sinh hàng chục app stores |
