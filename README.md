# White-Label Store Platform 🏪

Nền tảng ứng dụng bán lẻ đa ngành hàng (**White-Label**) xây dựng bằng **Flutter**, cho phép tùy biến toàn diện thương hiệu, giao diện, bảng giá và danh mục sản phẩm từ một source code duy nhất (Tiệm Bánh Kẹo, Quán Cà Phê & Đồ Uống, Shop Thời Trang, v.v.).

---

## 🎯 Điểm nổi bật (Key Highlights)

- **Kiến trúc White-Label độc lập:** Toàn bộ nhận diện thương hiệu (Tên cửa hàng, Slogan, Bảng màu chủ đạo, Hotline, Đơn vị tiền tệ) được điều khiển linh hoạt qua cấu hình trung tâm `StoreConfig`.
- **Phân luồng Cross-Platform thông minh:**
  - **Desktop (Windows, macOS):** Khởi động trực tiếp vào **Admin Console** (Quản lý tồn kho, đơn hàng, cấu hình cửa hàng).
  - **Mobile (Android, iOS) & Web:** Giao diện **Storefront khách hàng** (Xem catalog, lọc danh mục động, giỏ hàng, đặt hàng) kèm cổng chuyển sang Admin.
- **Tầng dịch vụ phân tách (Decoupled Service Layer):** Dễ dàng mở rộng từ Mock In-Memory sang SQLite/Isar hoặc REST/GraphQL API.
- **Tiêu chuẩn kiểm thử:** Đạt 100% pass với Unit Tests và Widget Tests, tuân thủ nghiêm ngặt tiêu chuẩn code tinh gọn (Lean / Ponytail).

---

## 🚀 Khởi chạy dự án (Getting Started)

### Yêu cầu hệ thống:
- Flutter SDK $\ge$ 3.11
- Dart SDK $\ge$ 3.11.4

### Cài đặt & Chạy:
```bash
# 1. Clone repository
git clone https://github.com/huyvubui1609/whitelabel_store.git
cd whitelabel_store

# 2. Cài đặt dependencies
flutter pub get

# 3. Chạy kiểm tra tĩnh và test suite
flutter analyze
flutter test

# 4. Khởi chạy ứng dụng
flutter run -d windows    # Hoặc -d macos, -d chrome, -d android
```

---

## 📚 Tài liệu kỹ thuật (Documentation)

- [Trực quan hóa UI Flows & API Calls (Interactive HTML)](docs/flows/ui_flows_and_api.html)
- [Nghiên cứu Kiến trúc Mở rộng (Scale Architecture)](docs/architecture/WHITE_LABEL_ARCHITECTURE_RESEARCH.md)
- [Đặc tả Yêu cầu MVP 1 (MVP1 Requirements)](docs/requirement/MVP1_REQUIREMENTS.md)
- [Quy chuẩn AI Agent & Checklist Chất lượng (AGENTS.md)](AGENTS.md)

---

## 📜 Giấy phép & Bản quyền (License)

Dự án phát hành theo **[PolyForm Noncommercial License 1.0.0](LICENSE)**:
- ✅ **Miễn phí 100%** cho sinh viên, giảng viên và cộng đồng sử dụng cho mục đích **Học tập, Nghiên cứu, Tham khảo và Làm đồ án tốt nghiệp**.
- ❌ **Nghiêm cấm** sử dụng cho mục đích **Kinh doanh, Thương mại, Bán lại** dưới mọi hình thức khi chưa có sự đồng ý bằng văn bản của tác giả.

*Tác giả: [Vũ Bùi (huyvubui1609)](https://github.com/huyvubui1609)*

