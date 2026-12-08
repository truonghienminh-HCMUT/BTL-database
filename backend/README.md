# Backend bán cà phê BTL2

Backend dùng Node.js 24, Express và SQL Server. Các route bán hàng ở `/api/ban-hang` theo [API contract v1.3](../docs/btl2/contracts/api-contract.md). Thực đơn, tài khoản, giỏ, đơn, thanh toán mô phỏng, đơn vị giao và báo cáo dùng chung DB.

## Dựng DB và cấp quyền

1. Trong SSMS, bật **Query → SQLCMD Mode** và chạy [run_all_standalone.sql](../database/run_all_standalone.sql). Chọn tên database mới ở `DatabaseName` nếu đã có database cùng tên.
2. Chọn database vừa dựng. Nếu SQL Server chưa có login `btl2_app`, tạo login SQL Server Authentication này bằng tài khoản quản trị. Chạy [grant-demo-app.sql](scripts/grant-demo-app.sql) để liên kết user và cấp quyền trong DB demo.
3. Trong `backend/`, chạy `npm.cmd ci`. Nếu chưa có `.env`, chép `.env.example` sang `.env`. Điền `DB_SERVER`, `DB_PORT`, `DB_NAME`, `DB_USER=btl2_app` và mật khẩu **login SQL Server** vào `DB_PASSWORD`. Với SQL Server Docker local có chứng chỉ tự ký, đặt `DB_TRUST_CERT=true`.

## Tài khoản và chạy demo

Đặt `PAYMENT_DEMO=true` trong môi trường demo. Cài mật khẩu website cho các tài khoản seed bằng PowerShell trong thư mục `backend/`:

```powershell
$env:DEMO_SEED_PASSWORD = [System.Net.NetworkCredential]::new('', (Read-Host 'Nhap mat khau website demo' -AsSecureString)).Password
npm.cmd run seed:demo-auth
Remove-Item Env:DEMO_SEED_PASSWORD
npm.cmd run dev
```

Mật khẩu website demo có từ 8 đến 72 byte UTF-8. Khi đăng nhập, dùng giá trị `DEMO_SEED_PASSWORD` đã đặt lúc seed (xem trong `backend/.env` nếu đã lưu cấu hình local). `DB_PASSWORD` dùng cho kết nối SQL Server. Script thay giá trị `DEMO-ONLY-*` bằng mã băm và bỏ qua tài khoản đã cài khi chạy lại.

### Tài khoản và hồ sơ mẫu

| Mã tài khoản | Tên đăng nhập | Họ tên | Điện thoại mẫu | Email mẫu | Vai trò | Trạng thái |
|---|---|---|---|---|---|---|
| `TK001` | `demo_nd001` | Nguyễn Hoàng An | `0900000001` | `an@example.invalid` | Khách hàng | Hoạt động |
| `TK002` | `demo_nd002` | Trần Ngọc Mai | `0900000002` | `mai@example.invalid` | Khách hàng | Hoạt động |
| `TK003` | `demo_nd003` | Lê Thanh Vy | `0900000003` | `vy@example.invalid` | Khách hàng | Hoạt động |
| `TK004` | `demo_nd004` | Phạm Quốc Huy | `0900000004` | `huy@example.invalid` | Khách hàng | Hoạt động |
| `TK005` | `demo_nd005` | Võ Minh Linh | `0900000005` | `linh@example.invalid` | Khách hàng | Hoạt động |
| `TK006` | `demo_nd006` | Bùi Gia Bảo | `0900000006` | `bao@example.invalid` | Khách hàng | Hoạt động |
| `TK007` | `demo_nd007` | Đỗ Thùy Trang | `0900000007` | `trang@example.invalid` | Khách hàng | Hoạt động |
| `TK008` | `demo_nd008` | Hồ Kim Ngân | `0900000008` | `ngan@example.invalid` | Khách hàng | Hoạt động |
| `TK009` | `demo_nd009` | Phan Tuấn Khang | `0900000009` | `khang@example.invalid` | Khách hàng và quản trị viên | Hoạt động |
| `TK010` | `demo_nd010` | Ngô Hải Yến | `0900000010` | `yen@example.invalid` | Quản trị viên | Hoạt động |
| `TK011` | `demo_nd011` | Vũ Thành Nam | `0900000011` | `nam@example.invalid` | Quản trị viên | Hoạt động |
| `TK012` | `demo_nd012` | Lương Thu Hoài | `0900000012` | `hoai@example.invalid` | Quản trị viên | Hoạt động |
| `TK013` | `demo_nd013` | Đặng Minh Khôi | `0900000013` | `khoi@example.invalid` | Quản trị viên đã ngừng quyền | Bị khóa |

### Địa chỉ nhận hàng của khách mẫu

Tất cả địa chỉ mẫu thuộc TP. Hồ Chí Minh. Số điện thoại nhận hàng trong seed trùng số điện thoại hồ sơ của từng khách.

| Mã khách | Mã địa chỉ | Nhãn | Số nhà, đường và phường |
|---|---|---|---|
| `ND001` | `DC001` | Công ty | 20 Nguyễn Huệ, Sài Gòn |
| `ND002` | `DC002` | Công ty | 20 Nguyễn Huệ, Sài Gòn |
| `ND003` | `DC003` | Nhà | 31 Lý Thường Kiệt, Diên Hồng |
| `ND004` | `DC004` | Nhà | 16 Điện Biên Phủ, Xuân Hòa |
| `ND005` | `DC005` | Văn phòng | 77 Nguyễn Thị Minh Khai, Sài Gòn |
| `ND006` | `DC006` | Nhà | 13 Nguyễn Văn Cừ, Chợ Quán |
| `ND007` | `DC007` | Nhà | 22 Cách Mạng Tháng Tám, Hòa Hưng |
| `ND008` | `DC008` | Nhà | 24 Pasteur, Sài Gòn |
| `ND009` | `DC009` | Cơ quan | 12 Hai Bà Trưng, Sài Gòn |

Đây là dữ liệu giả lập từ [seed SQL](../database/seed/seed_data.sql). Để xem dữ liệu đang lưu trong SSMS, mở `dbo.TAI_KHOAN` cho thông tin đăng nhập, `dbo.NGUOI_DUNG` cho hồ sơ, `dbo.KHACH_HANG` cho ngày bắt đầu và `dbo.DIA_CHI_NHAN_HANG` cho địa chỉ. Các bảng nối qua `MaNguoiDung` hoặc `MaKhachHang`.

BE nghe tại `http://localhost:3001`. FE gọi cùng origin qua proxy Vite. Có thể kiểm tra thực đơn trước khi đăng nhập:

```powershell
curl.exe -i 'http://localhost:3001/api/ban-hang/thuc-don'
```

Phiên, CSRF và khóa ký báo giá nằm trong bộ nhớ của một tiến trình BE. Khởi động lại BE yêu cầu đăng nhập và báo giá lại. Khi triển khai HTTPS, đặt `COOKIE_SECURE=true`. Các API A2–A10 dùng phiên QTV. Với FE cũ đang chạy local, có thể đặt tạm `LEGACY_PUBLIC_API=true` để chạy các màn hình cũ trong lúc cập nhật đăng nhập và CSRF.

## Kiểm thử

- `npm.cmd test` chạy ca kiểm thử HTTP với SQL giả lập.
- Để chạy kiểm thử tích hợp, dùng một DB dùng một lần bắt đầu bằng `BTL2_API_QA_`, dựng bằng script đầy đủ ở trên. Trong shell, cấu hình các biến `DB_*`, `PAYMENT_DEMO=true`, `BTL2_SQL_INTEGRATION=true` và `DEMO_SEED_PASSWORD`, rồi chạy `node --test test/ban-hang.integration.test.js`. Ca này ghi tài khoản, địa chỉ, giỏ, đơn, tiền, đánh giá và dữ liệu quản trị vào DB kiểm thử.
