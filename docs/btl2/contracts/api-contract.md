# API Contract – BTL2 CO2013 (bản nháp v0)

**Trạng thái:** bản nháp ngày 07/12/2026, 2B soạn theo đề nghị của nhóm. Theo blueprint, file này thuộc **3A**: 3A duyệt, sửa, nâng lên v1 và đứng tên. Sau khi 3A chốt v1, chỉ 3A được sửa, có ghi lại thay đổi và báo cả nhóm.

## 1. Công nghệ đã chốt

| Tầng | Người | Công nghệ | Cổng khi chạy local |
|---|---|---|---|
| Backend | 3A | Node.js 20 LTS, Express 4, thư viện `mssql` | 3001 |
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
    routes/
      danhMuc.js  sanPham.js  khachHang.js
      phienBan.js thongKe.js  donHang.js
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
DB_SERVER=localhost
DB_PORT=1433
DB_NAME=CO2013_BTL2
DB_USER=btl2_app
DB_PASSWORD=
DB_TRUST_CERT=true
PORT=3001
```

Thư viện `mssql` đăng nhập bằng tài khoản SQL (SQL Server Authentication) dễ nhất. Trên máy mỗi người, bật chế độ "SQL Server and Windows Authentication mode", tạo login `btl2_app` có quyền `db_owner` trên CSDL của nhóm, rồi ghi mật khẩu vào `.env` của mình.

## 3. Quy ước chung

- **Tên trường trong JSON giữ đúng tên tham số SP (bỏ `@`) và tên cột SQL**, ví dụ `MaPhienBan`, `GiaBanHienTai`, `TuNgay`. Cả nhóm dùng một bộ tên duy nhất, không ai phải dịch tên qua lại.
- Ngày dạng `YYYY-MM-DD`. Tiền là số nguyên đồng. Dung tích, khối lượng là số thập phân.
- Tham số tùy chọn bỏ trống thì backend truyền `NULL` cho SP. Chuỗi rỗng `""` cũng được coi là `NULL`.
- Backend chỉ được ghi dữ liệu qua 3 SP của mục 2.1. Không có câu `INSERT`, `UPDATE`, `DELETE` nào viết trong backend.
- Danh sách chính (màn hình 3.2) và thống kê (3.3) lấy qua SP. Riêng các API tra cứu cho ô chọn (danh mục, sản phẩm, khách hàng) được dùng `SELECT` đọc thẳng, vì đó chỉ là dữ liệu cho ô chọn chứ không phải danh sách mà đề chấm.

## 4. Quy ước lỗi

| Trường hợp | HTTP | Thân phản hồi | Frontend làm gì |
|---|---|---|---|
| SP báo `THROW` mã 50000–59999 (lỗi nghiệp vụ, ví dụ 52013, 53011) | 400 | `{"maLoi": 53011, "thongBao": "Ngày bắt đầu … sau ngày kết thúc …"}` | Hiện nguyên văn `thongBao` |
| Lỗi ràng buộc của SQL Server (547 khóa ngoại/CHECK, 2627 trùng khóa) | 409 | `{"maLoi": 547, "thongBao": "Dữ liệu vi phạm ràng buộc của CSDL."}` | Hiện `thongBao` |
| Tham số sai kiểu, bị backend chặn trước khi gọi SQL | 400 | `{"maLoi": 55000, "thongBao": "GiaBanHienTai phải là số nguyên dương."}` | Hiện `thongBao` |
| Lỗi khác (mất kết nối DB…) | 500 | `{"maLoi": 0, "thongBao": "Lỗi máy chủ, thử lại sau."}` | Hiện `thongBao`, ghi lỗi vào console |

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

### Kết quả của A9 và A10

- **A9:** hàm trả chuỗi. Nếu chuỗi bắt đầu bằng `LỖI:`, backend trả **400** `{"maLoi": 54000, "thongBao": "<chuỗi sau LỖI:>"}`; ngược lại trả 200.
- **A10:** hàm trả số. Số không âm thì trả 200, `ThongBao` là `null`. Số âm thì backend dịch theo bảng của 3B trong sql-contract (−1 đơn không tồn tại, −2 đơn chưa ở trạng thái Đã hủy, −3 còn giao dịch đang chờ) và trả **400** `{"maLoi": -2, "thongBao": "Đơn DH0003 chưa ở trạng thái Đã hủy."}`.

## 6. Mẫu gọi SP trong backend

```js
const sql = require('mssql');
const { pool } = require('../db');

router.get('/ban-chay', async (req, res, next) => {
  try {
    const q = req.query;
    const r = await (await pool).request()
      .input('TuNgay', sql.Date, q.TuNgay || null)
      .input('DenNgay', sql.Date, q.DenNgay || null)
      .input('MaDanhMuc', sql.NVarChar(20), q.MaDanhMuc || null)
      .input('SoLuongToiThieu', sql.Int, q.SoLuongToiThieu === undefined || q.SoLuongToiThieu === '' ? null : Number(q.SoLuongToiThieu))
      .execute('dbo.sp_ThongKeBanChay');
    res.json(r.recordset);
  } catch (e) {
    next(e);
  }
});
```

```js
module.exports = (e, req, res, next) => {
  const so = e.number ?? e.originalError?.info?.number;
  if (so >= 50000 && so <= 59999) return res.status(400).json({ maLoi: so, thongBao: e.message });
  if (so === 547 || so === 2627 || so === 2601) return res.status(409).json({ maLoi: so, thongBao: 'Dữ liệu vi phạm ràng buộc của CSDL.' });
  console.error(e);
  res.status(500).json({ maLoi: 0, thongBao: 'Lỗi máy chủ, thử lại sau.' });
};
```

## 7. Frontend kiểm tra trước khi gọi API

Kiểm tra trước ở frontend chỉ để báo lỗi sớm. SP vẫn là nơi kiểm tra cuối cùng, nên frontend vẫn phải hiển thị lỗi 400 trả về.

| Màn hình | Kiểm tra |
|---|---|
| 3.1 | Đủ các trường bắt buộc; giá là số nguyên > 0. Chọn sản phẩm đồ uống thì hiện ô dung tích (> 0) và ẩn ô khối lượng; chọn topping thì ngược lại |
| 3.2 | Giá từ ≤ giá đến; xóa thì hỏi xác nhận trước; nút Xóa mờ khi `CoTheXoa = 0` |
| 3.3 Bán chạy | Từ ngày ≤ đến ngày; số lượng tối thiểu là số nguyên ≥ 0 |
| 3.3 Hạng khách | Năm là số có 4 chữ số |

## 8. Chạy thử local

1. Dựng CSDL bằng `database/run_all.sql`. Trước khi 2C, 3A, 3B có đủ file thì dùng `database/run_tich_hop_standalone.sql`.
2. `cd backend`, `npm install`, chép `.env.example` thành `.env` và điền mật khẩu, rồi `npm run dev`.
3. `cd frontend`, `npm install`, `npm run dev`, mở `http://localhost:5173`.

## Lịch sử thay đổi

| Phiên bản | Ngày | Người | Thay đổi |
|---|---|---|---|
| v0 | 07/12/2026 | 2B soạn nháp | Bản đầu, chờ 3A duyệt |
