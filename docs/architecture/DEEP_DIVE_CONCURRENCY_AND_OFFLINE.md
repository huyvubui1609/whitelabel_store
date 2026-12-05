# Kiến Trúc Chuyên Sâu: Xử Lý Tải Đồng Thời & Offline-First (Deep Dive) 🔬

Tài liệu này phân tích chi tiết hai bài toán kỹ thuật phức tạp nhất trong hệ thống **White-Label Store Platform**:
1. **Kiến trúc dữ liệu Offline-First (Drift SQLite + Supabase Sync)**
2. **Kiểm soát giao dịch đồng thời cao (High-Concurrency Flash Sale) & Phòng chống Deadlock**

---

## 1. Kiến Trúc Offline-First: Zero-Data-Loss

Trong môi trường bán lẻ thực tế (F&B, tạp hóa, hội chợ), kết nối mạng của thiết bị di động và máy POS thường xuyên bị chập chờn hoặc mất hẳn. 

```mermaid
flowchart TD
    UI["Flutter Presentation Layer<br/>(Storefront / POS)"] --> Service["StoreService Contract"]
    Service --> Router{"Network Status / Config"}
    
    Router -->|Online & Configured| SupabaseService["SupabaseStoreService<br/>(PostgreSQL + RLS + Realtime)"]
    Router -->|Offline or Fallback| DriftService["DriftStoreService<br/>(Local SQLite Engine)"]
    
    SupabaseService -.->|Background Sync / Fallback| DriftService
    DriftService --> SQLite[("drift_store.sqlite<br/>Indexed Tables: Products, Orders, Items")]
    SupabaseService --> Postgres[("Supabase Cloud DB<br/>Row-Level Security")]
```

### Cơ chế hoạt động:
* **Tầng trừu tượng `StoreService`:** Tách biệt hoàn toàn mã nguồn giao diện khỏi hệ cơ sở dữ liệu. UI chỉ tương tác qua Stream và Future của `StoreService`.
* **Cơ chế Fallback thông minh:** Khi phát hiện mất kết nối mạng hoặc Supabase chưa được cấu hình, `SupabaseStoreService` tự động chuyển tiếp toàn bộ tác vụ (đọc catalog, thêm giỏ hàng, tạo đơn hàng) sang `DriftStoreService`.
* **Zero-Downtime POS:** Nhân viên thu ngân vẫn tạo đơn và in hóa đơn bình thường ngay cả khi cáp mạng bị đứt.

---

## 2. Bài Toán Tải Đồng Thời & Chống Deadlock (Flash Sale Concurrency)

### Vấn đề:
Khi 1,000 khách hàng cùng bấm thanh toán cho 1 sản phẩm có tồn kho duy nhất:
1. **Race Condition:** Nhiều giao dịch đọc thấy `stock_quantity = 1` cùng lúc, dẫn tới bán âm tồn kho (Overselling).
2. **Deadlock:** Khách A mua sản phẩm [1, 2] trong khi Khách B mua sản phẩm [2, 1]. Nếu khóa dòng theo thứ tự ngẫu nhiên, hai giao dịch sẽ khóa chéo lẫn nhau và bị Postgres hủy bỏ (`deadlock detected`).

```mermaid
sequenceDiagram
    autonumber
    actor ClientA as Khách hàng A (Mua Item 1, 2)
    actor ClientB as Khách hàng B (Mua Item 2, 1)
    participant RPC as Postgres RPC (create_order_with_items)
    participant DB as Bảng Products (PostgreSQL)

    Note over RPC,DB: Thuật toán: Sắp xếp thứ tự ID tăng dần trước khi khóa dòng
    ClientA->>RPC: Giao dịch A bắt đầu
    ClientB->>RPC: Giao dịch B bắt đầu
    
    RPC->>DB: Khóa Sản phẩm 1 (SELECT FOR UPDATE WHERE id = 1) -> Khách A giữ khóa
    RPC->>DB: Khách B cũng muốn khóa Sản phẩm 1 trước -> B phải đợi A!
    Note over ClientB,DB: Khách B xếp hàng chờ Khách A hoàn tất, loại trừ Deadlock chéo!
    
    RPC->>DB: Khách A kiểm tra tồn kho & trừ stock (Item 1, Item 2)
    RPC-->>ClientA: Đặt hàng thành công
    
    Note over ClientB,DB: Khóa giải phóng -> Khách B được phục vụ
    RPC->>DB: Khách B đọc thấy Item 1 đã hết kho (stock = 0)
    RPC-->>ClientB: Trả về lỗi: "Sản phẩm đã hết hàng!"
```

### Giải pháp kỹ thuật:
1. **Strict Ordering Lock (`ORDER BY product_id ASC FOR UPDATE`):**
   Trong Stored Procedure `create_order_with_items`, mọi ID sản phẩm trong giỏ hàng đều được sắp xếp theo thứ tự từ điển trước khi gọi lệnh khóa `FOR UPDATE`. Bằng cách này, mọi transaction đều yêu cầu khóa tài nguyên theo đúng một chiều, triệt tiêu 100% khả năng xảy ra chu trình chờ đợi vòng tròn (Circular Wait - điều kiện tiên quyết gây ra Deadlock).
2. **Atomic Inventory Decrement:**
   Kiểm tra số lượng tồn kho và cập nhật trừ kho diễn ra trong cùng một transaction nguyên tử cấp độ cơ sở dữ liệu.
3. **Idempotency Key (`x-idempotency-key`):**
   Khi mạng di động rớt gói giữa chừng (Client tưởng timeout nhưng Server đã trừ kho), Client retry lại cùng `idempotency_key` sẽ nhận lại đơn hàng cũ thay vì tạo đơn trùng lặp hay trừ kho hai lần.
