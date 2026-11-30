# White-Label Store Platform — Đặc Tả Yêu Cầu MVP 2
## Persistence, State Management & Search

> **Mục tiêu MVP 2:** Nâng cấp từ nền tảng demo (in-memory) lên ứng dụng có thể vận hành thực tế: dữ liệu được lưu trữ lâu dài trên thiết bị, state management sạch và hiệu quả, cùng với tính năng tìm kiếm sản phẩm.

---

## 1. Vấn Đề Cần Giải Quyết Từ MVP 1

| Giới hạn hiện tại | Hậu quả thực tế | Giải pháp MVP 2 |
| :--- | :--- | :--- |
| `MockStoreService` lưu dữ liệu in-memory | Mọi đơn hàng, giỏ hàng bị xóa sạch khi tắt app | Tích hợp **Drift (SQLite)** làm local database |
| `setState` / `ChangeNotifier` trực tiếp | Re-render thừa, khó test, không scale khi thêm màn hình | Nâng cấp lên **Riverpod v2** |
| Không có tìm kiếm | Khách hàng phải cuộn tay để tìm sản phẩm | Thanh tìm kiếm real-time theo tên & mô tả |
| Ảnh sản phẩm load lại mỗi lần cuộn | Trải nghiệm chậm, tốn băng thông | Tích hợp `cached_network_image` |

---

## 2. Phạm Vi Triển Khai MVP 2 (In-Scope)

### 2.1. Local Persistence — Drift (SQLite)

**Mục tiêu:** Dữ liệu tồn tại vĩnh viễn trên thiết bị, không mất khi tắt app.

**Các bảng cần tạo:**

```sql
-- Bảng sản phẩm (đồng bộ từ remote về local)
products (id, store_id, name, price, image_url, description, category_id, created_at)

-- Bảng danh mục
categories (id, store_id, name, icon_name)

-- Bảng giỏ hàng (persist across sessions)
cart_items (id, product_id, quantity, added_at)

-- Bảng đơn hàng
orders (id, customer_name, customer_phone, customer_email, delivery_address,
        total_amount, status, payment_method, created_at)

-- Bảng chi tiết đơn hàng
order_items (id, order_id, product_id, product_name, product_price, quantity)
```

**Yêu cầu kỹ thuật:**
- Dùng `drift` (formerly `moor`) làm ORM type-safe cho SQLite trên Flutter.
- Sinh code với `build_runner`.
- Repository pattern: `DriftStoreService` implement interface `StoreService` hiện có — không phá vỡ contract.
- Migrate dữ liệu mẫu: Lần đầu mở app, seed sample data tự động nếu DB rỗng.
- **`shortcut:` chưa có conflict resolution khi nhiều thiết bị cùng sửa đơn hàng; nâng cấp khi tích hợp backend sync.**

### 2.2. State Management — Riverpod v2

**Mục tiêu:** Loại bỏ `setState` và `ChangeNotifier` trực tiếp. Mọi trạng thái UI đều reactive, testable và không re-render thừa.

**Các Provider cần tạo:**

```dart
// Catalog providers
@riverpod
Future<List<Category>> categories(CategoriesRef ref);

@riverpod
Future<List<Product>> products(ProductsRef ref, {String? categoryId, String? query});

// Cart providers
@riverpod
class CartNotifier extends _$CartNotifier {
  // addItem, removeItem, updateQuantity, clear
}

@riverpod
double cartTotal(CartTotalRef ref);

// Order providers
@riverpod
class OrdersNotifier extends _$OrdersNotifier {
  // createOrder, updateStatus
}

// Store config provider
@riverpod
class ActiveStoreConfig extends _$ActiveStoreConfig {
  // switchStore(StoreType)
}
```

**Yêu cầu:**
- Tất cả màn hình chuyển từ `StatefulWidget` + `setState` sang `ConsumerWidget` / `ConsumerStatefulWidget`.
- Giỏ hàng được invalidate tự động khi `switchStore` thay đổi thương hiệu.
- Viết unit test cho từng Notifier (tách biệt hoàn toàn với UI).

### 2.3. Tìm Kiếm Sản Phẩm (Product Search)

**Vị trí:** `StoreHomeScreen` — thanh tìm kiếm nằm trên `CategoryBar`, có icon kính lúp và nút xóa nhanh (`×`).

**Hành vi:**
- Debounce 300ms: Không tìm ngay từng keystroke, tránh spam query.
- Tìm kiếm đồng thời theo `name` (độ ưu tiên cao) và `description` (độ ưu tiên thấp).
- Khi đang tìm kiếm, ẩn `CategoryBar` và hiển thị kết quả lọc ngay lập tức.
- Kết quả rỗng: hiển thị `EmptyState` với nội dung "Không tìm thấy sản phẩm cho '{query}'".
- Giữ nguyên highlight từ khóa tìm kiếm trong tên sản phẩm (`RichText` với `TextSpan` bold phần match).

### 2.4. Image Caching

- Thay toàn bộ `Image.network(...)` → `CachedNetworkImage(...)` (package `cached_network_image`).
- `placeholder`: Widget `CircularProgressIndicator` thu nhỏ trong vùng ảnh.
- `errorWidget`: Icon `Icons.broken_image` trên nền màu `surfaceVariant`.
- **Không** thêm bất kỳ cấu hình cache size phức tạp — mặc định package đủ dùng.

---

## 3. Kiến Trúc Thư Mục MVP 2

```
lib/
├── config/
│   └── store_config.dart
├── database/                        # MỚI — Drift database layer
│   ├── app_database.dart            # DatabaseConnection, MigrationStrategy
│   ├── tables/                      # Drift table definitions
│   │   ├── products_table.dart
│   │   ├── categories_table.dart
│   │   ├── cart_items_table.dart
│   │   ├── orders_table.dart
│   │   └── order_items_table.dart
│   └── daos/                        # Data Access Objects (type-safe queries)
│       ├── product_dao.dart
│       ├── cart_dao.dart
│       └── order_dao.dart
├── models/
│   ├── category.dart
│   ├── product.dart
│   └── order.dart
├── providers/                       # MỚI — Riverpod providers
│   ├── store_config_provider.dart
│   ├── catalog_provider.dart
│   ├── cart_provider.dart
│   └── order_provider.dart
├── services/
│   ├── store_service.dart           # Abstract contract (không đổi)
│   ├── mock_store_service.dart      # Giữ lại cho testing
│   └── drift_store_service.dart     # MỚI — SQLite implementation
├── screens/
│   ├── customer/
│   │   ├── store_home_screen.dart   # Thêm SearchBar + Riverpod
│   │   ├── product_detail_screen.dart # Riverpod
│   │   ├── cart_screen.dart         # Riverpod
│   │   └── checkout_screen.dart     # Riverpod
│   └── admin/
│       └── admin_dashboard_screen.dart # Riverpod
├── widgets/
│   ├── product_card.dart            # CachedNetworkImage
│   ├── search_bar.dart              # MỚI — SearchBar với debounce
│   └── empty_state.dart
└── main.dart
```

---

## 4. Out of Scope MVP 2

| Hạng mục | Lý do hoãn |
| :--- | :--- |
| Backend / Cloud Sync | Sẽ làm MVP 3 với Supabase |
| Authentication | Sẽ làm MVP 3 |
| Product variants (size, topping) | Sẽ làm MVP 4 |
| Promotions / Voucher | Sẽ làm MVP 4 |

---

## 5. Tiêu Chí Nghiệm Thu (Definition of Done — DoD)

- [ ] **Persistence:** Đơn hàng và giỏ hàng vẫn còn sau khi tắt hoàn toàn app và mở lại.
- [ ] **Search:** Gõ từ khóa vào thanh tìm kiếm → danh sách sản phẩm lọc đúng trong 300ms.
- [ ] **State consistency:** Thêm sản phẩm vào giỏ ở `ProductDetailScreen`, cartTotal cập nhật ngay lập tức ở `CartScreen` mà không cần `setState` thủ công.
- [ ] **Image:** Ảnh sản phẩm chỉ load lần đầu, lần sau cuộn lại hiển thị từ cache ngay lập tức.
- [ ] **Quality gate:** `flutter analyze` 0 issues, `flutter test` 100% pass (bao gồm Riverpod provider tests).
- [ ] **Migration safe:** `MockStoreService` vẫn compile và chạy được (dùng cho unit tests).
