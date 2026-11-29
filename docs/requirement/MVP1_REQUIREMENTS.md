# White-Label Store Platform — Đặc Tả Yêu Cầu MVP 1 (Requirements)

> **Tài liệu đặc tả yêu cầu chức năng, phi chức năng và phạm vi triển khai cho giai đoạn MVP 1 của dự án `whitelabel_store`.**

---

## 1. Tổng Quan Dự Án & Tầm Nhìn White-Label

`whitelabel_store` là nền tảng thương mại bán lẻ đa ngành hàng xây dựng trên Flutter, hoạt động theo mô hình **White-Label**. Một codebase duy nhất có khả năng biến đổi linh hoạt thành ứng dụng bán hàng độc lập cho các ngành hàng khác nhau (Tiệm Bánh Kẹo, Quán Cà Phê & Trà, Shop Thời Trang, Tạp Hóa, Điện Máy, v.v.).

### 1.1. Nguyên tắc cốt lõi (Core Principles)
1. **Zero Hardcoded Domain Logic:** Không ràng buộc tên màn hình, model hay logic vào một ngành hàng cụ thể. Tất cả danh mục, phân loại và bộ lọc đều vận hành động qua các thực thể `Category` và `Product`.
2. **Single Source of Truth (`StoreConfig`):** Toàn bộ nhận diện thương hiệu (Tên, Slogan, Đơn vị tiền tệ, Hotline, Địa chỉ, Bảng màu Primary/Secondary) được tập trung tại `StoreConfig`.
3. **Phân tách Persona:** Tách bạch luồng trải nghiệm người dùng cuối (Customer Flow) và luồng nghiệp vụ của chủ cửa hàng (Merchant/Admin Flow).

---

## 2. Ma Trận Nền Tảng & Điều Hướng (Platform Matrix)

| Nền tảng | Đối tượng mục tiêu | Trải nghiệm & Quyền hạn |
| :--- | :--- | :--- |
| **macOS / Windows** | Chủ cửa hàng (Merchant / Admin) | **Admin Console Độc Quyền:** Khởi động trực tiếp vào Bảng quản trị desktop, quản lý kho hàng, xử lý đơn hàng và cấu hình shop. |
| **Android / iOS** | Khách hàng (+ Admin gateway) | **Customer Storefront:** Duyệt sản phẩm, tìm kiếm, giỏ hàng, thanh toán đặt hàng. Kèm nút chuyển nhanh sang Admin để demo/quản trị. |
| **Web** | Khách hàng & Merchant | **Universal Responsive:** Tự động co giãn giao diện Storefront cho khách và cung cấp cổng đăng nhập quản trị. |

---

## 3. Phạm Vi Triển Khai MVP 1 (In-Scope)

Mục tiêu tối thượng của MVP 1: **Chứng minh trọn vẹn luồng mua sắm khép kín (End-to-End Shopping & Order Fulfillment) trên một codebase duy nhất.**

### 3.1. Luồng Khách Hàng (Customer Storefront)

#### A. Trang Chủ & Khám Phá (`StoreHomeScreen`)
- **Brand Header:** Hiển thị tên cửa hàng, khẩu hiệu, hotline và badge ngành hàng lấy từ `StoreConfig.active`.
- **Dynamic Category Bar:** Thanh cuộn ngang hiển thị các danh mục động của thương hiệu hiện tại (kèm nút "Tất cả").
- **Product Grid:** Danh sách thẻ sản phẩm dạng lưới (2 cột), hỗ trợ lọc theo danh mục được chọn.
- **Thẻ sản phẩm (`ProductCard`):** Hiển thị ảnh (có fallback icon khi lỗi mạng), tên sản phẩm (cắt dòng ellipsis), giá định dạng kèm đơn vị tiền tệ (`currencySymbol`), nút thêm nhanh vào giỏ hàng.
- **Store Switcher:** Menu trên AppBar cho phép đổi nhanh giữa các cấu hình mẫu (`Sweet Store`, `Aura Coffee`, `Urban Style`) để chứng minh tính năng White-Label.

#### B. Chi Tiết Sản Phẩm (`ProductDetailScreen`)
- Ảnh đại diện sản phẩm kích thước lớn.
- Tên, giá bán định dạng chuẩn theo tiền tệ của thương hiệu.
- Mô tả chi tiết sản phẩm.
- Bộ điều khiển số lượng (Tăng `+`, Giảm `-`).
- **Bộ đôi nút hành động (Kế thừa từ `sweetstore_manager`):**
  - **"Thêm vào giỏ hàng" (`Add to Cart`):** Thêm món vào giỏ với số lượng đã chọn và hiện SnackBar thông báo.
  - **"Mua ngay" (`Buy Now`):** Thêm món vào giỏ và tự động điều hướng thẳng đến màn hình Giỏ hàng / Thanh toán.

#### C. Giỏ Hàng (`CartScreen`)
- Danh sách sản phẩm trong giỏ kèm thumbnail, đơn giá, số lượng hiện tại và thành tiền của từng món.
- Thao tác tăng/giảm số lượng hoặc xóa món khỏi giỏ hàng.
- Tính toán tổng tiền đơn hàng theo thời gian thực (`cartTotal`).
- Xử lý trạng thái giỏ hàng trống (`EmptyState`).
- Nút "Tiến hành đặt hàng" chuyển sang màn hình Thanh toán.

#### D. Thanh Toán & Xác Nhận Đơn Hàng (`CheckoutScreen`)
- **Form thông tin người nhận (Đầy đủ theo nghiệp vụ thực tế):**
  - Họ và tên khách hàng (bắt buộc).
  - Số điện thoại liên hệ (bắt buộc, kiểm tra regex định dạng).
  - Email nhận hóa đơn điện tử (bắt buộc, kiểm tra format email hợp lệ — theo chuẩn `sweetstore_manager`).
  - Địa chỉ giao hàng chi tiết (bắt buộc).
  - Ghi chú đơn hàng (tùy chọn).
  - Checkbox xác nhận điều khoản mua hàng.
- **Phương thức thanh toán đơn giản:**
  - Tiền mặt khi nhận hàng (COD).
  - Chuyển khoản ngân hàng (hiển thị thông tin tài khoản mẫu).
- **Tóm tắt đơn hàng:** Liệt kê các món, tổng tiền thanh toán.
- **Hành động Đặt hàng:**
  - Xác thực form $\rightarrow$ Tạo thực thể `Order` với trạng thái `pending`.
  - Đưa đơn hàng vào `StoreService` $\rightarrow$ Xóa giỏ hàng.
  - Điều hướng tới màn hình thông báo **Đặt hàng thành công** hiển thị Mã đơn hàng (`id`).

---

### 3.2. Luồng Quản Trị Cửa Hàng (Merchant / Admin Console)

#### A. Bảng Quản Trị Tổng Quan (Overview Tab)
- **Thẻ chỉ số (Stat Cards):**
  - Tổng số lượng sản phẩm đang có trong kho.
  - Tổng số đơn hàng đã tiếp nhận.
  - Doanh thu tích lũy.
  - Ngành hàng / Loại cửa hàng hiện tại.
- **Thẻ cấu hình White-Label:** Hiển thị thông số thương hiệu đang active (Tên, Slogan, Hotline, Mã màu HEX, Đơn vị tiền tệ).

#### B. Quản Lý Sản Phẩm (Product Catalog Tab)
- Danh sách sản phẩm hiện có hiển thị dạng List/Card rõ ràng.
- Nút "Thêm sản phẩm mới" mở Dialog nhập liệu: Tên sản phẩm, giá bán, mô tả, danh mục.
- Thao tác xóa sản phẩm khỏi danh mục.

#### C. Quản Lý Đơn Hàng & Vòng Đời Đơn (Order Management Tab)
- Hiển thị danh sách đơn hàng được sắp xếp theo thời gian mới nhất (bao gồm cả đơn do khách vừa đặt từ Mobile/Web).
- **Chi Tiết Hóa Đơn Drill-down (Kế thừa từ `sweetstore_manager`):**
  - Nhấp vào đơn hàng mở Dialog / BottomSheet hiển thị toàn bộ danh sách các món khách đã mua, hình ảnh, đơn giá, số lượng và tổng tiền từng món.
- Thông tin khách hàng đầy đủ: Mã đơn, tên khách, số điện thoại, email, địa chỉ giao hàng.
- Dropdown cập nhật trạng thái đơn hàng theo chu trình:
  $$\text{Chờ duyệt (Pending)} \longrightarrow \text{Đã xác nhận (Confirmed)} \longrightarrow \text{Đang giao (Shipping)} \longrightarrow \text{Hoàn thành (Completed)} \ / \ \text{Đã hủy (Cancelled)}$$

---

## 4. Những Tính Năng Cắt Giảm Khỏi MVP 1 (Out of Scope / YAGNI)

Để đảm bảo giải pháp tinh gọn, phát triển nhanh và tập trung vào giá trị cốt lõi, MVP 1 **chủ động loại bỏ**:

| Hạng mục cắt giảm | Lý do loại bỏ (YAGNI) | Giải pháp thay thế trong MVP 1 |
| :--- | :--- | :--- |
| **Backend & Cloud Database** | Tránh phụ thuộc hạ tầng mạng và chi phí server ban đầu. | Sử dụng `MockStoreService` (in-memory + reactive state). |
| **Xác thực người dùng (Auth/RBAC)** | Phức tạp hóa luồng mua sắm ban đầu. | Guest checkout cho khách hàng; Admin truy cập trực tiếp qua Desktop router hoặc toggle AppBar. |
| **Cổng thanh toán online (Payment Gateway)** | Cần đăng ký pháp nhân, cấu hình webhook và SDK bên thứ 3. | Hỗ trợ 2 phương thức: COD và chuyển khoản ngân hàng thủ công. |
| **Thông báo đẩy (Push Notifications)** | Đòi hỏi cấu hình Firebase/APNs đa nền tảng. | Trạng thái hiển thị đồng bộ trực tiếp trên giao diện Admin. |
| **Theo dõi định vị đơn hàng (GPS)** | Tốn tài nguyên tích hợp bản đồ. | Quản lý qua các bước trạng thái tĩnh `OrderStatus`. |

---

## 5. Kiến Trúc & Thiết Kế Kỹ Thuật (Technical Specifications)

### 5.1. Cấu Trúc Thư Mục Chuẩn (`lib/`)
```
lib/
├── config/
│   └── store_config.dart          # Cấu hình thương hiệu, theme, presets
├── models/
│   ├── category.dart              # Thực thể danh mục
│   ├── product.dart               # Thực thể sản phẩm
│   └── order.dart                 # Thực thể đơn hàng, giỏ hàng, trạng thái
├── services/
│   ├── store_service.dart         # Abstract contract dữ liệu
│   └── mock_store_service.dart    # Implement in-memory phản ứng reactive
├── screens/
│   ├── customer/
│   │   ├── store_home_screen.dart     # Trang chủ mua sắm
│   │   ├── product_detail_screen.dart # Chi tiết sản phẩm
│   │   ├── cart_screen.dart           # Giỏ hàng
│   │   └── checkout_screen.dart       # Đặt hàng & xác nhận
│   └── admin/
│       └── admin_dashboard_screen.dart# Bảng điều khiển Desktop Admin
├── widgets/
│   ├── product_card.dart          # Thẻ sản phẩm dùng chung
│   ├── empty_state.dart           # Widget hiển thị trạng thái rỗng
│   └── quantity_counter.dart      # Bộ chọn số lượng (+ / -)
└── main.dart                      # Bootstrap & Platform Capability Router
```

### 5.2. Tiêu Chuẩn Giao Diện (UI/UX Pro Max)
- **Touch Target:** Tất cả các phần tử tương tác (nút bấm, chip lọc, icon giỏ hàng) tối thiểu **44×44px**.
- **Độ tương phản (Contrast):** Đạt tiêu chuẩn **WCAG AA $\ge$ 4.5:1** giữa chữ và nền.
- **Khả năng chịu lỗi (Resilience):**
  - Xử lý tràn chữ với `TextOverflow.ellipsis`.
  - Ảnh mạng luôn có `errorBuilder` và thumbnail chờ.
  - Hiển thị thông điệp rỗng thân thiện (`EmptyState`) khi danh mục hoặc giỏ hàng trống.

---

## 6. Tiêu Chí Nghiệm Thu (Definition of Done — DoD)

- [ ] **Khép kín luồng nghiệp vụ:** Người dùng trên Mobile/Web có thể chọn món $\rightarrow$ thêm giỏ $\rightarrow$ đặt hàng thành công $\rightarrow$ Đơn hàng hiển thị ngay trên màn hình Admin.
- [ ] **White-Label hoạt động trơn tru:** Chuyển đổi giữa 3 preset (`Sweet Store`, `Aura Coffee`, `Urban Style`) đổi toàn bộ tên shop, logo, slogan, hotline, đơn vị tiền tệ và danh mục sản phẩm ngay lập tức mà không crash.
- [ ] **Chất lượng mã nguồn:**
  - `flutter analyze` đạt **0 errors, 0 warnings**.
  - `flutter test` vượt qua toàn bộ các bài kiểm tra logic tính tiền giỏ hàng, cập nhật đơn hàng và render giao diện.
