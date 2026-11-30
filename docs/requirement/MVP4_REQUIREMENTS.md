# White-Label Store Platform — Đặc Tả Yêu Cầu MVP 4
## Commerce Features: Variants, Promotions & Payment Gateway

> **Mục tiêu MVP 4:** Hoàn thiện tính năng thương mại thực tế, đủ để một cửa hàng vận hành kinh doanh hàng ngày: biến thể sản phẩm (size, topping, màu sắc), mã khuyến mãi, tích hợp cổng thanh toán điện tử và thông báo đẩy.

---

## 1. Vấn Đề Cần Giải Quyết Từ MVP 3

| Giới hạn MVP 3 | Hậu quả | Giải pháp MVP 4 |
| :--- | :--- | :--- |
| Sản phẩm không có biến thể | F&B không chọn được size/topping; Fashion không chọn được màu/size | Product Variants system |
| Không có khuyến mãi | Không thu hút khách hàng mới | Voucher & Discount engine |
| Chỉ COD & chuyển khoản | Không phù hợp cho thương mại điện tử quy mô | VNPay / Momo / Stripe SDK |
| Merchant không biết ngay có đơn mới | Phải mở app/máy tính để kiểm tra | Push Notifications (FCM) |

---

## 2. Phạm Vi Triển Khai MVP 4

### 2.1. Product Variants (Biến Thể Sản Phẩm)

**Mô hình dữ liệu:**

```sql
-- Nhóm biến thể (ví dụ: "Size", "Topping", "Màu sắc")
CREATE TABLE variant_groups (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    product_id UUID REFERENCES products(id) ON DELETE CASCADE,
    name TEXT NOT NULL,          -- "Chọn kích cỡ", "Chọn topping"
    is_required BOOLEAN DEFAULT TRUE,
    is_multi_select BOOLEAN DEFAULT FALSE  -- Có chọn nhiều topping không?
);

-- Lựa chọn trong nhóm biến thể
CREATE TABLE variant_options (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    variant_group_id UUID REFERENCES variant_groups(id) ON DELETE CASCADE,
    name TEXT NOT NULL,          -- "M", "L", "XL" / "Thêm đá" / "Đỏ"
    price_adjustment NUMERIC(10, 2) DEFAULT 0  -- Giá cộng thêm/giảm đi
);
```

**UI — ProductDetailScreen (mở rộng):**
- Mỗi `variant_group` hiển thị thành 1 nhóm chip/radio (single select) hoặc checkbox (multi-select).
- Tổng giá tự động cập nhật khi khách thay đổi lựa chọn: `base_price + sum(selected_options.price_adjustment)`.
- Nếu `is_required = true` mà chưa chọn → validation ngăn bấm "Thêm vào giỏ" kèm thông báo lỗi.

**UI — Admin: Product Edit Dialog (mở rộng):**
- Section "Quản lý biến thể" trong form thêm/sửa sản phẩm.
- Nút "+ Thêm nhóm biến thể" → TextField nhập tên nhóm.
- Nút "+ Thêm lựa chọn" trong mỗi nhóm → TextField tên + NumberField giá điều chỉnh.

**Lưu vào đơn hàng:** `order_items` ghi thêm cột `selected_variants: JSONB` — snapshot các lựa chọn tại thời điểm đặt hàng để tránh mất thông tin nếu sản phẩm bị sửa sau.

### 2.2. Voucher & Discount Engine (Khuyến Mãi)

**Mô hình dữ liệu:**

```sql
CREATE TABLE vouchers (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    store_id UUID REFERENCES stores(id),
    code TEXT UNIQUE NOT NULL,            -- "SUMMER20", "FREESHIP"
    discount_type TEXT NOT NULL,          -- 'percentage' | 'fixed_amount' | 'free_shipping'
    discount_value NUMERIC(10, 2) NOT NULL, -- 20 (%) hoặc 50000 (₫)
    min_order_amount NUMERIC(12, 2) DEFAULT 0, -- Đơn hàng tối thiểu để áp dụng
    max_discount_amount NUMERIC(12, 2),   -- Giảm tối đa (áp dụng cho % discount)
    usage_limit INT,                      -- Tổng số lần dùng toàn hệ thống
    usage_per_customer INT DEFAULT 1,     -- Mỗi khách dùng tối đa mấy lần
    usage_count INT DEFAULT 0,
    valid_from TIMESTAMPTZ DEFAULT NOW(),
    valid_until TIMESTAMPTZ,
    is_active BOOLEAN DEFAULT TRUE
);
```

**UI — CartScreen (mở rộng):**
- Thêm ô nhập mã voucher với nút "Áp dụng".
- Gọi API validate voucher: Kiểm tra code, hạn dùng, số lần dùng, giá trị đơn tối thiểu.
- Hiển thị khoản giảm rõ ràng: `Giảm giá: -50.000 ₫` trước dòng tổng tiền.
- Dòng tổng cuối: `Thanh toán: X ₫` (đã áp dụng khuyến mãi).

**UI — Admin: Tab "Khuyến Mãi" mới trong AdminDashboardScreen:**
- Danh sách voucher với trạng thái (Active / Expired / Used up).
- Nút "+ Tạo voucher mới" → Dialog form đầy đủ.
- Nút kích hoạt/vô hiệu hóa voucher.
- Hiển thị số lượt đã dùng / tổng giới hạn.

### 2.3. Payment Gateway (Cổng Thanh Toán Điện Tử)

**Hỗ trợ 3 cổng thanh toán theo thị trường:**

| Cổng | Thị trường | SDK / Phương pháp tích hợp |
| :--- | :--- | :--- |
| **VNPay** | Việt Nam (thẻ ATM nội địa, QR) | Deep-link URL scheme + Webhook Supabase Edge Function |
| **MoMo** | Việt Nam (ví MoMo) | App-to-App SDK + Webhook |
| **Stripe** | Quốc tế (Visa, Mastercard, Apple Pay) | `flutter_stripe` package + Payment Intent |

**Luồng thanh toán (Payment Flow):**

```
CheckoutScreen
├── Người dùng chọn phương thức thanh toán
│   ├── COD (giữ nguyên từ MVP 1)
│   ├── Chuyển khoản (giữ nguyên từ MVP 1)
│   ├── VNPay → mở VNPay deeplink / WebView
│   ├── MoMo → mở MoMo app / WebView
│   └── Stripe → hiện Payment Sheet nội tuyến
│
└── Sau khi thanh toán thành công
    ├── Payment Gateway gửi webhook đến Supabase Edge Function
    ├── Edge Function cập nhật order.payment_status = 'paid'
    └── App nhận Realtime update → hiển thị Success Dialog
```

**`shortcut:` MVP 4 chỉ hỗ trợ môi trường Sandbox/Test; nâng cấp lên Production khi merchant đã có pháp nhân doanh nghiệp đăng ký với từng cổng.**

### 2.4. Push Notifications (Firebase Cloud Messaging)

**Mục tiêu:** Admin Desktop/Mobile nhận notification ngay khi có đơn hàng mới, kể cả khi app đang chạy nền.

**Kiến trúc:**
```
Khách đặt hàng (Mobile/Web)
    ↓ INSERT INTO orders (Supabase)
    ↓ Supabase Edge Function trigger (Database Webhook)
    ↓ Gọi FCM API: notify merchant's device tokens
    ↓ Merchant nhận notification: "Đơn hàng mới #id từ {tên khách}"
    ↓ Bấm vào notification → mở thẳng màn hình đơn hàng (#id)
```

**Platforms:**
- Android: FCM (Firebase Cloud Messaging) qua `firebase_messaging` package.
- iOS: APNs (Apple Push Notifications) — cần Apple Developer Account & entitlements.
- Web: FCM Web Push (Chrome / Edge) — hiện ServiceWorker notification.
- **macOS / Windows:** FCM Desktop (giai đoạn sau); MVP 4 dùng Supabase Realtime Overlay thay thế.

---

## 3. Kiến Trúc Thư Mục MVP 4 (bổ sung)

```
lib/
├── features/                        # Tái cấu trúc sang Feature-First
│   ├── catalog/
│   │   ├── data/
│   │   │   └── variant_repository.dart   # MỚI
│   │   └── presentation/
│   │       └── variant_selector.dart     # MỚI Widget
│   ├── promotions/                       # MỚI Feature
│   │   ├── data/
│   │   │   └── voucher_repository.dart
│   │   ├── domain/
│   │   │   └── voucher.dart
│   │   └── presentation/
│   │       ├── voucher_input_widget.dart
│   │       └── admin_voucher_tab.dart
│   └── payment/                          # MỚI Feature
│       ├── data/
│       │   ├── vnpay_service.dart
│       │   ├── momo_service.dart
│       │   └── stripe_service.dart
│       └── presentation/
│           └── payment_method_selector.dart
├── services/
│   └── notification_service.dart         # MỚI — FCM setup & token management
└── ...
```

---

## 4. Out of Scope MVP 4

| Hạng mục | Lý do hoãn |
| :--- | :--- |
| Loyalty Points / Tích điểm | Cần thiết kế business rule phức tạp theo từng thương hiệu |
| GPS Delivery Tracking | Cần tích hợp bản đồ (Google Maps / Mapbox) và driver app riêng |
| Multi-staff / RBAC | Cần thiết kế permission matrix theo từng ngành hàng |
| Inventory Management | Tracking số lượng tồn kho theo biến thể; sẽ làm sau MVP 4 |

---

## 5. Tiêu Chí Nghiệm Thu (Definition of Done — DoD)

- [ ] **Variants:** Chọn size M/L/XL và 2 topping → Tổng giá thay đổi đúng → Thêm vào giỏ → Chi tiết trong đơn hàng Admin ghi đúng các lựa chọn.
- [ ] **Voucher:** Nhập mã "SUMMER20" vào CartScreen → Giảm 20% đúng → Mã hết lượt dùng → Hiển thị lỗi rõ ràng.
- [ ] **Payment (Sandbox):** Chọn Stripe → Payment Sheet mở → Nhập thẻ test → Thanh toán thành công → Đơn hàng chuyển trạng thái `payment_status = paid`.
- [ ] **Push Notification:** Khách đặt hàng trên Mobile → Merchant nhận FCM notification trên Desktop/Mobile trong vòng 5 giây → Bấm vào notification mở đúng màn hình chi tiết đơn hàng.
- [ ] **Quality gate:** `flutter analyze` 0 issues, `flutter test` 100% pass.
