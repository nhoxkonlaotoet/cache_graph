# Cache Graph

[English](README.md) | [Tiếng Việt](README.vi.md)

Cache Graph là bộ nhớ đệm HTTP response cho Flutter/Dio, hoạt động qua interceptor. Module lưu response của các GET được chọn vào SQLite và dùng quan hệ giữa API ghi với API GET để vô hiệu hóa cache liên quan sau khi thao tác ghi thành công.

## Tính năng

- Cấu hình cache GET theo endpoint, TTL và scope. Có thể liệt kê từng path hoặc dùng `paths: ["*"]` cho mọi GET. Rule path cụ thể được ưu tiên hơn rule wildcard.
- Trả response còn hiệu lực trong cache trước khi gửi request ra mạng.
- Dùng entry đã được đánh dấu stale khi lỗi kết nối hoặc HTTP `502`/`503`, nếu entry đó cho phép stale fallback.
- Vô hiệu hóa cache GET liên quan sau khi `POST`, `PUT`, `PATCH` hoặc `DELETE` thành công. Quan hệ có thể lọc theo request body bằng biểu thức chính quy và tự tải lại trong nền.
- Làm mới cache được dùng thường xuyên trong nền sau ba lần hit cùng một request key trong vòng một phút.
- Tách database SQLite theo ID truyền vào `ApiCache.openDatabase` và nhận cấu hình qua callback để có thể cập nhật trong lúc app chạy.

## Quy tắc cache

Mỗi `ApiCacheConfig` định nghĩa `paths`, `scope`, TTL tùy chọn và `allowStale`:

| Scope | Khi nào entry còn hiệu lực |
| --- | --- |
| `time` | Còn trong TTL dương. Đây là scope mặc định. |
| `appSession` | Thuộc phiên app hiện tại; TTL tùy chọn có thể làm entry hết hạn sớm hơn. |
| `loginSession` | Thuộc phiên đăng nhập hiện tại; TTL tùy chọn có thể làm entry hết hạn sớm hơn. |

TTL có thể khai báo bằng `ttlSeconds`, `ttlMinutes` hoặc `ttlHours`. Nếu khai báo nhiều trường, parser lấy trường đầu tiên theo thứ tự đó. Entry cũng phải mới hơn mốc `clearBefore` nếu callback này trả về một ngày giờ.

`paths` khớp với phần path của URL, không tính query parameter. `paths: ["*"]` là rule dự phòng cho mọi GET. Nếu cả rule wildcard và rule path cụ thể cùng khớp, rule path cụ thể được chọn.

Có thể mã hóa response body khi lưu bằng AES-256-GCM: truyền `encryptionKey: () => key` (32 byte, ví dụ sinh một lần và giữ trong keystore của hệ điều hành) vào `ApiCache.configure`. Entry ghi khi chưa có khóa hoặc bằng khóa khác được coi là cache miss và được ghi lại ở response kế tiếp. Path, ngày giờ và các cờ vẫn đọc được, chỉ phần body được mã hóa.

Mặc định chỉ GET được cache. Với API chỉ đọc nhưng dùng method khác, ví dụ `POST` tìm kiếm có body JSON, thêm `allowNonGet: true` (hoặc `allow_non_get`) vào rule có path cụ thể. Cache key của request này gồm cả method và request body. Rule wildcard không bao giờ áp dụng cho request khác GET; các request này không kích hoạt vô hiệu hóa theo quan hệ và entry của chúng không được làm mới trong nền: khi đã bị đánh dấu cũ, request kế tiếp sẽ gọi mạng.

## Luồng request

```mermaid
flowchart TD
    A[App gửi request] --> B{Phương thức}
    B -->|GET| C[ReadCacheInterceptor kiểm tra rule và SQLite]
    C -->|Cache hợp lệ| D[Trả response từ cache]
    C -->|Không có cache| E[Gọi API]
    E -->|GET thành công| F[WriteCacheInterceptor lưu response]
    E -->|Lỗi kết nối hoặc 502/503| G[StaleCacheInterceptor tìm stale fallback]
    G -->|Có entry cho phép stale| H[Trả response từ cache]
    G -->|Không có entry| I[Chuyển lỗi cho app]
    B -->|POST / PUT / PATCH / DELETE| J[Gọi API]
    J -->|Response thành công| K[Tìm các GET liên quan]
    K --> L[Đánh dấu soft-delete các entry]
    L --> M{Bật refetch?}
    M -->|Có| N[Tải lại trong nền]
```

Một cache hit cũng có thể kích hoạt làm mới trong nền khi đạt ngưỡng số lần hit. Request hiện tại vẫn nhận response từ cache. Việc vô hiệu hóa chạy bất đồng bộ sau response ghi thành công; entry đã soft-delete không được dùng cho GET thông thường hoặc stale fallback.

## Tích hợp

API dành cho app là `ApiCache` trong `lib/api_cache.dart`:

1. Gọi `ApiCache.configure(...)` để cung cấp các getter động `isEnabled`, `configs`, `relationships`, `clearBefore`, cùng callback `reFetch` và logging nếu cần.
2. Thêm `ApiCache.readCacheInterceptor`, `ApiCache.writeCacheInterceptor` và `ApiCache.staleCacheInterceptor` vào Dio theo thứ tự đó. Có thể đặt các interceptor khác của app xen giữa khi cần.
3. Sau khi đăng nhập, gọi `ApiCache.startLoginSession()` và `await ApiCache.openDatabase(id: userId)`.
4. Khi cấu hình relationships thay đổi, gọi `await ApiCache.updateApiCacheRelationshipsDatabase()` để nạp lại bảng quan hệ trong SQLite.
5. Khi đăng xuất, gọi `await ApiCache.closeDatabase()`.

`ApiCacheDelegate`, các class database và các class session/startup là chi tiết nội bộ của module.

## Ví dụ và sơ đồ

- [`example/`](example/README.md): app Flutter chạy được với Dio API giả, SQLite cache và giao diện Anh/Việt.
- [`example/example.md`](example/example.md): đoạn mã tích hợp Dio ngắn gọn.
- [`config_sample/1_cache_config_simple.json`](config_sample/1_cache_config_simple.json): rule wildcard cho mọi GET.
- [`config_sample/2_cache_config_explicit_paths.json`](config_sample/2_cache_config_explicit_paths.json): path cụ thể, nhiều scope và quan hệ vô hiệu hóa cache.
- [`doc/cache_graph_flow_raw_vi.txt`](doc/cache_graph_flow_raw_vi.txt): luồng chi tiết bằng tiếng Việt dạng text.
- [`doc/cache_graph_flow_vi.png`](doc/cache_graph_flow_vi.png): sơ đồ luồng tiếng Việt.

Các file JSON chỉ là ví dụ. Code hiện tại nhận cấu hình qua callback `ApiCache.configure(...)` và chưa tự đọc các file này.
