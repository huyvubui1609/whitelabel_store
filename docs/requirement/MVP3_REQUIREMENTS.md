# White-Label Store Platform — Đặc Tả Yêu Cầu MVP 3
## Authentication, Cloud Backend & Realtime Sync

> **Mục tiêu MVP 3:** Chuyển từ ứng dụng single-user local sang hệ thống multi-user thực sự: Merchant đăng nhập bằng tài khoản riêng, dữ liệu lưu trên cloud (Supabase), đơn hàng mới của khách hiển thị realtime trên màn hình Admin mà không cần refresh tay.

---

## 1. Vấn Đề Cần Giải Quyết Từ MVP 2

| Giới hạn MVP 2 | Hậu quả | Giải pháp MVP 3 |
| :--- | :--- | :--- |
| Dữ liệu chỉ lưu local (SQLite) | Chỉ 1 thiết bị thấy đơn hàng; Admin Desktop và Mobile không đồng bộ | Supabase Cloud (PostgreSQL + Realtime) |
| Không có Auth | Bất kỳ ai trên Desktop đều vào được Admin | Email/Password auth cho Merchant |
| Admin chỉ thấy đơn hàng khi refresh | Merchant bỏ lỡ đơn hàng mới của khách | Supabase Realtime WebSocket subscription |
| Không có ảnh sản phẩm thực | Hình ảnh chỉ từ URL cứng | Supabase Storage cho upload/quản lý ảnh |

---

## 2. Tech Stack MVP 3

| Layer | Công nghệ | Lý do chọn |
| :--- | :--- | :--- |
| **Backend & Database** | **Supabase** | PostgreSQL managed, Auth, Realtime WebSocket, Storage, Edge Functions tích hợp sẵn — zero infrastructure setup |
| **Flutter SDK** | `supabase_flutter` | Official SDK, type-safe queries, auth persistence |
| **Auth** | Supabase Auth (Email/Password) | Đơn giản, có sẵn trong Supabase, hỗ trợ Row Level Security tự động |
| **Realtime** | Supabase Realtime | WebSocket built-in, không cần cấu hình socket server riêng |
| **Storage** | Supabase Storage | CDN toàn cầu cho ảnh sản phẩm, tích hợp RLS policy |

---

## 3. Phạm Vi Triển Khai MVP 3

### 3.1. Supabase Schema & Row Level Security

**Cấu trúc bảng (schema):**

```sql
-- Bảng thương hiệu / cửa hàng (Multi-tenant root)
CREATE TABLE stores (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    owner_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
    name TEXT NOT NULL,
    slogan TEXT,
    currency_symbol TEXT DEFAULT '₫',
    primary_color_hex TEXT DEFAULT '#FF8F00',
    hotline TEXT,
    store_type TEXT DEFAULT 'generic', -- 'bakery', 'coffee', 'fashion'...
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- Bảng danh mục (tenant-scoped)
CREATE TABLE categories (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    store_id UUID REFERENCES stores(id) ON DELETE CASCADE,
    name TEXT NOT NULL,
    icon_name TEXT
);

-- Bảng sản phẩm (tenant-scoped)
CREATE TABLE products (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    store_id UUID REFERENCES stores(id) ON DELETE CASCADE,
    category_id UUID REFERENCES categories(id),
    name TEXT NOT NULL,
    description TEXT,
    price NUMERIC(12, 2) NOT NULL,
    image_url TEXT,
    is_available BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- Bảng đơn hàng (tenant-scoped, visible to owner & customer)
CREATE TABLE orders (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    store_id UUID REFERENCES stores(id),
    customer_name TEXT NOT NULL,
    customer_phone TEXT NOT NULL,
    customer_email TEXT,
    delivery_address TEXT NOT NULL,
    total_amount NUMERIC(12, 2) NOT NULL,
    payment_method TEXT DEFAULT 'cod',
    status TEXT DEFAULT 'pending',
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- Bảng chi tiết đơn hàng
CREATE TABLE order_items (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    order_id UUID REFERENCES orders(id) ON DELETE CASCADE,
    product_id UUID REFERENCES products(id),
    product_name TEXT NOT NULL,  -- snapshot tên/giá tại thời điểm đặt hàng
    product_price NUMERIC(12, 2) NOT NULL,
    quantity INT NOT NULL
);

-- RLS Policies
ALTER TABLE stores ENABLE ROW LEVEL SECURITY;
ALTER TABLE products ENABLE ROW LEVEL SECURITY;
ALTER TABLE categories ENABLE ROW LEVEL SECURITY;
ALTER TABLE orders ENABLE ROW LEVEL SECURITY;
ALTER TABLE order_items ENABLE ROW LEVEL SECURITY;

-- Merchant chỉ thấy dữ liệu của store mình sở hữu
CREATE POLICY merchant_store_access ON products
    FOR ALL USING (
        store_id IN (SELECT id FROM stores WHERE owner_id = auth.uid())
    );
```

### 3.2. Authentication — Merchant Login

**Luồng đăng nhập (Auth Flow):**

```
MerchantLoginScreen
├── Email field (TextFormField với validation)
├── Password field (obscureText, toggle hiện/ẩn)
├── Nút "Đăng nhập" → Supabase.auth.signInWithPassword()
├── Loading state trong nút
└── Nút "Quên mật khẩu" → Supabase.auth.resetPasswordForEmail()
```

**Yêu cầu chi tiết:**
- Trên Desktop: `main.dart` kiểm tra `Supabase.auth.currentUser`. Nếu chưa đăng nhập → hiển thị `MerchantLoginScreen` thay vì `AdminDashboardScreen`.
- Trên Mobile/Web: Khách hàng **không** cần đăng nhập (guest checkout giữ nguyên). Chỉ Merchant cần auth.
- Session persistence: Supabase SDK tự lưu token vào SharedPreferences/Secure Storage.
- Logout: Nút "Đăng xuất" trong Admin AppBar → `Supabase.auth.signOut()` → redirect về `MerchantLoginScreen`.
- **`shortcut:` Chưa có MFA, Social Login (Google/Apple); nâng cấp khi có yêu cầu từ khách hàng thực.**

### 3.3. Cloud Data Layer — SupabaseStoreService

Tạo `SupabaseStoreService` implement interface `StoreService` hiện có:

```dart
class SupabaseStoreService implements StoreService {
  // products: SELECT * FROM products WHERE store_id = currentStoreId
  // addProduct: INSERT INTO products (store_id, ...) VALUES (...)
  // createOrder: INSERT INTO orders(...) + INSERT INTO order_items(...)
  // orders: SELECT * FROM orders WHERE store_id = currentStoreId ORDER BY created_at DESC
  // updateOrderStatus: UPDATE orders SET status = ? WHERE id = ?
}
```

**Offline fallback:** Khi mất mạng, dùng `DriftStoreService` (MVP 2) làm local cache. Khi có mạng lại, sync pending writes lên Supabase theo hàng đợi.

### 3.4. Realtime Order Notifications

**Yêu cầu:** Trên `AdminDashboardScreen` (Desktop & Web Admin), khi có đơn hàng mới được tạo bởi khách hàng:
1. Badge số đơn hàng trên Tab "Đơn hàng" tăng lên ngay lập tức.
2. Hiện `SnackBar` hoặc `Overlay` thông báo "🔔 Đơn hàng mới #id — Khách: {tên}" ở góc màn hình.
3. Danh sách đơn hàng tự động thêm dòng mới lên đầu không cần refresh.

**Kỹ thuật:** Supabase Realtime `channel.onPostgresChanges(event: PostgresChangeEvent.insert, table: 'orders')`.

### 3.5. Supabase Storage — Quản Lý Ảnh Sản Phẩm

**Admin — Khi thêm/sửa sản phẩm:**
- Nút "Chọn ảnh từ máy" (`image_picker` package).
- Upload lên bucket `product-images/{store_id}/{product_id}.jpg`.
- `image_url` trong record lưu URL công khai của Supabase Storage CDN.

**Public access:** Bucket `product-images` được cấu hình public để khách hàng xem ảnh không cần auth.

---

## 4. Các Màn Hình Mới trong MVP 3

| Màn hình | Mô tả |
| :--- | :--- |
| `MerchantLoginScreen` | Form đăng nhập email/password với Supabase Auth |
| `StoreSetupScreen` | Màn hình tạo cửa hàng lần đầu (Tên, Slogan, Chọn loại ngành hàng, Màu chủ đạo) |

---

## 5. Out of Scope MVP 3

| Hạng mục | Lý do hoãn |
| :--- | :--- |
| Social Login (Google, Apple, Zalo) | Cần đăng ký developer account từng nền tảng; làm MVP sau |
| Multi-staff / RBAC | Phức tạp hơn owner-only; sẽ làm khi có nhu cầu thực |
| Payment Gateway | Cần đăng ký pháp nhân doanh nghiệp; sẽ làm MVP 4 |
| Push Notifications | Yêu cầu Firebase APNs config đa nền tảng; sẽ làm MVP 4 |

---

## 6. Tiêu Chí Nghiệm Thu (Definition of Done — DoD)

- [ ] **Auth:** Merchant đăng nhập email/password thành công → vào được Admin Console. Sai mật khẩu → hiển thị lỗi rõ ràng. Session tồn tại sau khi tắt app.
- [ ] **Cloud CRUD:** Thêm sản phẩm mới trên Admin Desktop → sản phẩm xuất hiện ngay trên Storefront Web/Mobile của khách hàng (cùng `store_id`).
- [ ] **Realtime:** Khách đặt đơn trên Mobile → trong vòng 2 giây, Admin Desktop nhận thông báo đơn mới.
- [ ] **Multi-tenant isolation:** Merchant A không thể xem sản phẩm/đơn hàng của Merchant B (kiểm tra bằng 2 tài khoản test khác nhau).
- [ ] **Quality gate:** `flutter analyze` 0 issues, `flutter test` 100% pass.
