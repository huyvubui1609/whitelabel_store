# Hướng Dẫn Đóng Góp & Học Tập (Contributing & Learning Guide) 🤝

Chào mừng bạn đến với dự án mã nguồn mở **White-Label Store Platform**! Dự án được thiết kế chuyên biệt cho các bạn sinh viên, giảng viên và cộng đồng lập trình viên Flutter nghiên cứu kiến trúc thương mại điện tử đa ngành hàng quy mô lớn.

---

## 🎯 1. Triết Lý Thiết Kế Cốt Lõi

Trước khi viết bất kỳ dòng mã nào, bạn cần nắm rõ 3 nguyên tắc bất di bất dịch của dự án:

1. **Zero Hardcoded Domain Logic (Tuyệt đối không gắn chết nghiệp vụ ngách):**
   - Không bao giờ tạo các màn hình kiểu `CoffeeScreen`, `BakeryScreen` hay `FashionScreen`.
   - Mọi danh mục, sản phẩm, bộ lọc đều vận hành hoàn toàn động dựa trên 2 thực thể trừu tượng là `Category` và `Product`.
2. **Single Source of Truth (`StoreConfig`):**
   - Mọi thuộc tính nhận diện (Tên shop, Slogan, Đơn vị tiền tệ, Mã màu chủ đạo Primary/Secondary, Hotline, Thông tin ngân hàng VietQR Napas 247) bắt buộc phải trích xuất từ `StoreConfig.active`.
   - Tuyệt đối không hardcode ký hiệu tiền tệ (`₫`, `$`) hay màu sắc hex trong các leaf widgets.
3. **Triết Lý Kỹ Thuật Ponytail (Lazy Senior Dev Mode):**
   - Giải quyết bài toán bằng lượng code mới ít nhất có thể. Không viết code trừu tượng, wrapper, hay tính năng dự phòng cho tương lai nếu không ai yêu cầu.

---

## 🚀 2. Thiết Lập Môi Trường Trong 3 Bước

Dự án được tối ưu để **hoạt động ngay lập tức 100% offline** mà không yêu cầu bạn phải có tài khoản Supabase hay thẻ tín dụng:

```bash
# 1. Clone repository
git clone https://github.com/huyvubui1609/whitelabel_store.git
cd whitelabel_store

# 2. Cài đặt các gói phụ thuộc
flutter pub get

# 3. Chạy thử nghiệm ngay trên trình duyệt Chrome (Chế độ Offline/Local Mock)
flutter run -d chrome
```

---

## 🧩 3. Cách Tạo Thêm Một Thương Hiệu Mới (New White-Label Brand)

Bạn muốn tạo thêm một thương hiệu mới (ví dụ: *Cửa hàng Thú Cưng - Paw Paradise*, hoặc *Nhà Sách - BookWorm*)? Bạn chỉ cần làm theo 2 bước đơn giản:

### Bước 1: Thêm Preset vào `lib/config/store_config.dart`
```dart
static const StoreConfig petStore = StoreConfig(
  storeId: 'pet-paradise',
  storeName: 'Paw Paradise',
  slogan: 'Thiên đường chăm sóc thú cưng',
  currencySymbol: '₫',
  primaryColorHex: '#2E7D32',   // Xanh lá cây tự nhiên
  secondaryColorHex: '#81C784',
  hotline: '1900 8888',
  address: '456 Lê Duẩn, Đà Nẵng',
  logoUrl: 'https://images.unsplash.com/photo-1583511655857-d19b40a7a54e?w=200',
  bankCode: '970422', // MBBank
  bankAccountNumber: '0987654321',
  bankAccountHolder: 'PAW PARADISE STORE',
);
```

### Bước 2: Bổ sung vào danh sách `presets`
Mở `lib/config/store_config.dart` và thêm `petStore` vào mảng `presets`:
```dart
static const List<StoreConfig> presets = [
  sweetStore,
  auraCoffee,
  urbanStyle,
  petStore, // Brand mới của bạn!
];
```
👉 Khi khởi động ứng dụng, nút **Chuyển Store** trên AppBar sẽ lập tức hiển thị thương hiệu mới, toàn bộ màu sắc, logo, tiền tệ và tài khoản VietQR sẽ tự động chuyển đổi theo thời gian thực!

---

## 🧪 4. Quy Chuẩn Kiểm Thử & Kiểm Soát Chất Lượng

Trước khi tạo Pull Request (PR), bắt buộc phải chạy 2 lệnh sau trên terminal:

```bash
# 1. Kiểm tra tĩnh (Yêu cầu: 0 errors, 0 warnings)
flutter analyze

# 2. Chạy toàn bộ test suite (Unit & Widget tests)
flutter test
```

Mọi PR có lỗi static analysis hoặc test case thất bại sẽ tự động bị hệ thống **GitHub Actions CI** từ chối merge.

---

## 🤝 5. Quy Trình Mở Pull Request (PR)

1. **Fork** repository về tài khoản cá nhân của bạn.
2. Tạo nhánh tính năng mới: `git checkout -b feat/ten-tinh-nang-moi`.
3. Commit mã nguồn rõ ràng theo chuẩn Conventional Commits (ví dụ: `feat: add order tracking timeline`, `fix: handle edge case in vietqr amount parsing`).
4. Push lên nhánh cá nhân: `git push origin feat/ten-tinh-nang-moi`.
5. Mở **Pull Request** vào nhánh `main` của repository gốc và mô tả chi tiết các thay đổi của bạn.

---
*Chúc các bạn học tập và thực hành Flutter hiệu quả! Đừng quên thả ⭐ Star cho repo nếu bạn thấy dự án hữu ích nhé!*
