# BTL2 CO2013 – Online Coffee Store

Hệ thống quản lý và bán hàng quán cà phê trực tuyến (BTL2 môn Cơ sở dữ liệu – CO2013), gồm:
- **Database (`database/`)**: Lược đồ 22 bảng, dữ liệu mẫu, trigger, stored procedure, function và bộ kiểm thử SQL Server (đầy đủ 1A, 2A, 2B, 2C, 3A, 3B).
- **Backend (`backend/`)**: REST API sử dụng Node.js 24, Express và `mssql` ([API Contract](docs/btl2/contracts/api-contract.md)).
- **Frontend (`frontend/`)**: Giao diện React + TypeScript + Vite + Tailwind CSS.

---

## 1. Yêu cầu cài đặt

Trước khi chạy dự án trên máy mới, cần cài đặt sẵn:
1. **SQL Server** (cài trực tiếp trên Windows hoặc chạy qua Docker) và **SSMS** (SQL Server Management Studio).
2. **Node.js 24.x** (bắt buộc bản 24 để hỗ trợ `--env-file-if-exists=.env` và `--watch` trong [backend/package.json](backend/package.json)).
3. **pnpm** cho Frontend (nếu chưa có sẵn, chạy `corepack enable` bằng quyền Administrator hoặc dùng `corepack pnpm ...`).
4. **Python 3** (chỉ cần nếu bạn sửa file SQL nguồn và cần build lại file gộp).

---

## 2. Hướng dẫn chạy nhanh (Database + Backend + Frontend)

**Nếu đã có CSDL local**, chọn đúng DB hiện tại trong SSMS và chạy toàn bộ
[database/schema/extend_storefront.sql](database/schema/extend_storefront.sql) bằng tài khoản quản trị.
Để cập nhật quản lý phiên bản, sau đó chạy lần lượt [sp_SuaPhienBan](database/procedures/crud/sp_suaphienban.sql),
[sp_XoaPhienBan](database/procedures/crud/sp_xoaphienban.sql) và [sp_DanhSachPhienBan](database/procedures/read/list/sp_danhsachphienban.sql) trên cùng DB.
Nếu dựng DB mới theo bước dưới, bản gộp đã bao gồm các thay đổi này.

### Bước 1: Dựng Database trên SQL Server (SSMS)

1. Mở **SSMS**, kết nối vào SQL Server bằng tài khoản có quyền tạo database (`Windows Authentication` hoặc `sa`).
2. Mở file [database/run_all_standalone.sql](database/run_all_standalone.sql).
3. Trên thanh menu SSMS, bật **Query → SQLCMD Mode**.
4. Kiểm tra dòng `:setvar DatabaseName` ở đầu file (mặc định là `CO2013_BTL2_Coffee_B2C`).
   - Script **không xóa DB cũ**. Nếu DB trùng tên đã tồn tại, hãy đổi sang tên mới (chỉ gồm chữ cái, số, `_`) hoặc tự xóa DB cũ trước.
5. Đảm bảo không bôi đen đoạn code nào và nhấn **F5**.
6. Chờ đến khi tab **Messages** hiển thị dòng cuối:
   `PASS: toàn bộ các bộ test SQL được include đã hoàn thành.`

### Bước 2: Bật kết nối & cấp quyền cho Backend

1. **Đảm bảo SQL Server cho phép kết nối qua TCP/IP cổng `1433` và SQL Server Authentication:**
   - **Nếu dùng Docker SQL Server:** mặc định đã bật sẵn cả 2.
   - **Nếu cài SQL Server trực tiếp trên Windows:**
     - Trong SSMS: chuột phải vào Server → *Properties* → *Security* → chọn **SQL Server and Windows Authentication mode** → **OK**.
     - Trong *SQL Server Configuration Manager* → *SQL Server Network Configuration* → *Protocols* → bật **TCP/IP**, vào tab *IP Addresses* → mục *IPAll* đặt `TCP Port = 1433`.
     - Restart dịch vụ SQL Server.
2. **Tạo login `btl2_app`** (nếu chưa có) bằng cách mở **New Query** trong SSMS và chạy (thay mật khẩu theo ý bạn):
   ```sql
   IF SUSER_ID(N'btl2_app') IS NULL
       CREATE LOGIN [btl2_app] WITH PASSWORD = N'MatKhauSQLCuaBan123', CHECK_POLICY = OFF;
   ```
3. **Cấp quyền trên DB vừa dựng:**
   - Trên thanh công cụ SSMS, chọn đúng tên database ở bước 1 (ví dụ `CO2013_BTL2_Coffee_B2C`, không để ở `master`).
   - Mở file [backend/scripts/grant-demo-app.sql](backend/scripts/grant-demo-app.sql) và nhấn **F5** (không cần SQLCMD Mode).

### Bước 3: Cấu hình & chạy Backend (`backend/`)

1. Mở terminal tại thư mục `backend/` và cài thư viện:
   ```powershell
   cd backend
   npm ci
   ```
   *(Trên PowerShell có thể dùng `npm.cmd` thay `npm` nếu gặp lỗi ExecutionPolicy).*
2. Tạo file `backend/.env` bằng cách copy từ [backend/.env.example](backend/.env.example) và điền đầy đủ thông tin:
   ```env
   DB_SERVER=127.0.0.1
   DB_PORT=1433
   DB_NAME=CO2013_BTL2_Coffee_B2C
   DB_USER=btl2_app
   DB_PASSWORD=MatKhauSQLCuaBan123
   DB_TRUST_CERT=true
   PORT=3001
   PAYMENT_DEMO=true
   COOKIE_SECURE=false
   LEGACY_PUBLIC_API=false
   DEMO_SEED_PASSWORD=Demo123@
   ```
   - `DB_NAME`: phải trùng tên database đã dựng ở Bước 1.
   - `DB_PASSWORD`: mật khẩu của login `btl2_app` ở Bước 2.
   - `DEMO_SEED_PASSWORD`: mật khẩu đăng nhập website cho các tài khoản mẫu, mặc định `Demo123@`.
3. Cài mật khẩu web và voucher mẫu, rồi khởi động Backend:
   ```powershell
   npm run seed:demo-auth
   npm run dev
   ```
   Thành công khi thấy `BE BTL2 đang chạy tại http://localhost:3001`.
   Có thể kiểm tra nhanh API tại `http://localhost:3001/api/ban-hang/thuc-don`.

### Bước 4: Cài đặt & chạy Frontend (`frontend/`)

1. Mở **một terminal thứ 2** tại thư mục `frontend/`:
   ```powershell
   cd frontend
   pnpm install
   pnpm dev
   ```
   *(Nếu máy chưa có `pnpm` trong PATH nhưng đã cài sẵn `node_modules` hoặc có `corepack`, có thể dùng `corepack pnpm dev` hoặc `npm run dev`).*
2. Mở trình duyệt truy cập URL do Vite in ra (mặc định `http://localhost:5173`). Vite đã cấu hình proxy `/api` sang `http://localhost:3001` trong [frontend/vite.config.ts](frontend/vite.config.ts).

---

## 3. Các màn hình & tài khoản mẫu

### Đường dẫn trên trình duyệt
- `http://localhost:5173/` — Thực đơn cà phê (Storefront)
- `http://localhost:5173/profile` — Hồ sơ cá nhân
- `http://localhost:5173/admin/counter` — Đặt món tại quán, chọn thẻ rung, phiên bản và topping
- `http://localhost:5173/admin/orders` — Theo dõi, xử lý đơn và ghi nhận thu tiền tại quán
- `http://localhost:5173/admin/products` — Quản lý sản phẩm và ảnh
- `http://localhost:5173/admin/variants` — Quản lý phiên bản sản phẩm (CRUD 2A & lọc danh sách 3A)
- `http://localhost:5173/admin/reports` — Doanh thu, món bán chạy 2B và số tiền còn phải hoàn 3B

Khi thêm hoặc sửa sản phẩm, chọn **Chọn ảnh từ máy** để tải JPG, PNG hoặc WebP.
Tệp đã lưu nằm trong `backend/uploads/products/` theo mặc định. Có thể cấu hình thư mục khác
bằng `PRODUCT_IMAGE_DIR`. Khi chuyển dự án sang máy khác, sao chép thư mục ảnh cùng CSDL.

### Tài khoản mẫu
**13 tài khoản demo** có mật khẩu mặc định `Demo123@` sau khi chạy `npm run seed:demo-auth`.

| Tài khoản | Vai trò |
|---|---|
| `demo_nd001`, `demo_nd002`, `demo_nd003`, `demo_nd004`, `demo_nd005`, `demo_nd006`, `demo_nd007`, `demo_nd008` | Khách hàng |
| `demo_nd009` | Khách hàng và quản trị viên |
| `demo_nd010`, `demo_nd011`, `demo_nd012` | Quản trị viên |
| `demo_nd013` | Tài khoản bị khóa để demo kiểm tra đăng nhập |

Để thử cập nhật đơn theo thời gian thực, mở hai tab trong cùng trình duyệt và đăng nhập `demo_nd001` ở tab khách, `demo_nd010` ở tab quản trị. Danh sách đầy đủ có trong [hồ sơ mẫu](backend/README.md#tài-khoản-và-hồ-sơ-mẫu).

### Voucher mẫu

Voucher hiện ngay dưới banner. Ai cũng có thể xem và sao chép mã. Khi đặt đơn, hệ thống kiểm tra hiệu lực, phạm vi sản phẩm, giá trị đơn tối thiểu và số lượt dùng theo SC08–SC10 của BTL1.

| Mã | Mức giảm | Đơn tối thiểu | Giảm tối đa |
|---|---:|---:|---:|
| `BAYCHAO10` | 10% | 40.000 đ | 20.000 đ |
| `BAYCAFE12` | 12% | 60.000 đ | 30.000 đ |
| `BAYHEN15` | 15% | 80.000 đ | 40.000 đ |
| `BAYDEAL20` | 20% | 100.000 đ | 60.000 đ |

---

## 4. Kiểm thử & các lệnh thường dùng

- **Test unit Backend** (mock SQL):
  ```powershell
  cd backend
  npm test
  ```
- **Chạy riêng DB phần 1A**: mở [database/run_1a.sql](database/run_1a.sql) trong SSMS, bật **Query → SQLCMD Mode**, nhấn **F5** (DB mặc định: `CO2013_BTL2_Coffee_1A`, kết thúc bằng `PASS 1A`).
- **Chạy riêng DB tích hợp 1A + 2A + 2B + 2C**: mở [database/run_tich_hop_standalone.sql](database/run_tich_hop_standalone.sql), bật **Query → SQLCMD Mode**, nhấn **F5** (xem thêm [docs/btl2/tich-hop.md](docs/btl2/tich-hop.md)).
- **Chạy demo SQL trên DB đã dựng** (tự rollback dữ liệu thử): mở [docs/btl2/demo/demo-1a.sql](docs/btl2/demo/demo-1a.sql), [demo-2b.sql](docs/btl2/demo/demo-2b.sql) hoặc [demo-2c.sql](docs/btl2/demo/demo-2c.sql), chọn đúng DB rồi **F5**.

---

## 5. Xử lý lỗi thường gặp

- **`51001: Tên CSDL đã tồn tại` (SSMS):** Đổi giá trị `:setvar DatabaseName` ở đầu file SQL sang tên khác hoặc xóa DB cũ rồi chạy lại.
- **`EADDRINUSE: address already in use ::1:3001` (Backend):** Cổng `3001` đang bị tiến trình `node` cũ chiếm giữ. Tìm và tắt tiến trình trên cổng `3001` (`Get-NetTCPConnection -LocalPort 3001 -State Listen` → `Stop-Process -Id <PID> -Force`) hoặc đổi `PORT` trong `.env` và `frontend/vite.config.ts`.
- **`Mã lỗi SQL: 57003 — Vui lòng đăng nhập hoặc kiểm tra thông tin đăng nhập` (Web):** Thiếu `LEGACY_PUBLIC_API=true` trong `backend/.env` hoặc chưa khởi động lại Backend sau khi sửa `.env`.
- **`ECONNREFUSED 127.0.0.1:1433` hoặc `Login failed for user 'btl2_app'`:** SQL Server chưa chạy, chưa bật TCP/IP cổng `1433`, chưa bật Mixed Mode, hoặc sai `DB_PASSWORD` / chưa chạy [grant-demo-app.sql](backend/scripts/grant-demo-app.sql) trên đúng DB.

---

## 6. Phát triển và ghép bài SQL

- Sửa SQL ở các file riêng trong `database/schema`, `seed`, `triggers`, `procedures`, `functions`, `tests`; **không sửa trực tiếp logic trong các file gộp** (`run_all_standalone.sql`, `run_1a.sql`, `run_tich_hop_standalone.sql`).
- Không tự ý đổi tên bảng/cột, kiểu dữ liệu, miền trạng thái, khóa hoặc mã dữ liệu mẫu trong [Schema Contract](docs/btl2/contracts/schema-contract.md).
- `run_1a_modular.sql`, `run_all.sql` và `run_1a_tests.sql` là runner dạng module (chỉ khi chạy trực tiếp dạng module mới cần `ProjectRoot` tuyệt đối tới thư mục gốc). Ưu tiên dùng bản gộp tự chứa.
- Khi sửa file SQL nguồn, mở Terminal tại thư mục gốc và chạy Python 3 để sinh lại bản gộp:
  ```powershell
  python tools/build_sql.py all    # Sinh database/run_all_standalone.sql
  python tools/build_sql.py 1a     # Sinh database/run_1a.sql
  python tools/build_sql.py tests  # Sinh database/tests/run_1a_tests_standalone.sql
  python tools/build_2b.py         # Sinh database/run_tich_hop_standalone.sql
  ```
- Các file SQL dùng UTF-8 BOM; khi ghi dữ liệu từ phiên SSMS mới lên bảng có filtered index, cần chạy các tùy chọn phiên trong [database/schema/session_options.sql](database/schema/session_options.sql).

| Vai | File SQL cần ghép (tương đối từ thư mục gốc) |
|---|---|
| 2A | `database/procedures/crud/sp_themphienban.sql`, `sp_suaphienban.sql`, `sp_xoaphienban.sql` |
| 2B | `database/triggers/business/trg_ctdh_muakem.sql`, `database/procedures/read/aggregate/sp_thongkebanchay.sql` |
| 2C | `database/functions/fn1/fn_tinhtruocdonhang.sql`, `database/tests/run_all_tests.sql` |
| 3A | `database/procedures/read/list/sp_danhsachphienban.sql` |
| 3B | `database/functions/fn2/fn_sotienconphaihoan.sql` |

---

## 7. Tài liệu & Kết quả kiểm thử

- [Schema Contract](docs/btl2/contracts/schema-contract.md): tên cột, kiểu, khóa, trạng thái và lưu ý tích hợp.
- [API Contract](docs/btl2/contracts/api-contract.md): đặc tả các endpoint Backend.
- [Báo cáo 1A](docs/btl2/report-final/phan-1a.md): lược đồ, dữ liệu mẫu, SC01–SC21, trigger, mã lỗi, demo và phạm vi bảo đảm.
- [Đóng góp 1A](docs/btl2/contributions/1a.md) | [Log kiểm thử 1A](docs/btl2/test-results-1a.txt).
- [Hướng dẫn Backend chi tiết](backend/README.md).

Bộ kiểm thử 1A đã chạy trên SQL Server 2025 ngày 28/11/2026 lúc 21:55 (UTC+7): DDL00–34, SEED01–13, CT01–08, DH01–05 và SEM1–13 đều PASS, tổng cộng 74 mục.
