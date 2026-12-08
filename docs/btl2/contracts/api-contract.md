# API Contract – BTL2 CO2013 (v1)

**Trạng thái.** Phiên bản v1 của 3A mô tả giao diện backend đã triển khai. API hoàn tiền cần `fn_SoTienConPhaiHoan` của 3B trên CSDL. Phần chạy cùng frontend sẽ được xác nhận khi 3B tích hợp.

## 1. Công nghệ đã chốt

| Tầng | Người | Công nghệ | Cổng khi chạy local |
|---|---|---|---|
| Backend | 3A | Node.js 24 LTS, Express 4, thư viện `mssql` | 3001 |
| Frontend | 3B | React 18 + Vite | 5173 |
| CSDL | 1A (dựng) | SQL Server, CSDL dựng bằng `database/run_all.sql` | 1433 |

Frontend **không** nối thẳng vào SQL Server. Mọi dữ liệu đi theo đường: trình duyệt → `fetch('/api/...')` → backend → `EXEC` SP hoặc `SELECT` hàm → SQL Server. Khi chạy dev, Vite chuyển tiếp mọi đường dẫn `/api` sang `http://localhost:3001` (cấu hình `server.proxy` trong `vite.config.js`), nên không cần xử lý CORS.

## 2. Cấu trúc thư mục

```
backend/                      3A
  package.json
  .gitignore                  (node_modules/ và .env)
  .env.example                (commit file này, không commit .env)
  src/
    server.js                 khởi động Express, gắn các router
    db.js                     tạo connection pool từ .env
    loi.js                    chuyển lỗi SQL thành JSON theo mục 4
    tham-so.js                chuẩn hóa và kiểm tra tham số HTTP
    routes/
      tra-cuu.js              danh mục, sản phẩm, khách hàng
      phien-ban.js            danh sách và CRUD phiên bản
      bao-cao.js              bán chạy, hạng khách, hoàn tiền
frontend/                     3B
  package.json
  .gitignore                  (node_modules/ và dist/)
  vite.config.js
  src/
    api.js                    mọi lời gọi fetch nằm ở đây
    pages/
      DanhSachPhienBan.jsx    màn hình 3.2
      FormPhienBan.jsx        màn hình 3.1 (dùng chung thêm và sửa)
      BaoCao.jsx              màn hình 3.3 (3 khung)
```

**`backend/.env.example`:**

```
DB_SERVER=127.0.0.1
DB_PORT=1433
DB_NAME=CO2013_BTL2_Coffee_B2C
DB_USER=btl2_app
DB_PASSWORD=
DB_TRUST_CERT=true
PORT=3001
```

Backend dùng tài khoản SQL Server có quyền đọc bảng tra cứu và `EXECUTE` các SP/hàm được gọi. Tên CSDL mặc định đi với `run_all.sql`. Khi dùng gói SQL dev, điền tên database dev vào `.env`. Xem [hướng dẫn BE](../../../backend/README.md) để chạy local.

## 3. Quy ước chung

- **Tên trường trong JSON giữ đúng tên tham số SP (bỏ `@`) và tên cột SQL**, ví dụ `MaPhienBan`, `GiaBanHienTai`, `TuNgay`. Cả nhóm dùng một bộ tên duy nhất, không ai phải dịch tên qua lại.
- Ngày dạng `YYYY-MM-DD`. Tiền là số nguyên đồng trong phạm vi số nguyên an toàn của JavaScript (trị tuyệt đối tối đa `9007199254740991`). Dung tích, khối lượng là số thập phân với tối đa hai chữ số lẻ.
- Chuỗi bộ lọc bỏ khoảng trắng hai đầu. Bộ lọc trống truyền `NULL`. A4 mặc định sắp xếp theo `Ten` và `ASC`. Với A8, `SoLuongToiThieu` bỏ trống mặc định là `1`. Gửi `0` nếu muốn chọn ngưỡng 0.
- Backend chỉ được ghi dữ liệu qua 3 SP của mục 2.1. Không có câu `INSERT`, `UPDATE`, `DELETE` nào viết trong backend.
- Danh sách chính (màn hình 3.2) và thống kê (3.3) lấy qua SP. Riêng các API tra cứu cho ô chọn (danh mục, sản phẩm, khách hàng) được dùng `SELECT` đọc thẳng, vì đó chỉ là dữ liệu cho ô chọn chứ không phải danh sách mà đề chấm.

## 4. Quy ước lỗi

| Trường hợp | HTTP | Thân phản hồi | Frontend làm gì |
|---|---|---|---|
| SP báo `THROW` mã 50000–59999 (lỗi nghiệp vụ, ví dụ 52013, 53011) | 400 | `{"maLoi": 53011, "thongBao": "Ngày bắt đầu … sau ngày kết thúc …"}` | Hiện nguyên văn `thongBao` |
| Lỗi ràng buộc của SQL Server (547 khóa ngoại/CHECK, 2627 trùng khóa) | 409 | `{"maLoi": 547, "thongBao": "Dữ liệu vi phạm ràng buộc của CSDL."}` | Hiện `thongBao` |
| Tham số sai kiểu, bị backend chặn trước khi gọi SQL | 400 | `{"maLoi": 55000, "thongBao": "TuNgay phải là ngày hợp lệ theo định dạng YYYY-MM-DD."}` | Hiện `thongBao` |
| Chức năng hoàn tiền chưa có hàm SQL khả dụng | 503 | `{"maLoi": 0, "thongBao": "Chức năng tra số tiền hoàn chưa sẵn sàng."}` | Hiện `thongBao` |
| Lỗi khác (mất kết nối DB…) | 500 | `{"maLoi": 0, "thongBao": "Lỗi máy chủ, thử lại sau."}` | Hiện `thongBao` |

Câu báo lỗi trong SP đã là tiếng Việt hoàn chỉnh, nên backend **không viết lại**. Mã lỗi theo dải của từng người (51xxx 1A, 52xxx 2A, 53xxx 2B, 54xxx 2C, 55xxx 3A) giúp biết lỗi thuộc phần nào.

## 5. Danh sách API

| # | Phương thức và đường dẫn | Gọi tới | Thành công | Màn hình |
|---|---|---|---|---|
| A1 | `GET /api/danh-muc` | `SELECT MaDanhMuc, TenDanhMuc, MaDanhMucCha FROM DANH_MUC` | 200, mảng | 3.2, 3.3 (ô chọn danh mục) |
| A2 | `GET /api/san-pham` | `SELECT` sản phẩm kèm `LoaiSanPham` (Đồ uống/Topping) và `TrangThaiKinhDoanh` | 200, mảng | 3.1 (ô chọn sản phẩm) |
| A3 | `GET /api/khach-hang` | `SELECT` từ `KHACH_HANG` nối `NGUOI_DUNG`: `MaNguoiDung`, `Ho`, `TenGoi`, `NgayBatDau` | 200, mảng | 3.3 (ô chọn khách) |
| A4 | `GET /api/phien-ban?TuKhoa&MaDanhMuc&GiaTu&GiaDen&TrangThaiKhaDung&SapXepTheo&Chieu` | `EXEC dbo.sp_DanhSachPhienBan` (3A, mục 2.3 SP1) | 200, mảng có cột `CoTheXoa` | 3.2 |
| A5 | `POST /api/phien-ban` | `EXEC dbo.sp_ThemPhienBan` (2A) | 201, `{"MaPhienBan": "PB021"}` | 3.1 |
| A6 | `PUT /api/phien-ban/:MaPhienBan` | `EXEC dbo.sp_SuaPhienBan` (2A) | 200, `{"MaPhienBan": "PB021"}` | 3.1 |
| A7 | `DELETE /api/phien-ban/:MaPhienBan` | `EXEC dbo.sp_XoaPhienBan` (2A) | 204, không có thân | 3.2 |
| A8 | `GET /api/thong-ke/ban-chay?TuNgay&DenNgay&MaDanhMuc&SoLuongToiThieu` | `EXEC dbo.sp_ThongKeBanChay` (2B, mục 2.3 SP2) | 200, mảng | 3.3 (khung Bán chạy) |
| A9 | `GET /api/khach-hang/:MaKhachHang/xep-hang?Nam` | `SELECT dbo.fn_XepHangKhachHang(@MaKhachHang, @Nam)` (2C); `MaKhachHang` là `MaNguoiDung` của khách | 200, `{"XepHang": "Vàng"}` | 3.3 (khung Hạng khách hàng) |
| A10 | `GET /api/don-hang/:MaDonHang/so-tien-hoan` | `SELECT dbo.fn_SoTienConPhaiHoan(@MaDonHang)` (3B) | 200, `{"SoTienConPhaiHoan": 87000, "ThongBao": null}` | 3.3 (khung Hoàn tiền) |

### Thân yêu cầu của A5 và A6

Trùng tên và kiểu với tham số của `sp_ThemPhienBan` và `sp_SuaPhienBan` (2A). Ở A6, `MaPhienBan` lấy từ đường dẫn.

| Trường | Kiểu SQL | Bắt buộc | Ghi chú |
|---|---|---|---|
| `MaPhienBan` | NVARCHAR | Có (A5) | |
| `MaSanPham` | NVARCHAR | Có | |
| `TenPhienBan` | NVARCHAR | Có | |
| `GiaBanHienTai` | DECIMAL(19,0) | Có | > 0 |
| `TrangThaiKhaDung` | NVARCHAR | Có | `Đang bán`, `Tạm hết`, `Không khả dụng` |
| `DungTichMl` | DECIMAL(9,2) | Đồ uống: có; topping: để `null` | |
| `KhoiLuongG` | DECIMAL(9,2) | Không | Chỉ topping mới được nhập |

### Kết quả của A8

Mỗi phần tử có các cột `XepHang`, `MaSanPham`, `TenSanPham`, `TenDanhMuc`, `LoaiSanPham`, `SoDon`, `TongSoLuong`, `DoanhThu`, `DonGiaBinhQuan`. Chi tiết và mã lỗi 53011–53013 xem `docs/btl2/contributions/2b.md`, mục 3.

### Kết quả của A4

Mỗi phần tử có `MaPhienBan`, `MaSanPham`, `TenSanPham`, `TenPhienBan`, `MaDanhMuc`, `TenDanhMuc`, `GiaBanHienTai`, `TrangThaiKhaDung`, `DungTichMl`, `KhoiLuongG`, `LoaiSanPham` và `CoTheXoa`. `CoTheXoa` là boolean. `false` nghĩa là phiên bản có tham chiếu đơn/giỏ. Với `true`, SP xóa vẫn có thể trả `52015` nếu đây là phiên bản cuối.

Từ khóa tìm theo nghĩa đen trên tên sản phẩm hoặc tên phiên bản. Chọn danh mục cha lấy cả các cấp con. `SapXepTheo` nhận `Ten`, `Gia`, `DanhMuc`, còn `Chieu` nhận `ASC`, `DESC`. Khi bằng nhau ở cột sắp xếp, dùng `MaPhienBan` tăng dần. Các lỗi nghiệp vụ gồm `55001` (khoảng giá), `55002` (cột sắp xếp), `55003` (chiều sắp xếp), `55004` (trạng thái) và `55005` (danh mục không tồn tại).

### Kết quả của A9 và A10

- **A9:** hàm trả chuỗi. Nếu chuỗi bắt đầu bằng `LỖI:`, backend trả **400** `{"maLoi": 54000, "thongBao": "<chuỗi sau LỖI:>"}`; ngược lại trả 200.
- **A10:** hàm trả số. Số không âm thì trả 200, `ThongBao` là `null`. Số âm thì backend dịch theo bảng của 3B trong sql-contract (−1 đơn không tồn tại, −2 đơn chưa ở trạng thái Đã hủy, −3 còn giao dịch đang chờ) và trả **400** `{"maLoi": -2, "thongBao": "Đơn DH0003 chưa ở trạng thái Đã hủy."}`.

## 6. Cách BE gọi SQL

BE dùng `request.input` với kiểu SQL rõ ràng. Xem [route phiên bản](../../../backend/src/routes/phien-ban.js), [route báo cáo](../../../backend/src/routes/bao-cao.js) và [bộ chuyển lỗi HTTP](../../../backend/src/loi.js).

## 7. Frontend kiểm tra trước khi gọi API

Kiểm tra trước ở frontend chỉ để báo lỗi sớm. SP vẫn là nơi kiểm tra cuối cùng, nên frontend vẫn phải hiển thị lỗi 400 trả về.

| Màn hình | Kiểm tra |
|---|---|
| 3.1 | Đủ các trường bắt buộc; giá là số nguyên > 0. Chọn sản phẩm đồ uống thì hiện ô dung tích (> 0) và ẩn ô khối lượng; chọn topping thì ngược lại |
| 3.2 | Giá từ ≤ giá đến; xóa thì hỏi xác nhận trước; nút Xóa mờ khi `CoTheXoa` là `false` |
| 3.3 Bán chạy | Từ ngày ≤ đến ngày; số lượng tối thiểu là số nguyên ≥ 0 |
| 3.3 Hạng khách | Năm là số có 4 chữ số |

## 8. Chạy thử local

1. Dùng các bước dựng DB, cấu hình và chạy BE trong [hướng dẫn BE](../../../backend/README.md).
2. Khi đã có frontend, chạy nó ở cổng 5173 và giữ proxy `/api` trỏ tới BE ở cổng 3001.

## Lịch sử thay đổi

| Phiên bản | Ngày | Người | Thay đổi |
|---|---|---|---|
| v0 | 07/12/2026 | 2B soạn nháp | Bản đầu, chờ 3A duyệt |
| v1 | 08/12/2026 | 3A | Chốt định dạng API, lỗi, dữ liệu A4 và mặc định A4/A8 theo mã BE. |
