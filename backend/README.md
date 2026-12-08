# Backend BTL2 – Quản lý phiên bản sản phẩm

Backend sử dụng Node.js 24, Express 4 và SQL Server. Danh sách, thêm/sửa/xóa và báo cáo sử dụng các SP/hàm SQL đã phân công. FE dùng [API Contract v1](../docs/btl2/contracts/api-contract.md).

## Chuẩn bị SQL Server

Khi đủ phần 3B, chạy [`run_all.sql`](../database/run_all.sql) trong SQLCMD Mode với `ProjectRoot` tới thư mục gốc repo. Khi phát triển 3A, có thể tạo DB dev bằng các bước sau.

1. Chạy [`run_tich_hop_standalone.sql`](../database/run_tich_hop_standalone.sql) trong SQLCMD Mode. DB mặc định là `CO2013_BTL2_TichHop_2B`. Nếu DB đã tồn tại và cần dựng mới, đặt một tên `DatabaseName` khác.
2. Chọn đúng DB dev, rồi chạy lần lượt [`run_2c.sql`](../database/run_2c.sql), [`sp_danhsachphienban.sql`](../database/procedures/read/list/sp_danhsachphienban.sql) và [`sp_danhsachphienban.test.sql`](../database/tests/sp_danhsachphienban.test.sql). Bộ test SP 3A dùng dữ liệu seed chuẩn và chỉ đọc dữ liệu nguồn.
3. Cài hàm `fn_SoTienConPhaiHoan` vào cùng DB khi 3B bàn giao. A10 trả HTTP 503 nếu hàm chưa khả dụng.

Tài khoản BE dùng SQL Server Authentication. Trên DB dev, cấp `SELECT` cho `DANH_MUC`, `SAN_PHAM`, `DO_UONG_PHA_CHE`, `TOPPING`, `KHACH_HANG`, `NGUOI_DUNG` và `EXECUTE` cho 5 SP và 2 hàm mà API gọi. Cấp quyền hàm hoàn tiền sau khi hàm được cài. Dùng tài khoản quản trị riêng khi dựng database.

## Chạy Express

Chạy PowerShell từ thư mục gốc repo:

```powershell
Set-Location backend
npm.cmd ci
Copy-Item .env.example .env
```

Điền thông tin SQL Server vào `.env` và đặt `DB_NAME` đúng DB đã dựng. Dùng `DB_TRUST_CERT=true` khi chạy local với chứng chỉ tự ký. Với máy chủ có chứng chỉ hợp lệ, dùng `DB_TRUST_CERT=false`.

```powershell
npm.cmd run dev
```

BE nghe tại `http://localhost:3001`. Mở PowerShell khác để kiểm tra dữ liệu thật và lỗi nghiệp vụ:

```powershell
curl.exe -i 'http://localhost:3001/api/danh-muc'
curl.exe -i 'http://localhost:3001/api/phien-ban?MaDanhMuc=DM001&SapXepTheo=Gia&Chieu=DESC'
curl.exe -i 'http://localhost:3001/api/phien-ban?GiaTu=60000&GiaDen=30000'
```

Hai lệnh đầu trả HTTP 200 với danh mục và phiên bản tương ứng. Lệnh thứ ba trả HTTP 400 với `maLoi: 55001`.

Chạy `npm.cmd test` trong `backend/` để kiểm thử route và hợp đồng HTTP bằng kết quả SQL mô phỏng. Kiểm thử DB thật dùng runner SQL và các lệnh HTTP ở trên.
