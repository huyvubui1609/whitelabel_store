# White-Label Store Platform 🏪

[![Flutter](https://img.shields.io/badge/Flutter-3.11+-02569B?logo=flutter&logoColor=white)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-3.11+-0175C2?logo=dart&logoColor=white)](https://dart.dev)
[![Tests](https://img.shields.io/badge/Tests-12%2F12%20Passed-success)](test/)
[![Analysis](https://img.shields.io/badge/Analyze-0%20Issues-brightgreen)](AGENTS.md)
[![License: PolyForm Noncommercial](https://img.shields.io/badge/License-PolyForm%20Noncommercial-blue.svg)](LICENSE)
[![Platforms](https://img.shields.io/badge/Platforms-Android%20%7C%20iOS%20%7C%20Web%20%7C%20macOS%20%7C%20Windows-lightgrey)](#-ma-trận-nền-tảng--điều-hướng-cross-platform)

**White-Label Store Platform** là giải pháp nền tảng ứng dụng thương mại bán lẻ đa ngành hàng xây dựng trên **Flutter**. Một cơ sở mã nguồn duy nhất (**Single Unified Codebase**) có khả năng tùy biến toàn diện thương hiệu, giao diện, đơn vị tiền tệ và danh mục sản phẩm theo thời gian thực (Tiệm Bánh Kẹo, Quán Cà Phê & Đồ Uống, Shop Thời Trang, v.v.).

---

## 🎯 Điểm nổi bật (Key Highlights)

* **Kiến trúc White-Label độc lập (Zero Domain Coupling):** Toàn bộ nhận diện thương hiệu (Tên cửa hàng, Slogan, Bảng màu chủ đạo Primary/Secondary, Hotline, Đơn vị tiền tệ) được điều khiển linh hoạt qua cấu hình trung tâm `StoreConfig`.
* **Phân luồng Cross-Platform thông minh (Capability Routing):**
  * **Desktop (Windows, macOS, Linux):** Tự động khởi động trực tiếp vào **Admin Console** (Bảng quản trị vận hành kho, duyệt đơn hàng).
  * **Mobile (Android, iOS) & Web:** Tự động mở **Customer Storefront** (Khám phá catalog, lọc danh mục động, giỏ hàng, thanh toán) kèm cổng chuyển nhanh sang Admin.
* **Tầng dịch vụ phân tách (Decoupled Service Layer):** Thiết kế trừu tượng qua `StoreService`, sẵn sàng chuyển đổi từ In-Memory Reactive sang Persistent SQLite/Isar hoặc REST/GraphQL backend.
* **Chuẩn UI/UX Pro Max & Ergonomics:** Toàn bộ nút bấm, thao tác tăng giảm số lượng đạt chuẩn touch target tối thiểu $\ge 44\times 44\text{px}$, tương phản màu sắc đạt chuẩn WCAG AA ($\ge 4.5:1$).
* **Chất lượng kiểm thử toàn diện:** Vượt qua 100% bài kiểm tra `flutter test` (Unit tests cho nghiệp vụ tính tiền & giỏ hàng + Widget tests cho toàn bộ màn hình tương tác), `flutter analyze` đạt **0 errors, 0 warnings**.

---

## 🎨 Các thương hiệu mẫu tích hợp sẵn (Brand Presets)

Ứng dụng tích hợp sẵn 3 preset thương hiệu để chứng minh khả năng chuyển đổi tức thì (Store Switcher) trên thanh AppBar:

| Thương hiệu | Ngành hàng | Bảng màu chủ đạo | Đơn vị tiền tệ |
| :--- | :--- | :--- | :---: |
| 🍰 **Sweet Store** | Tiệm Bánh & Tráng Miệng | Amber / Vàng mật ong (`#FF8F00`) | `₫` (VND) |
| ☕ **Aura Coffee & Tea** | Quán Cà Phê & Trà Đặc Sản | Coffee Brown / Nâu gỗ (`#6D4C41`) | `₫` (VND) |
| 👗 **Urban Style** | Cửa Hàng Thời Trang & Phụ Kiện | Deep Indigo / Xanh chàm (`#1A237E`) | `$` (USD) |

---

## 📱 Tính năng đã hoàn thiện trong MVP 1 (In-Scope Features)

### 1. Luồng Khách hàng (Customer Storefront)
- 🛍️ **Trang chủ (`StoreHomeScreen`):** Brand Header hiển thị slogan/hotline động, thanh cuộn danh mục (`CategoryBar`), danh sách sản phẩm 2 cột (`ProductGrid`) với bộ lọc tức thì.
- 🔍 **Chi tiết sản phẩm (`ProductDetailScreen`):** Hình ảnh lớn, mô tả món, bộ chọn số lượng (1 - 99), nút "Thêm vào giỏ" (hiện SnackBar xác nhận) và nút "Mua ngay" (chuyển thẳng đến giỏ hàng).
- 🛒 **Quản lý giỏ hàng (`CartScreen`):** Danh sách món đã chọn, nút tăng/giảm số lượng đạt chuẩn $44\text{px}$, nút xóa sản phẩm, tính tổng tiền tự động (`cartTotal`), xử lý trạng thái rỗng thân thiện (`EmptyState`).
- 💳 **Thanh toán & Đặt hàng (`CheckoutScreen`):** Form thông tin người nhận kiểm tra định dạng Regex SĐT (`10-11 số`), Email hóa đơn (`RFC Regex`), địa chỉ giao hàng, lựa chọn phương thức thanh toán (COD hoặc Chuyển khoản ngân hàng), tạo đơn hàng và hiển thị popup **Đặt hàng thành công** kèm mã đơn hàng `#id`.

### 2. Luồng Quản trị viên (Merchant / Admin Console)
- 📊 **Tab Tổng quan (Overview):** Thẻ số liệu thống kê sản phẩm trong kho, tổng đơn hàng tiếp nhận, doanh thu tích lũy và thông số White-Label active.
- 📦 **Tab Kho sản phẩm (Catalog Management):** Danh sách sản phẩm, Dialog thêm sản phẩm mới (Tên, Giá, Ảnh, Mô tả, Danh mục) và xóa sản phẩm khỏi kho.
- 📋 **Tab Đơn hàng & Vòng đời đơn (Order Lifecycle):** Danh sách đơn khách vừa đặt xếp theo thời gian mới nhất, xem chi tiết drill-down từng món khách mua và chuyển đổi trạng thái đơn:
  $$\text{Chờ duyệt (Pending)} \longrightarrow \text{Đã xác nhận (Confirmed)} \longrightarrow \text{Đang giao (Shipping)} \longrightarrow \text{Hoàn thành (Completed)}$$

---

## 💻 Ma trận Nền tảng & Điều hướng (Cross-Platform)

```mermaid
flowchart TD
    Start["Khởi động main.dart"] --> PlatformCheck{"isDesktopAdmin?"}
    
    PlatformCheck -->|Windows / macOS / Linux| DesktopPath["AdminDashboardScreen<br/>(Dành riêng cho Merchant vận hành)"]
    PlatformCheck -->|Android / iOS / Web| MobilePath["StoreHomeScreen<br/>(Storefront mua sắm cho Khách)"]
    
    MobilePath -.->|Nút Admin trên AppBar| AdminGateway["Chuyển sang Admin Console"]
    DesktopPath -.->|Nút Chuyển Giao Diện| CustomerGateway["Xem thử Storefront"]

    style DesktopPath fill:#0284c7,stroke:#38bdf8,stroke-width:2px,color:#fff
    style MobilePath fill:#7c3aed,stroke:#c084fc,stroke-width:2px,color:#fff
```

---

## 📁 Cấu trúc thư mục chuẩn (`lib/`)

```
lib/
├── config/                  # Cấu hình thương hiệu & Theme động
│   └── store_config.dart    # Brand metadata, color palette, 3 demo presets
├── models/                  # Domain entity definitions
│   ├── category.dart        # Dynamic categories
│   ├── product.dart         # Products, variants & pricing
│   └── order.dart           # Orders, cart items & order lifecycle status
├── services/                # Tầng truy xuất dữ liệu (Data Layer)
│   ├── store_service.dart   # Abstract repository contract
│   └── mock_store_service.dart # In-memory reactive implementation
├── screens/                 # Giao diện màn hình
│   ├── customer/            # Luồng khách hàng
│   │   ├── store_home_screen.dart     # Khám phá & Lọc sản phẩm
│   │   ├── product_detail_screen.dart # Chi tiết sản phẩm & số lượng
│   │   ├── cart_screen.dart           # Giỏ hàng & tổng tiền
│   │   └── checkout_screen.dart       # Form thanh toán & đặt hàng
│   └── admin/               # Luồng quản trị Merchant
│       └── admin_dashboard_screen.dart# Bảng điều khiển Desktop Admin
├── widgets/                 # Atomic UI components dùng chung
│   ├── product_card.dart    # Thẻ sản phẩm kèm errorBuilder
│   └── empty_state.dart     # Widget hiển thị trạng thái rỗng
└── main.dart                # Bootstrap & Platform Capability Router
```

---

## 🚀 Khởi chạy dự án (Getting Started)

### Yêu cầu môi trường:
* Flutter SDK $\ge 3.11$
* Dart SDK $\ge 3.11.4$
* Trình duyệt Chrome / Edge (nếu chạy Web) hoặc Visual Studio C++ (nếu chạy Windows Desktop).

### Các bước cài đặt:
```bash
# 1. Clone repository
git clone https://github.com/huyvubui1609/whitelabel_store.git
cd whitelabel_store

# 2. Cài đặt dependencies
flutter pub get

# 3. Kiểm tra chất lượng mã nguồn & chạy kiểm thử
flutter analyze
flutter test

# 4. Khởi chạy ứng dụng
flutter run -d chrome     # Trải nghiệm Storefront khách hàng trên Web
flutter run -d windows    # Trải nghiệm Admin Console trực tiếp trên Windows Desktop
```

---

## 📚 Tài liệu kỹ thuật & Sơ đồ tương tác (Documentation)

* 🌐 **[Trực quan hóa UI Flows & API Calls (Interactive HTML)](docs/flows/ui_flows_and_api.html):** Mở trực tiếp trên trình duyệt để tương tác với sơ đồ tuần tự Sequence Diagrams và bảng đối chiếu REST API.
* 📐 **[Đặc tả Kiến trúc Mermaid & Service Contracts](docs/flows/ui_flows_and_api.html):** Tài liệu phân tích sâu về luồng gọi hàm giữa UI và Tầng dịch vụ.
* 📑 **[Nghiên cứu Kiến trúc Mở rộng (Scale Architecture)](docs/architecture/WHITE_LABEL_ARCHITECTURE_RESEARCH.md):** Phân tích kiến trúc White-Label quy mô lớn (Clean Architecture, Multi-tenant, Theming).
* 📋 **[Đặc tả Yêu cầu MVP 1 (MVP1 Requirements)](docs/requirement/MVP1_REQUIREMENTS.md):** Tài liệu đặc tả phạm vi và tiêu chí nghiệm thu DoD.
* 🛡️ **[Quy chuẩn AI Agent & Checklist Chất lượng (AGENTS.md)](AGENTS.md):** Hướng dẫn vận hành và nguyên tắc kỹ thuật (Ponytail, UI-UX Pro Max).

---

## 📜 Giấy phép & Bản quyền (License)

Dự án được phát hành theo giấy phép **[PolyForm Noncommercial License 1.0.0](LICENSE)**:

* ✅ **HOÀN TOÀN MIỄN PHÍ:** Dành cho tất cả các bạn sinh viên, học viên, giảng viên và cộng đồng lập trình viên sử dụng cho mục đích **Học tập, Nghiên cứu, Tham khảo mã nguồn, Làm đồ án tốt nghiệp, Thực hành Flutter**.
* ❌ **NGHIÊM CẤM THƯƠNG MẠI:** Nghiêm cấm mọi hành vi đóng gói, bán lại, phân phối thương mại hoặc sử dụng vào mục đích kinh doanh kiếm lợi nhuận khi chưa có sự đồng ý bằng văn bản của tác giả.

---

*Tác giả / Maintainer: [Vũ Bùi (huyvubui1609)](https://github.com/huyvubui1609)*
