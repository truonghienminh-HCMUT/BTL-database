# API Contract – BTL2 CO2013 (v1.1)

**Trạng thái.** Mục 1–8 mô tả A1–A10 của BTL2. Mục 9 là giao diện để FE và BE triển khai các tính năng bán hàng mới. FE có thể tạo mock theo mục 9 trong thời gian BE xây dựng endpoint. [Thiết kế nghiệp vụ](thiet-ke-ban-hang.md)

## 1. Công nghệ đã chốt

| Tầng | Người | Công nghệ | Cổng khi chạy local |
|---|---|---|---|
| Backend | 3A | Node.js 24 LTS, Express 4, thư viện `mssql` | 3001 |
| Frontend | 3B | React + TypeScript + Vite | 5173 |
| CSDL | 1A (dựng) | SQL Server, CSDL dựng bằng `database/run_all.sql` | 1433 |

Frontend gọi `/api` qua Axios. Backend kết nối SQL Server, gọi SP hoặc truy vấn dữ liệu theo từng endpoint. Khi chạy dev, Vite chuyển tiếp `/api` sang `http://localhost:3001` theo cấu hình `server.proxy` trong `vite.config.ts`.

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
  vite.config.ts
  src/
    lib/api-client.ts         Axios, proxy /api và chuẩn hóa lỗi
    features/
      storefront/             thực đơn
      variants/               màn hình 3.1 và 3.2
      reports/                màn hình 3.3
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
- A5–A7 ghi qua ba SP của mục 2.1. Các thao tác ghi của phần bán hàng dùng các SP nghiệp vụ tương ứng.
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

Mỗi phần tử có `MaPhienBan`, `MaSanPham`, `TenSanPham`, `TenPhienBan`, `MaDanhMuc`, `TenDanhMuc`, `GiaBanHienTai`, `TrangThaiKhaDung`, `DungTichMl`, `KhoiLuongG`, `LoaiSanPham` và `CoTheXoa`. Danh sách bỏ qua phiên bản đã xóa mềm. `CoTheXoa` là boolean cho biết phiên bản đủ điều kiện xóa hẳn tại thời điểm truy vấn.

A7 nhận tùy chọn `{ XacNhan: string }` là tên sản phẩm. Sau khi xác nhận khớp, backend truyền `@XoaMem=1` vào `sp_XoaPhienBan`. Thủ tục xóa hẳn phiên bản chưa được dùng nếu sản phẩm còn phiên bản khác. Nếu phiên bản có tham chiếu đơn hoặc giỏ, thủ tục gỡ các dòng liên quan khỏi giỏ hoạt động và ẩn phiên bản, đồng thời giữ lịch sử. Trường hợp chưa được dùng và là phiên bản cuối vẫn trả `52015`.

Từ khóa tìm theo nghĩa đen trên tên sản phẩm hoặc tên phiên bản. Chọn danh mục cha lấy cả các cấp con. `SapXepTheo` nhận `Ten`, `Gia`, `DanhMuc`, còn `Chieu` nhận `ASC`, `DESC`. Khi bằng nhau ở cột sắp xếp, dùng `MaPhienBan` tăng dần. Các lỗi nghiệp vụ gồm `55001` (khoảng giá), `55002` (cột sắp xếp), `55003` (chiều sắp xếp), `55004` (trạng thái) và `55005` (danh mục không tồn tại).

### Kết quả của A10
- **A10:** hàm trả số. Số không âm thì trả 200, `ThongBao` là `null`. Số âm thì backend dịch theo bảng của 3B trong sql-contract (−1 đơn không tồn tại, −2 đơn chưa ở trạng thái Đã hủy, −3 còn giao dịch đang chờ) và trả **400** `{"maLoi": -2, "thongBao": "Đơn DH0003 chưa ở trạng thái Đã hủy."}`.

## 6. Cách BE gọi SQL

BE dùng `request.input` với kiểu SQL rõ ràng. Xem [route phiên bản](../../../backend/src/routes/phien-ban.js), [route báo cáo](../../../backend/src/routes/bao-cao.js) và [bộ chuyển lỗi HTTP](../../../backend/src/loi.js).

## 7. Frontend kiểm tra trước khi gọi API

Kiểm tra trước ở frontend chỉ để báo lỗi sớm. SP vẫn là nơi kiểm tra cuối cùng, nên frontend vẫn phải hiển thị lỗi 400 trả về.

| Màn hình | Kiểm tra |
|---|---|
| 3.1 | Đủ các trường bắt buộc; giá là số nguyên > 0. Chọn sản phẩm đồ uống thì hiện ô dung tích (> 0) và ẩn ô khối lượng; chọn topping thì ngược lại |
| 3.2 | Giá từ ≤ giá đến; nhập lại tên sản phẩm trước khi xóa phiên bản; hiển thị lỗi từ thủ tục nếu thao tác bị chặn |
| 3.3 Bán chạy | Từ ngày ≤ đến ngày; số lượng tối thiểu là số nguyên ≥ 0 |

## 8. Chạy thử local

1. Dùng các bước dựng DB, cấu hình và chạy BE trong [hướng dẫn BE](../../../backend/README.md).
2. Chạy frontend ở cổng 5173 với `VITE_API_BASE_URL=/api`. Vite chuyển tiếp `/api` tới BE ở cổng 3001.

## 9. API bán hàng cho FE và BE

Các đường dẫn ở mục này tính từ **`/api/ban-hang`**. Ví dụ, `GET /thuc-don` được gọi bằng `api.get('/ban-hang/thuc-don')` khi Axios có `baseURL: '/api'`. Body và kết quả dùng JSON. Trả đối tượng hoặc mảng theo kiểu ghi trong bảng. `204` có thân rỗng. [Quy tắc dữ liệu SQL](schema-contract.md)

### 9.1. Quy ước dùng chung

- `Ma...` là chuỗi. Mã nội bộ dùng tối đa 20 ký tự, trừ trường có giới hạn riêng như `MaVanDon` (40) hoặc `MaXacNhanGia` (token do BE phát). Mã trong ví dụ có thể thay bằng mã từ dữ liệu thật.
- Tiền là số nguyên đồng trong phạm vi số nguyên an toàn của JavaScript. `SoLuong`, `STTDong`, `Trang`, `KichThuoc` là số nguyên dương. Ngày dùng `YYYY-MM-DD`. Thời điểm dùng ISO 8601 có múi giờ. Bộ lọc ngày tính cả ngày bắt đầu và ngày kết thúc theo giờ Việt Nam.
- Thuộc tính có `?` có thể bỏ. Với `PATCH`, bỏ thuộc tính giữ giá trị hiện tại. Gửi `null` chỉ để xóa trường cho phép `null`. Với `PUT`, gửi đủ các trường bắt buộc của đối tượng. Phản hồi dùng mảng rỗng cho danh sách không có phần tử và `null` cho giá trị vắng mặt.
- Endpoint ghi nhận đối tượng theo phiên đăng nhập. FE không gửi `MaKhachHang`, `MaQTV`, số tiền giao dịch hay trạng thái thanh toán làm dữ liệu quyết định. BE lấy quyền từ tài khoản hoạt động, quyền QTV còn hiệu lực và dữ liệu từ SQL Server.
- Danh sách ghi kiểu `Trang<T>` nhận `Trang` mặc định `1` và `KichThuoc` mặc định `20`, tối đa `100`. Trang vượt phạm vi trả `DanhSach: []`. Đơn sắp xếp mới nhất trước, hòa thì theo `MaDonHang` giảm dần. Đánh giá sắp xếp mới nhất trước, hòa thì theo `MaDanhGia` giảm dần. Danh sách quản trị danh mục, sản phẩm, mã giảm và đơn vị giao sắp theo tên rồi mã.

```ts
type Ma = string;
type Dong = number;
type ThoiDiem = string;
type Trang<T> = { DanhSach: T[]; Trang: number; KichThuoc: number; TongSo: number };
type PhuongThucTT = 'COD' | 'Trực tuyến';
type TrangThaiDon = 'Chờ xác nhận' | 'Đã xác nhận' | 'Đang chuẩn bị' | 'Đang giao' | 'Hoàn tất' | 'Đã hủy';
type TrangThaiBan = 'Đang bán' | 'Tạm hết' | 'Không khả dụng';
type HoatDong = 'Hoạt động' | 'Ngừng hoạt động';
```

**Lỗi bán hàng.** FE hiện `thongBao` và xử lý theo `maLoi`. Dải `570xx` dành cho các nghiệp vụ mới. Các lỗi SQL đã biết được BE quy đổi sang mã dưới đây trên route bán hàng. A1–A10 giữ quy ước ở mục 4.

| HTTP | `maLoi` | Điều kiện và cách FE xử lý |
|---|---:|---|
| 400 | `57000` | Dữ liệu sai kiểu, thiếu trường hoặc ngoài miền giá trị. Hiện lỗi và giữ phần người dùng đã nhập. |
| 400 | `57001` | Mã giảm không hợp lệ, hết hạn, ngoài phạm vi, chưa đạt ngưỡng hoặc hết lượt. Hiện lý do và cho khách bỏ hoặc đổi mã. |
| 400 | `57002` | Topping kèm sai loại hoặc số phần không phải bội số của số ly. Hiện lỗi cạnh dòng giỏ. |
| 401 | `57003` | Chưa đăng nhập hoặc phiên hết hiệu lực. Điều hướng về đăng nhập khi đang gọi API yêu cầu phiên. |
| 403 | `57004` | Tài khoản hiện tại thiếu quyền. |
| 404 | `57005` | Không có tài nguyên trong phạm vi được phép truy cập. Dùng chung cho địa chỉ, giỏ, đơn hoặc dòng của người khác. |
| 409 | `57006` | Giỏ thay đổi, phiên bản ngừng bán, báo giá hết hạn hoặc giá/phí thay đổi. Tải lại giỏ, tính lại và để khách xác nhận lại. |
| 409 | `57007` | Trạng thái đơn hoặc giao dịch đã thay đổi, hoặc chưa đủ điều kiện hủy/giao/hoàn. Tải lại chi tiết. |
| 409 | `57008` | Tên đăng nhập hoặc dữ liệu có khóa duy nhất đã tồn tại, bao gồm đánh giá trùng một dòng đơn. |
| 409 | `57009` | Đối tượng đang được tham chiếu hoặc thay đổi tạo chu trình danh mục. |
| 503 | `57010` | Dịch vụ thanh toán hoặc phiên bản DB cần cho thao tác chưa sẵn sàng. FE giữ mã đơn và tải lại trạng thái trước khi thử lại. |
| 400 | `57011` | Địa chỉ nằm ngoài phạm vi giao demo. FE yêu cầu khách chọn địa chỉ TP. Hồ Chí Minh. |
| 401 | `57013` | Tên đăng nhập hoặc mật khẩu không đúng. |
| 403 | `57014` | Tài khoản bị khóa. Chỉ trả mã này khi mật khẩu đúng. |
| 403 | `57015` | Thiếu token CSRF hoặc token sai. FE lấy token mới và thử lại yêu cầu một lần. |
| 429 | `57016` | Đã vượt giới hạn đăng nhập trong phiên. Header `Retry-After` trả thời gian chờ tính bằng giây. |
| 400 | `57012` | Tiền món sau giảm bằng 0 nên không thể ghi khoản ứng COD. FE cho khách đổi sang Trực tuyến. |
| 500 | `0` | Lỗi hệ thống. Hiện thông báo mặc định. |

```json
{ "maLoi": 57006, "thongBao": "Giá hoặc nội dung giỏ đã thay đổi. Vui lòng kiểm tra lại đơn." }
```

### 9.2. Thực đơn, phiên đăng nhập và địa chỉ

```ts
type DanhMuc = { MaDanhMuc: Ma; TenDanhMuc: string; MaDanhMucCha: Ma | null; MoTa: string | null };
type PhienBanMua = {
  MaPhienBan: Ma; TenPhienBan: string; GiaBanHienTai: Dong; TrangThaiKhaDung: TrangThaiBan;
  DungTichMl: number | null; KhoiLuongG: number | null;
};
type Mon = {
  MaSanPham: Ma; TenSanPham: string; MoTa: string | null; MaDanhMuc: Ma;
  LoaiSanPham: 'Đồ uống' | 'Topping'; HinhAnh: string[]; PhienBan: PhienBanMua[];
};
type HoSo = {
  MaNguoiDung: Ma; Ho: string; TenGoi: string; SoDienThoai: string;
  Email: string | null; VaiTro: ('KhachHang' | 'QuanTriVien')[];
};
type DangNhap = { TenDangNhap: string; MatKhau: string };
type DangKy = DangNhap & Pick<HoSo, 'Ho' | 'TenGoi' | 'SoDienThoai'> & { Email?: string | null };
type Phien = { NguoiDung: HoSo; CsrfToken: string };
type DiaChiNhap = {
  NhanDiaChi: string; TenNguoiNhan: string; SDTNhanHang: string;
  SoNhaViTri: string; Duong: string; PhuongXa: string; TinhThanhPho: string;
};
type DiaChi = DiaChiNhap & { MaDiaChi: Ma };
```

| Phương thức và đường dẫn | Quyền | Đầu vào | Thành công |
|---|---|---|---|
| `GET /danh-muc` | Công khai | Không có | `200 DanhMuc[]`. Sắp theo tên rồi mã. |
| `GET /thuc-don` | Công khai | Query `TuKhoa?`, `MaDanhMuc?`, `LoaiSanPham?`, phân trang | `200 Trang<Mon>`. Tìm theo tên sản phẩm hoặc tên phiên bản. Danh mục gồm cả con. Chỉ lấy sản phẩm đang kinh doanh. Sắp theo tên sản phẩm rồi mã. |
| `GET /san-pham/:MaSanPham` | Công khai | Mã sản phẩm | `200 Mon` khi sản phẩm đang kinh doanh. Lấy đánh giá bằng endpoint riêng ở §9.5. |
| `GET /auth/csrf` | Công khai | Không có | `200 { CsrfToken }`. BE gắn token với phiên tạm hoặc phiên đăng nhập. |
| `POST /auth/dang-ky` | Công khai | `DangKy` | `201 { MaNguoiDung: Ma }`. Sau đó FE chuyển tới đăng nhập. |
| `POST /auth/dang-nhap` | Công khai | `DangNhap` | `200 Phien`. BE đổi phiên sau đăng nhập và gửi cookie. |
| `GET /me` | Đã đăng nhập | Không có | `200 HoSo`. |
| `POST /auth/dang-xuat` | Đã đăng nhập | Không có body | `204`. BE hủy phiên và xóa cookie. |
| `GET /dia-chi` | Khách | Không có | `200 DiaChi[]`. Sắp theo nhãn rồi mã. |
| `POST /dia-chi` | Khách | `DiaChiNhap` | `201 DiaChi`. |
| `PUT /dia-chi/:MaDiaChi` | Khách | `DiaChiNhap` | `200 DiaChi`. |
| `DELETE /dia-chi/:MaDiaChi` | Khách | Mã địa chỉ | `204`. Bản chụp địa chỉ của đơn đã đặt vẫn dùng được. |

FE dùng cùng origin và gửi cookie phiên trong yêu cầu. Trước yêu cầu ghi đầu tiên, gọi `GET /auth/csrf`, gửi token qua header `X-CSRF-Token` trên `POST`, `PUT`, `PATCH`, `DELETE`, kể cả đăng ký/đăng nhập. Sau đăng nhập thay bằng `CsrfToken` mới trong phản hồi. Token có thể giữ trong bộ nhớ FE và lấy lại sau khi reload. BE dùng cookie phiên `HttpOnly`, `SameSite=Lax`, `Secure` trên HTTPS. Giới hạn độ dài trường nghiệp vụ lấy theo [lược đồ](schema-contract.md). Mật khẩu tối thiểu 8, tối đa 72 byte UTF-8 và được BE băm khi lưu.

**Luồng màn hình đăng nhập.** FE gọi `GET /auth/csrf`, rồi gửi `POST /auth/dang-nhap` với `{ "TenDangNhap": "demo_nd001", "MatKhau": "<mật khẩu demo>" }` và header `X-CSRF-Token`. Nếu thành công, dùng `NguoiDung.VaiTro` trong phản hồi để mở màn hình khách hoặc QTV, và dùng `CsrfToken` mới cho các thao tác ghi. Người có cả hai vai trò có thể vào cả hai khu vực. Khi tải lại trang, gọi `GET /me` để khôi phục hồ sơ và lấy lại CSRF trước lần ghi tiếp theo. Nếu đăng nhập trả `401` hoặc `403`, hiện `thongBao` cạnh biểu mẫu. Nếu API yêu cầu phiên trả `401`, đưa khách về màn hình đăng nhập và giữ đường dẫn nội bộ đang mở. Khi đăng xuất thành công, xóa hồ sơ và token khỏi bộ nhớ FE. Cookie phiên do trình duyệt quản lý.

### 9.3. Giỏ hàng, báo giá, đặt và xem đơn

```ts
type ToppingNhap = { MaPhienBan: Ma; SoLuong: number };
type DongGioNhap = {
  MaGioHang?: Ma; MaPhienBan: Ma; SoLuong: number;
  GhiChuTuyChinh?: string | null; Topping?: ToppingNhap[];
};
type SuaDongGio = {
  MaGioHang: Ma; SoLuong?: number; GhiChuTuyChinh?: string | null; Topping?: ToppingNhap[];
};
type DongHang = {
  STTDong: number; STTDongMuaKem: number | null; MaPhienBan: Ma;
  TenSanPham: string; TenPhienBan: string; SoLuong: number; GhiChuTuyChinh: string | null;
};
type DongGio = DongHang & { GiaBanHienTai: Dong; ThanhTien: Dong; CoTheDat: boolean };
type GioHang = { MaGioHang: Ma | null; DanhSach: DongGio[]; TongTienHang: Dong };
type TienDon = { TongTienHang: Dong; SoTienGiamGia: Dong; TienMonSauGiam: Dong; PhiGiaoHang: Dong; TongTienPhaiTra: Dong };
type TinhTruoc = { MaGioHang: Ma; MaDiaChi: Ma; PhuongThucTT: PhuongThucTT; ChuoiMaSuDung?: string | null };
type BaoGia = TienDon & { MaXacNhanGia: string; HetHanLuc: ThoiDiem; DanhSach: DongGio[] };
type TaoDonNhap = { MaGioHang: Ma; MaXacNhanGia: string; GhiChuChung?: string | null };
type DonTomTat = TienDon & {
  MaDonHang: Ma; ThoiDiemDat: ThoiDiem; TrangThaiHienTai: TrangThaiDon; PhuongThucTT: PhuongThucTT;
};
type BuocDon = {
  STTTrongDon: number; TrangThaiTruoc: TrangThaiDon | null; TrangThaiSau: TrangThaiDon;
  ThoiDiemThayDoi: ThoiDiem; GhiChu: string | null;
};
type HanhDongKhach = 'HuyDon' | 'BatDauThanhToan' | 'ThuLaiThanhToan';
type HanhDongQTV = 'XacNhanDon' | 'HuyDon' | 'BatDauChuanBi' | 'PhanCongGiao' |
  'GhiUngCOD' | 'BanGiao' | 'HoanTat' | 'GiaoThatBai' | 'TaoHoanTien' | 'TuChoiHoanTien';
type HanhDongDon = HanhDongKhach | HanhDongQTV;
type ChiTietDon = DonTomTat & {
  MaGioHang: Ma; GhiChuChung: string | null; LyDoHuy: string | null; MaGiamGia: Ma | null;
  MaDonVi: Ma | null; MaVanDon: string | null;
  TenNguoiNhan: string; SDTNguoiNhan: string; SoNhaViTriNhan: string;
  DuongNhan: string; PhuongXaNhan: string; TinhThanhPhoNhan: string;
  ChiTiet: (DongHang & { DonGiaLucDat: Dong; ThanhTien: Dong })[]; LichSu: BuocDon[];
  HanhDongChoPhep: HanhDongDon[];
};
```

| Phương thức và đường dẫn | Đầu vào | Thành công |
|---|---|---|
| `GET /gio-hang` | Không có | `200 GioHang`. Chưa có giỏ hoạt động trả `{ "MaGioHang": null, "DanhSach": [], "TongTienHang": 0 }`. |
| `POST /gio-hang/dong` | `DongGioNhap` | `201 GioHang`. Tự mở giỏ nếu khách chưa có. Nếu gửi `MaGioHang` thì kiểm tra đó vẫn là giỏ hoạt động trước khi ghi. |
| `PATCH /gio-hang/dong/:STTDong` | `SuaDongGio` | `200 GioHang`. `Topping: []` xóa nhóm topping kèm, bỏ trường `Topping` thì giữ tỷ lệ khi đổi số ly. Sửa topping kèm qua dòng đồ uống. |
| `DELETE /gio-hang/dong/:STTDong` | Query `MaGioHang` bắt buộc | `200 GioHang` sau khi xóa. Xóa đồ uống đồng thời xóa nhóm topping của dòng đó. |
| `POST /don-hang/tinh-truoc` | `TinhTruoc` | `200 BaoGia`. BE tạo `MaXacNhanGia` dạng token opaque ràng buộc với khách, giỏ, dòng, địa chỉ, phương thức, giá/phí/giảm và thời hạn. FE dùng `HetHanLuc` để biết khi nào cần tính lại. |
| `POST /don-hang` | `TaoDonNhap` | `201 DonTomTat` với trạng thái đầu tiên `Chờ xác nhận`. Gửi lại cùng giỏ của khách đã tạo đơn trả `200 DonTomTat` của đơn đó. |
| `GET /don-hang` | Query `TrangThaiHienTai?`, `TuNgay?`, `DenNgay?`, phân trang | `200 Trang<DonTomTat>`. |
| `GET /don-hang/:MaDonHang` | Mã đơn | `200 ChiTietDon`. Dòng theo `STTDong` tăng, lịch sử theo `STTTrongDon` tăng. |
| `POST /don-hang/:MaDonHang/huy` | `{ LyDoHuy: string }` | `200 ChiTietDon` sau khi hủy. Điều kiện hủy theo SC12. |
| `POST /don-hang/:MaDonHang/yeu-cau-hoan-tien` | `{ LyDoYeuCauHoanTien: string }` | `200 ChiTietDon` sau khi lưu yêu cầu xét duyệt cho đơn trực tuyến đã thu tiền. |

Các route trong bảng cần quyền khách. BE kiểm tra `MaGioHang` với mọi yêu cầu sửa/xóa để số thứ tự dòng của một giỏ cũ không áp vào giỏ mới. Tạo đơn dùng một giao dịch SQL và khóa duy nhất theo giỏ. Nếu gửi lại khi giỏ đã chuyển thành đơn, BE trả đơn đó trước khi kiểm tra hạn báo giá. Nếu giỏ vẫn hoạt động và thông tin đã đổi, trả `57006`. `GhiChuTuyChinh`, `GhiChuChung` và `LyDoHuy` tối đa 250 ký tự. [Luồng giỏ và đặt](thiet-ke-ban-hang.md#2-giỏ-hàng-và-tạo-đơn)

**Quy tắc checkout demo.** BE kiểm tra địa chỉ của khách ở cả bước báo giá và đặt đơn. Giá trị `TinhThanhPho` sau khi cắt khoảng trắng hai đầu và so sánh không phân biệt hoa thường phải là `TP. Hồ Chí Minh`. Phí cố định `15000`; báo giá hết hạn khi đồng hồ BE chạm `HetHanLuc`, bằng 10 phút sau lúc tạo. `TienMonSauGiam = TongTienHang - SoTienGiamGia`; `TongTienPhaiTra = TienMonSauGiam + PhiGiaoHang` cho cả hai phương thức. FE hiển thị các khoản từ BE. Nếu `TienMonSauGiam = 0`, BE trả `57012` cho COD. Phí của đơn lịch sử lấy theo giá trị đã lưu trên đơn.

**Ví dụ mock COD.** Chọn `PB001` hai ly và `PB014` bốn phần kèm. Giả sử báo giá được tạo lúc `10:10` giờ Việt Nam.

```http
POST /api/ban-hang/gio-hang/dong
Content-Type: application/json
X-CSRF-Token: token-tu-phien

{"MaPhienBan":"PB001","SoLuong":2,"GhiChuTuyChinh":"Ít đá","Topping":[{"MaPhienBan":"PB014","SoLuong":4}]}

### Tính trước
POST /api/ban-hang/don-hang/tinh-truoc
Content-Type: application/json
X-CSRF-Token: token-tu-phien

{"MaGioHang":"GHDEMO1","MaDiaChi":"DC001","PhuongThucTT":"COD"}

### Tạo đơn từ mã xác nhận giá
POST /api/ban-hang/don-hang
Content-Type: application/json
X-CSRF-Token: token-tu-phien

{"MaGioHang":"GHDEMO1","MaXacNhanGia":"gia-demo-tu-be","GhiChuChung":"Gọi khi đến"}
```

Ví dụ kết quả tính trước:

```json
{
  "MaXacNhanGia": "gia-demo-tu-be", "HetHanLuc": "2026-12-08T10:20:00+07:00",
  "TongTienHang": 90000, "PhiGiaoHang": 15000, "SoTienGiamGia": 0, "TienMonSauGiam": 90000, "TongTienPhaiTra": 105000,
  "DanhSach": [
    {"STTDong":1,"STTDongMuaKem":null,"MaPhienBan":"PB001","TenSanPham":"Phin sữa đá","TenPhienBan":"Size M","SoLuong":2,"GhiChuTuyChinh":"Ít đá","GiaBanHienTai":35000,"ThanhTien":70000,"CoTheDat":true},
    {"STTDong":2,"STTDongMuaKem":1,"MaPhienBan":"PB014","TenSanPham":"Trân châu đen","TenPhienBan":"Một phần","SoLuong":4,"GhiChuTuyChinh":null,"GiaBanHienTai":5000,"ThanhTien":20000,"CoTheDat":true}
  ]
}
```

Ví dụ kết quả tạo đơn:

```json
{
  "MaDonHang": "DHDEMO1", "ThoiDiemDat": "2026-12-08T10:15:00+07:00",
  "TrangThaiHienTai": "Chờ xác nhận", "PhuongThucTT": "COD",
  "TongTienHang": 90000, "PhiGiaoHang": 15000, "SoTienGiamGia": 0, "TienMonSauGiam": 90000, "TongTienPhaiTra": 105000
}
```

### 9.4. Quản trị đơn, giao hàng và thanh toán

```ts
type ChuyenTrangThai = {
  TrangThaiDuKien: TrangThaiDon; TrangThaiSau: TrangThaiDon;
  LyDoHuy?: string; GhiChu?: string | null; DaTraTienChoTaiXe?: boolean;
};
type ChiTietDonQuanTri = ChiTietDon & { TienUngCOD: Dong | null };
type KetQuaThanhToanDemo = { KetQua: 'Thành công' | 'Thất bại' };
type GiaoDich = {
  MaGiaoDich: Ma; MaDonHang: Ma; MaGiaoDichGoc: Ma | null;
  LoaiGiaoDich: 'Thu tiền' | 'Hoàn tiền'; PhuongThuc: PhuongThucTT; SoTien: Dong;
  TrangThai: 'Đang chờ' | 'Thành công' | 'Thất bại';
  ThoiDiemKhoiTao: ThoiDiem; ThoiDiemHoanTat: ThoiDiem | null;
  CoTheXacNhanKetQuaDemo: boolean;
};
```

| Phương thức và đường dẫn | Quyền | Đầu vào | Thành công |
|---|---|---|---|
| `GET /admin/don-hang` | QTV | Query `MaDonHang?`, `TrangThaiHienTai?`, `TuNgay?`, `DenNgay?`, phân trang | `200 Trang<DonTomTat>`. |
| `GET /admin/don-hang/:MaDonHang` | QTV | Mã đơn | `200 ChiTietDonQuanTri`. |
| `POST /admin/don-hang/:MaDonHang/trang-thai` | QTV | `ChuyenTrangThai`. Bắt buộc `LyDoHuy` khi hủy và `DaTraTienChoTaiXe: true` khi hoàn tất COD. | `200 ChiTietDonQuanTri`. Trạng thái hiện tại phải trùng `TrangThaiDuKien`. Trả `409` khi đơn đang chờ xử lý yêu cầu hoàn tiền. |
| `PUT /admin/don-hang/:MaDonHang/giao-hang` | QTV | `{ MaDonVi: Ma, MaVanDon: string \| null }`. QTV tự chọn đơn vị đang hoạt động. | `200 ChiTietDonQuanTri`. Phân công khi đã xác nhận hoặc đang chuẩn bị, trước ghi ứng COD và bàn giao. |
| `GET /admin/don-hang/:MaDonHang/giao-dich` | QTV | Mã đơn | `200 GiaoDich[]`. Sắp mới nhất trước, hòa theo mã giao dịch. |
| `POST /admin/don-hang/:MaDonHang/ung-cod` | QTV | Không có body. QTV bấm xác nhận đã nhận ứng khi đơn COD đang chuẩn bị và đã phân công đơn vị giao còn hoạt động. | `201 GiaoDich` với `SoTien = TienUngCOD`, `TrangThai = Thành công`. `200` trả giao dịch đã ghi khi gửi lại. |
| `POST /admin/don-hang/:MaDonHang/hoan-tien` | QTV | Không có body. BE chọn giao dịch gốc và số tiền theo SC16. | `201 GiaoDich` khi tạo lần hoàn. `200` trả lần hoàn đang chờ hoặc thành công đã có. |
| `POST /admin/don-hang/:MaDonHang/tu-choi-hoan-tien` | QTV | Không có body. Yêu cầu đang chờ duyệt và đơn chưa có giao dịch hoàn tiền. | `200 ChiTietDonQuanTri` có `TuChoiHoanTienLuc`. Đơn giữ trạng thái hiện tại. |
| `GET /don-hang/:MaDonHang/thanh-toan` | Khách chủ đơn | Mã đơn | `200 { ThuTien: GiaoDich \| null, HoanTien: GiaoDich \| null }`. Với trực tuyến trả các lần mới nhất. Với COD cả hai trường là `null`, FE xem trạng thái đơn để biết tiến độ giao. |
| `POST /don-hang/:MaDonHang/thanh-toan` | Khách chủ đơn | Không có body. Chỉ dành cho đơn trực tuyến đủ điều kiện theo SC15. | `201 GiaoDich` khi tạo lần thu. `200` khi đã có lần thu đang chờ hoặc thành công. |
| `POST /admin/don-hang/:MaDonHang/giao-dich/:MaGiaoDich/ket-qua-demo` | QTV | `KetQuaThanhToanDemo`. Chỉ bật trong môi trường demo. | `200 GiaoDich` với kết quả BE đã lưu. Gửi lại cùng kết quả trả cùng giao dịch. Kết quả trái với kết quả đã chốt trả `409/57007`. |

`TienUngCOD` bằng `TienMonSauGiam` cho COD và `null` cho trực tuyến. FE QTV hiện số này cạnh `TongTienPhaiTra`. Với ví dụ §9.3, QTV thấy khoản ứng `90000` và khách trả `105000`. BE khóa đơn khi ghi ứng hoặc đổi trạng thái, ghi nhận đúng một lần và chỉ bàn giao khi đã phân công đơn vị hoạt động và có giao dịch thu thành công. Hoàn tất COD yêu cầu xác nhận khách đã trả đủ `TongTienPhaiTra` cho tài xế. Giao thất bại ghi lý do hủy và giữ lịch sử khoản ứng đã nhận. Tài xế và đơn vị giao tự xử lý khoản ứng ngoài ứng dụng.

Thu trực tuyến mô phỏng tạo giao dịch `Đang chờ` bằng `TongTienPhaiTra`. Khách có thể yêu cầu hoàn tiền cho đơn đã thu trực tuyến ở `Chờ xác nhận`, `Đã xác nhận`, `Đang giao` hoặc `Đã hủy`. Trong lúc chờ quyết định, QTV xử lý yêu cầu trước khi chuyển bước, phân công giao hàng hoặc thực hiện thao tác khác trên đơn. Khi QTV duyệt, BE chuyển đơn sang `Đã hủy` nếu cần và tạo giao dịch `Đang chờ` bằng số tiền thu gốc, gồm phí giao, với `MaGiaoDichGoc` và `MaQTV`, trong cùng giao dịch SQL. Nếu từ chối, BE lưu thời điểm từ chối và mở lại các thao tác phù hợp với trạng thái của đơn. Endpoint demo xác nhận kết quả cho cả thu và hoàn trực tuyến. BE kiểm tra giao dịch thuộc đơn, đang chờ và đủ điều kiện nghiệp vụ, ghi kết quả và thời điểm trong một giao dịch SQL. Chỉ tạo lần thu hoặc hoàn mới sau khi lần trước thất bại. FE khách hiển thị nhãn mô phỏng và đọc kết quả từ API. FE QTV gửi CSRF như các thao tác ghi khác. [Luồng nghiệp vụ](thiet-ke-ban-hang.md#3-xử-lý-đơn-và-thanh-toán)

**Nút thao tác trên chi tiết đơn.** Khách nhận mã thao tác của khách, QTV nhận mã của QTV qua endpoint quản trị. FE bật nút theo `HanhDongChoPhep` và tải lại chi tiết sau thao tác hoặc khi nhận `409/57007`. BE tính danh sách từ quyền, trạng thái đơn và giao dịch hiện có. Khi ghi, BE vẫn kiểm tra lại trong giao dịch SQL vì dữ liệu có thể đã đổi sau lần tải.

| Mã thao tác | Điều kiện để hiển thị nút |
|---|---|
| Khách · `HuyDon` | Đơn của mình đang `Chờ xác nhận`, không có lần thu đang chờ hoặc thành công. |
| Khách · `BatDauThanhToan`, `ThuLaiThanhToan` | Đơn trực tuyến của mình đang `Chờ xác nhận`, `Đã xác nhận` hoặc `Đang chuẩn bị`. Chưa có lần thu thì hiện bắt đầu, lần gần nhất thất bại thì hiện thử lại. Nếu đang chờ thì hiển thị trạng thái và cho tải lại. |
| QTV · `XacNhanDon`, `BatDauChuanBi` | Tương ứng đơn `Chờ xác nhận` và `Đã xác nhận`. |
| QTV · `HuyDon` | Đơn `Chờ xác nhận` hoặc `Đã xác nhận` và không còn lần thu đang chờ. Đơn COD và tại quán còn có thể hủy ở `Đang chuẩn bị` nếu không còn lần thu đang chờ. |
| QTV · `PhanCongGiao` | Đơn `Đã xác nhận` hoặc `Đang chuẩn bị`, chưa ghi ứng COD và chưa bàn giao. |
| QTV · `GhiUngCOD` | Đơn COD đang `Đang chuẩn bị`, đã chọn đơn vị còn hoạt động, chưa ghi ứng và bản dựng DB hỗ trợ số tiền mới. |
| QTV · `BanGiao` | Đơn `Đang chuẩn bị`, đã chọn đơn vị còn hoạt động, đã ghi ứng COD hoặc thu trực tuyến thành công, chưa từng bàn giao. |
| QTV · `HoanTat`, `GiaoThatBai` | Đơn `Đang giao`. Hoàn tất cần lần thu thành công và với COD phải xác nhận khách đã trả đủ cho tài xế. Giao thất bại cần lý do. |
| QTV · `TaoHoanTien` | Đơn trực tuyến ở trạng thái cho phép xét hoàn, đã thu thành công, có yêu cầu của khách và lần hoàn chưa có hoặc đã thất bại. |
| QTV · `TuChoiHoanTien` | Có yêu cầu đang chờ duyệt và chưa tạo giao dịch hoàn tiền. |

Nút xác nhận kết quả mô phỏng nằm trên dòng giao dịch lịch sử. BE trả `CoTheXacNhanKetQuaDemo: true` chỉ khi người gọi là QTV, môi trường cho phép mô phỏng và giao dịch trực tuyến đang chờ đủ điều kiện chốt kết quả. Các trường hợp khác trả `false`. FE tải lại giao dịch và chi tiết đơn sau khi lưu. Bảng trên mô tả thao tác mới, còn yêu cầu gửi lại hợp lệ vẫn tuân theo kết quả `200` đã quy định cho từng endpoint.

### 9.5. Đánh giá và dữ liệu quản trị

```ts
type DanhGia = {
  MaDanhGia: Ma; MaDonHang: Ma; STTDong: number; MaSanPham: Ma; SoSao: number;
  NoiDung: string | null; ThoiDiemTao: ThoiDiem; TrangThai: 'Hiển thị' | 'Bị ẩn';
};
type DanhGiaCongKhai = Pick<DanhGia, 'MaDanhGia' | 'SoSao' | 'NoiDung' | 'ThoiDiemTao'>;
type DanhMucNhap = Omit<DanhMuc, 'MaDanhMuc'>;
type SanPhamNhap = {
  TenSanPham: string; MoTa: string | null; MaDanhMuc: Ma;
  TrangThaiKinhDoanh: 'Đang kinh doanh' | 'Ngừng kinh doanh'; HinhAnh: string[];
} & (
  | { LoaiSanPham: 'Đồ uống'; HinhThucPhucVu: string; ThoiGianChuanBi: number }
  | { LoaiSanPham: 'Topping'; HinhThucPhucVu?: never; ThoiGianChuanBi?: never }
);
type SanPhamQuanTri = SanPhamNhap & { MaSanPham: Ma };
type MaGiamNhap = {
  ChuoiMaSuDung: string; TenChuongTrinh: string; ThoiDiemBatDau: ThoiDiem;
  ThoiDiemKetThuc: ThoiDiem; TrangThai: HoatDong; LoaiGiam: 'Số tiền' | 'Phần trăm';
  GiaTriGiam: number; MucGiamToiDa: Dong | null; GiaTriDonToiThieu: Dong;
  GioiHanLuotDung: number; MaSanPhamApDung: Ma[];
};
type MaGiam = MaGiamNhap & { MaDinhDanh: Ma };
type DonViNhap = { TenDonVi: string; Email: string | null; TrangThai: HoatDong; SoDienThoai: string[] };
type DonVi = DonViNhap & { MaDonVi: Ma };
```

| Phương thức và đường dẫn | Quyền | Đầu vào | Thành công |
|---|---|---|---|
| `GET /san-pham/:MaSanPham/danh-gia` | Công khai | Mã sản phẩm, phân trang | `200 Trang<DanhGiaCongKhai>`. Chỉ lấy đánh giá `Hiển thị`. |
| `POST /don-hang/:MaDonHang/danh-gia` | Khách chủ đơn | `{ STTDong, SoSao, NoiDung? }`. `SoSao` là số nguyên 1–5, `NoiDung` tối đa 1.000 ký tự hoặc `null`. | `201 DanhGia`. Mỗi dòng đơn `Hoàn tất` chỉ có một đánh giá. |
| `GET /admin/danh-gia` | QTV | Query `MaSanPham?`, `TrangThai?`, phân trang | `200 Trang<DanhGia>`. |
| `PATCH /admin/danh-gia/:MaDanhGia` | QTV | `{ TrangThai: 'Hiển thị' \| 'Bị ẩn' }` | `200 DanhGia`. |
| `GET /admin/danh-muc`, `POST /admin/danh-muc`, `PUT /admin/danh-muc/:MaDanhMuc` | QTV | GET phân trang. POST/PUT dùng `DanhMucNhap`. `MaDanhMucCha: null` cho danh mục gốc. | `200 Trang<DanhMuc>`, `201 DanhMuc`, `200 DanhMuc` tương ứng. |
| `GET /admin/san-pham`, `POST /admin/san-pham`, `PUT /admin/san-pham/:MaSanPham` | QTV | GET phân trang, có thể lọc theo `TrangThai` (`Đang kinh doanh` hoặc `Ngừng kinh doanh`). POST/PUT dùng `SanPhamNhap`. PUT gửi đầy đủ danh sách ảnh muốn lưu. | `200 Trang<SanPhamQuanTri>`, `201 SanPhamQuanTri`, `200 SanPhamQuanTri`. |
| `DELETE /admin/san-pham/:MaSanPham` | QTV | Mã sản phẩm. | `204` sau khi gỡ món khỏi thực đơn bằng trạng thái `Ngừng kinh doanh`. Các phiên bản và lịch sử đơn vẫn truy xuất được. |
| `GET /admin/ma-giam-gia`, `POST /admin/ma-giam-gia`, `PUT /admin/ma-giam-gia/:MaDinhDanh` | QTV | GET phân trang. POST/PUT dùng `MaGiamNhap`. `MaSanPhamApDung` tối thiểu một mã. Phần trăm cần trần giảm. | `200 Trang<MaGiam>`, `201 MaGiam`, `200 MaGiam`. |
| `GET /admin/don-vi-giao-hang`, `POST /admin/don-vi-giao-hang`, `PUT /admin/don-vi-giao-hang/:MaDonVi` | QTV | GET phân trang và `TrangThai?`. POST/PUT dùng `DonViNhap`. | `200 Trang<DonVi>`, `201 DonVi`, `200 DonVi`. |

BE sinh mã khi tạo các bản ghi mới ở §9.5; A5 vẫn nhận mã phiên bản theo v1. Các route bán hàng dùng middleware phiên và quyền tương ứng. Khi ghép vào website có xác thực, áp cùng middleware QTV cho A2–A10 trong màn hình quản trị. Thực đơn công khai dùng các endpoint §9.2 và §9.5.

### 9.6. Kiểm tra khi nối FE với BE

1. **COD.** Dùng mock theo §9.3. Với DB thật, tạo tài khoản khách thử, thêm địa chỉ, đặt đơn COD. Gửi lại cùng `MaGioHang` và kiểm tra nhận lại cùng `MaDonHang`. Xác nhận có chi tiết topping và lịch sử bước 1.
2. **Lỗi và phân quyền.** Thử hết bán hoặc đổi giá sau tính trước, mã giảm hết lượt, topping sai tỷ lệ, khách đọc đơn người khác, QTV chuyển sai trạng thái và FE nhận `401` khi hết phiên.
3. **Quản trị.** Thử QTV chọn đơn vị, xác nhận khoản ứng 90.000đ và bàn giao đơn ví dụ có tổng 105.000đ. Bấm lặp chỉ có một giao dịch. Thử hoàn tất, giao thất bại và đánh giá. Đơn giao thất bại giữ lịch sử ứng và không tăng doanh thu đơn hoàn tất.
4. **Trực tuyến và báo cáo.** Thử thu mô phỏng 105.000đ, kết quả thất bại rồi thử lại, xác nhận kết quả lặp và hoàn toàn bộ giao dịch gốc. Kiểm tra báo cáo theo ngày hoàn tất, ngày giao dịch và ngày hủy. Chạy lại A1–A10 sau tích hợp.

### 9.7. Báo cáo doanh thu và giao dịch cho QTV

`GET /admin/bao-cao/ban-hang?TuNgay=2026-12-01&DenNgay=2026-12-08` yêu cầu quyền QTV. Cả hai ngày bắt buộc, `TuNgay <= DenNgay`, tính cả hai đầu theo giờ Việt Nam. Ngày sai trả `400/57000`. Trả `200 BaoCaoBanHang` với số `0` cho chỉ số không có dữ liệu.

```ts
type BaoCaoBanHang = {
  SoDonHoanTat: number; DoanhThuTienMon: Dong; PhiGiaoKhachTra: Dong; TongKhachTra: Dong;
  TongUngCODDaNhan: Dong; TongThuTrucTuyenMoPhong: Dong; TongHoanTrucTuyenMoPhong: Dong;
  SoDonDaHuy: number;
};
```

- Dựa trên mốc vào `Hoàn tất` trong lịch sử, tính số đơn hoàn tất, tổng tiền món sau giảm, tổng phí giao và tổng khách trả cho cùng tập đơn. Ví dụ chỉ có một đơn hoàn tất với tiền món 72.000đ và phí giao 15.000đ thì ba tổng lần lượt là `72000`, `15000`, `87000`.
- Tính ba chỉ số thu và hoàn theo `ThoiDiemHoanTat` của từng giao dịch `Thành công`. `TongUngCODDaNhan` gồm cả khoản ứng của đơn chưa hoàn tất hoặc đã hủy. Số trực tuyến là số mô phỏng. Tính `SoDonDaHuy` theo mốc vào `Đã hủy` trong lịch sử. Tổng hợp từng nguồn trước khi ghép để một đơn có nhiều giao dịch không làm nhân doanh thu.
- FE hiển thị riêng số liệu đơn hoàn tất và số liệu giao dịch, không suy ra doanh thu từ lần ứng hay lấy báo cáo bán chạy A8 làm doanh thu sau giảm. Tra từng đơn qua `/admin/don-hang` và lịch sử giao dịch qua `/admin/don-hang/:MaDonHang/giao-dich`. Bộ lọc ngày của danh sách đơn dùng ngày đặt nên không dùng danh sách đó để cộng lại số liệu báo cáo.

### 9.8. Cập nhật hồ sơ và khóa tài khoản

```ts
type SuaHoSo = Partial<Pick<HoSo, 'Ho' | 'TenGoi' | 'SoDienThoai' | 'Email'>>;
type TrangThaiTaiKhoan = 'Hoạt động' | 'Bị khóa';
type TaiKhoanQuanTri = {
  MaTaiKhoan: Ma; TenDangNhap: string; MaNguoiDung: Ma;
  Ho: string; TenGoi: string; VaiTro: HoSo['VaiTro']; TrangThai: TrangThaiTaiKhoan;
};
```

| Phương thức và đường dẫn | Quyền | Đầu vào và kết quả |
|---|---|---|
| `PATCH /me` | Khách đã đăng nhập | `SuaHoSo`, tối thiểu một trường. Trả `200 HoSo`. Lấy người dùng từ phiên. Chỉ `Email` được gửi `null` để xóa. |
| `GET /admin/tai-khoan` | QTV | `TuKhoa?`, `TrangThai?`, phân trang. Tìm theo tên đăng nhập hoặc họ tên, sắp theo tên đăng nhập rồi mã. Trả `200 Trang<TaiKhoanQuanTri>`. |
| `PATCH /admin/tai-khoan/:MaTaiKhoan/trang-thai` | QTV | `{ TrangThai: TrangThaiTaiKhoan }`. Trả `200 TaiKhoanQuanTri`. Gửi lại cùng trạng thái trả trạng thái hiện tại. Tự khóa tài khoản đang dùng trả `409/57007`. |

BE xác thực trường hồ sơ theo lược đồ và giữ địa chỉ, tên người nhận đã chụp trên các đơn cũ. Danh sách tài khoản không trả mật khẩu hay hash. Khóa tài khoản thu hồi mọi phiên của tài khoản đó và chặn đăng nhập. Yêu cầu dùng phiên đã thu hồi trả `401/57003`. Đăng nhập đúng thông tin vào tài khoản đang khóa trả `403/57014`. Sau khi mở khóa, người dùng đăng nhập lại. Khóa/mở khóa chỉ đổi `TAI_KHOAN.TrangThai`. Quyền QTV vẫn cần `TrangThaiQuyen = Còn hiệu lực`, nên mở khóa `ND013` không khôi phục quyền QTV.

### 9.9. Chi tiết các chỉ số báo cáo

`GET /admin/bao-cao/ban-hang/chi-tiet` yêu cầu QTV. Nhận `TuNgay`, `DenNgay`, `ChiSo` và phân trang. Quy tắc ngày giống §9.7. `ChiSo` sai trả `400/57000`. Mỗi trang sắp theo `ThoiDiem` giảm dần rồi theo mã nguồn giảm dần.

```ts
type ChiSoTheoDon = 'SoDonHoanTat' | 'DoanhThuTienMon' | 'PhiGiaoKhachTra' | 'TongKhachTra' | 'SoDonDaHuy';
type ChiSoTheoGiaoDich = 'TongUngCODDaNhan' | 'TongThuTrucTuyenMoPhong' | 'TongHoanTrucTuyenMoPhong';
type DongBaoCaoTheoDon = DonTomTat & { ThoiDiem: ThoiDiem };
type DongBaoCaoTheoGiaoDich = GiaoDich & { ThoiDiem: ThoiDiem };
type ChiTietBaoCao =
  | (Trang<DongBaoCaoTheoDon> & { ChiSo: ChiSoTheoDon })
  | (Trang<DongBaoCaoTheoGiaoDich> & { ChiSo: ChiSoTheoGiaoDich });
```

Trả `200 ChiTietBaoCao`. Với chỉ số theo đơn, dùng mốc vào `Hoàn tất` hoặc `Đã hủy` giống §9.7. Với chỉ số theo giao dịch, dùng mốc hoàn tất của giao dịch `Thành công` và lọc đúng loại, phương thức của chỉ số. `TongSo` đếm số dòng khớp bộ lọc. FE dùng `MaDonHang` để mở chi tiết. Tổng của cả khoảng ngày lấy từ API §9.7. Mỗi trang chỉ là một phần dữ liệu đối chiếu.

## Lịch sử thay đổi

| Phiên bản | Ngày | Người | Thay đổi |
|---|---|---|---|
| v0 | 07/12/2026 | 2B soạn nháp | Bản đầu, chờ 3A duyệt |
| v1 | 08/12/2026 | 3A | Chốt định dạng API, lỗi, dữ liệu A4 và mặc định A4/A8 theo mã BE. |
| v1.1 | 08/12/2026 | 3A | Đặc tả API bán hàng, xác thực, kiểu dữ liệu, ví dụ COD và tiêu chí nghiệm thu FE–BE. |
| v1.2 | 08/12/2026 | 3A | Chốt báo giá, phí giao, ứng COD theo tiền món, trực tuyến mô phỏng và báo cáo QTV. |
| v1.3 | 08/12/2026 | 3A | Bổ sung điều kiện thao tác đơn, API hồ sơ và tài khoản, chi tiết số liệu báo cáo. |
