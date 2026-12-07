# Hợp đồng SQL Phần 2

Phiên bản 1.1 — 07/12/2026 — phụ trách 2C. Nguồn: blueprint 6 vai; schema contract, DDL, trigger và seed 1A; ba SP và test 2A; trigger SC21, SP thống kê và test 2B; hàm và test 2C.

Giao diện 1A, 2A, 2B và 2C đã được đối chiếu từ source thực tế và kiểm thử PASS trên SQL Server (07/12/2026). Chỉ hai mục đánh dấu **đề xuất** cho 3A (`sp_DanhSachPhienBan`) và 3B (`fn_SoTienConPhaiHoan`) chưa có source; backend và frontend cần đối chiếu lại khi nhận code. Mọi thay đổi sau này phải tăng phiên bản contract.

### Lịch sử phiên bản

- **v1.1 (07/12/2026):** Chốt giao diện chính thức cho 2B (`vw_ViPhamMuaKem`, `trg_CTDH_MuaKem`, `trg_PB_MuaKem`, `sp_ThongKeBanChay` với 9 cột kết quả, tham số mặc định, CTE danh mục con và mã lỗi `53001–53004`, `53011–53013`); cập nhật `run_all_tests.sql` include `run_2b_tests.sql`; xác nhận chạy PASS tổ hợp 1A + 2A + 2B + 2C trên SQL Server.
- **v1.0 (04/12/2026):** Khởi tạo hợp đồng từ source 1A, 2A và hàm 2C; đề xuất giao diện cho 2B, 3A, 3B.

## Quy ước chung

MS SQL Server, T-SQL, schema `dbo`, SQL UTF-8 BOM, chuỗi Unicode `N'...'`. Tiền theo đồng. Mã trong bảng là `NVARCHAR(20)`. Một số tham số nhận `NVARCHAR(MAX)` để kiểm tra độ dài trước khi ghi, không có nghĩa cột lưu MAX. App dùng tham số SQL có kiểu, không ghép chuỗi câu lệnh.

Trạng thái phải dùng đúng schema contract: đơn `Hoàn tất`, `Đã hủy`; phiên bản `Đang bán`, `Tạm hết`, `Không khả dụng`; phương thức `COD`, `Trực tuyến`. Ba cột `ThanhTien`, `TongTienHang`, `TongTienPhaiTra` do trigger quản lý. Sửa giá hiện tại không đổi `DonGiaLucDat`.

SP và trigger báo lỗi qua `THROW`; hàm trả giá trị đặc biệt. Dải lỗi: 1A `51xxx`, 2A `52xxx`, 2B `53xxx`, 2C `54xxx`, 3A `55xxx`. Mã `54xxx` trong gói 2C dùng cho bộ test/điều kiện chạy, không được trả bởi hàm xếp hạng. Lỗi hệ thống SQL Server vẫn có thể xuất hiện và không được coi là mã nghiệp vụ đã chuẩn hóa.

## Danh mục 10 đối tượng

| Đối tượng | Chủ | Đầu ra / hành vi | Trạng thái source |
|---|---|---|---|
| `sp_ThemPhienBan` | 2A | Thêm một phiên bản; không có result set | Đã đọc & PASS test |
| `sp_SuaPhienBan` | 2A | Sửa một phiên bản; không có result set | Đã đọc & PASS test |
| `sp_XoaPhienBan` | 2A | Xóa phiên bản hợp lệ; không có result set | Đã đọc & PASS test |
| `trg_CTDH_TinhTien` | 1A | Tính tiền sau INSERT/UPDATE/DELETE chi tiết | Đã đọc & PASS test |
| `trg_DH_TinhPhaiTra` | 1A | Tính lại tổng sau INSERT/UPDATE đầu đơn | Đã đọc & PASS test |
| `trg_CTDH_MuaKem` | 2B | Kiểm tra SC21 nhiều dòng, cả hai vai (kèm `vw_ViPhamMuaKem` và `trg_PB_MuaKem`) | Đã đọc & PASS test |
| `sp_ThongKeBanChay` | 2B | Tổng hợp sản phẩm bán chạy (9 cột, CTE danh mục con) | Đã đọc & PASS test |
| `sp_DanhSachPhienBan` | 3A | Danh sách phiên bản lọc/sắp xếp | Chưa có (đề xuất) |
| `fn_XepHangKhachHang` | 2C | `NVARCHAR(200)`, hạng hoặc `LỖI:` | Đã triển khai & PASS test |
| `fn_SoTienConPhaiHoan` | 3B | Tiền còn phải hoàn hoặc mã âm | Chưa có (đề xuất) |

Tám trigger bổ sung trong `trg_1a_semantic.sql` (bao gồm `trg_CTGH_MuaKem` trên `CHI_TIET_GIO_HANG`) thuộc ràng buộc phần 1.1 của 1A, không làm tăng danh mục 10 đối tượng Phần 2 theo blueprint; runner vẫn chạy test 1A cho chúng.

## Hàm xếp hạng khách hàng (2C)

`dbo.fn_XepHangKhachHang(@MaKhachHang NVARCHAR(MAX), @Nam INT) RETURNS NVARCHAR(200)`.

Cả hai tham số bắt buộc, không có mặc định. Mã được bỏ dấu cách đầu/cuối, không được NULL/rỗng hoặc dài quá 40 byte UTF-16. Phải tồn tại trong `KHACH_HANG`. Năm không NULL, từ `YEAR(NgayBatDau)` đến `YEAR(GETDATE())`; năm hiện tại theo đồng hồ SQL Server. Dữ liệu thời gian trong dự án dùng giờ Việt Nam, máy SQL Server cần đặt đồng hồ phù hợp.

Hàm lấy đơn có `TrangThaiHienTai = N'Hoàn tất'`, `YEAR(ThoiDiemDat) = @Nam`, cùng khách. Đơn có trạng thái khác, kể cả đã thu tiền nhưng chưa hoàn tất, không được tính. Cộng tổng phải trả gồm phí giao, sau giảm giá. Không trừ hoàn tiền vì quy tắc SC16 chỉ hoàn đơn đã hủy. Đây là kết quả theo trạng thái hiện có khi gọi hàm, không phải ảnh chụp trạng thái ở cuối năm lịch sử.

| Điều kiện trước nâng hạng | Kết quả |
|---|---|
| Không có đơn hợp lệ | `Chưa có đơn` |
| Tổng >= 3.000.000 và số đơn >= 10 | `Vàng` |
| Tổng >= 1.000.000, chưa đạt Vàng | `Bạc` |
| Tổng > 0, chưa đạt Bạc | `Đồng` |

Cursor duyệt theo `ThoiDiemDat, MaDonHang`. Nhiều đơn cùng tháng vẫn cộng tiền/đếm đơn nhưng chỉ tính một tháng cho chuỗi. Tháng bị ngắt bắt đầu chuỗi mới. Chuỗi dài nhất >= 3 nâng một hạng: `Đồng` → `Bạc`, `Bạc` → `Vàng`; `Vàng` giữ nguyên. Chuỗi không nối qua năm và chuỗi 6 tháng không nâng hai hạng.

| Trường hợp lỗi, theo thứ tự kiểm tra | Giá trị trả |
|---|---|
| Mã NULL/rỗng/quá dài | `LỖI: Mã khách hàng phải có từ 1 đến 20 ký tự.` |
| Không có khách | `LỖI: Khách hàng không tồn tại.` |
| Năm sai | `LỖI: Năm phải từ năm khách bắt đầu sử dụng đến năm hiện tại.` |
| Có đơn hoàn tất nhưng tổng <= 0 | `LỖI: Tổng tiền đơn hoàn tất phải lớn hơn 0.` |

Nhánh cuối phát hiện dữ liệu trái SC07; dữ liệu hợp lệ không đi vào nhánh này. Lớp gọi kiểm tra tiền tố `LỖI:`, không phân tích thông báo thành mã số.

```sql
SELECT dbo.fn_XepHangKhachHang(N'ND004', 2026) AS HangKhachHang;
```

`HangKhachHang` là alias của truy vấn gọi, không phải result set riêng của scalar function.

## Ba SP CRUD của 2A

Thêm và sửa dùng cùng thứ tự tham số:

| Tham số | Kiểu thực tế | Mặc định |
|---|---|---|
| `@MaPhienBan` | `NVARCHAR(MAX)` | Không |
| `@MaSanPham` | `NVARCHAR(MAX)` | Không |
| `@TenPhienBan` | `NVARCHAR(MAX)` | Không |
| `@GiaBanHienTai` | `DECIMAL(19,0)` | Không |
| `@TrangThaiKhaDung` | `NVARCHAR(MAX)` | Không |
| `@DungTichMl` | `DECIMAL(9,2)` | `NULL` |
| `@KhoiLuongG` | `DECIMAL(9,2)` | `NULL` |

`sp_XoaPhienBan(@MaPhienBan NVARCHAR(MAX))`. Thành công không trả result set hoặc OUTPUT; không dùng số dòng affected làm thông báo thành công vì `SET NOCOUNT ON`. Các SP không có RETURN code nghiệp vụ riêng.

| Mã | Ý nghĩa |
|---|---|
| 52001 | Mã phiên bản trống/quá dài |
| 52002 | Mã đã tồn tại khi thêm |
| 52003 | Mã không tồn tại khi sửa/xóa |
| 52004 | Không có sản phẩm |
| 52005 | Sản phẩm ngừng kinh doanh khi thêm |
| 52006 | Tên trống/quá dài |
| 52007 | Trùng tên trong sản phẩm |
| 52008 | Giá NULL hoặc <= 0 |
| 52009 | Sản phẩm không thuộc đúng một loại |
| 52010 | Quy cách đồ uống sai |
| 52011 | Quy cách topping sai |
| 52012 | Trạng thái không hợp lệ |
| 52013 | Đã được dùng trong đơn, không xóa/đổi sản phẩm gốc |
| 52014 | Đã nằm trong giỏ, không xóa/đổi sản phẩm gốc |
| 52015 | Không được bỏ phiên bản cuối của sản phẩm |

Sửa giá/tên/trạng thái vẫn được phép khi đã bán; đổi `MaSanPham` thì bị chặn nếu đã có tham chiếu. Đồ uống cần dung tích dương và khối lượng NULL; topping cần dung tích NULL, khối lượng NULL hoặc dương. SP tự mở giao dịch khi chưa có; nếu được gọi trong giao dịch ngoài thì dùng savepoint. Khi `XACT_STATE() = -1`, bên gọi phải rollback toàn bộ giao dịch ngoài.

## Trigger tính tiền (1A) và trigger mua kèm SC21 (2B)

- **`trg_CTDH_TinhTien` (1A):** thu thập mã đơn từ `inserted` và `deleted`; cập nhật `ThanhTien = SoLuong × DonGiaLucDat`, rồi cộng theo đơn vào `TongTienHang` và tính `TongTienPhaiTra`.
- **`trg_DH_TinhPhaiTra` (1A):** chạy cả INSERT và UPDATE; đối chiếu chi tiết nếu phí, giảm giá hoặc cột tổng bị ghi. Có chặn đệ quy trực tiếp và xử lý nhiều dòng. Cả hai không có tham số/result set.
- **`trg_CTDH_MuaKem` (2B):** cài trong `database/triggers/business/trg_ctdh_muakem.sql` cùng view dùng chung `dbo.vw_ViPhamMuaKem` và trigger phụ `dbo.trg_PB_MuaKem` (AFTER UPDATE `MaSanPham` trên `PHIEN_BAN_SAN_PHAM`).
  - Xét cả vai dòng topping lẫn vai dòng đồ uống trên toàn bộ bảng ảo `inserted` (xử lý nhiều dòng).
  - Đặt `sp_settriggerorder` = `First` cho INSERT và UPDATE trên `CHI_TIET_DON_HANG` để kiểm tra SC21 trước khi trigger tính tiền 1A chạy; thoát sớm khi UPDATE không chạm 5 cột `MaDonHang`, `STTDong`, `MaPhienBan`, `SoLuong`, `STTDongMuaKem` (bao gồm lần cập nhật `ThanhTien` lồng nhau từ 1A).
  - Tách biệt vai trò với `trg_CTGH_MuaKem` của 1A (ràng buộc ngữ nghĩa mục 1.1 trên giỏ hàng).

| Mã | Khi nào phát sinh (2B trigger) |
|---|---|
| 53001 | Dòng có `STTDongMuaKem` không thuộc sản phẩm `TOPPING` |
| 53002 | Dòng được mua kèm không thuộc sản phẩm `DO_UONG_PHA_CHE` |
| 53003 | Số phần topping không chia hết cho số ly của dòng đồ uống |
| 53004 | `UPDATE PHIEN_BAN_SAN_PHAM.MaSanPham` làm dòng mua kèm đã bán vi phạm SC21 |

`ERROR_MESSAGE()` đã là câu tiếng Việt đầy đủ chỉ rõ mã đơn và số thứ tự dòng; backend có thể hiển thị nguyên văn.

## SP thống kê bán chạy (2B)

`dbo.sp_ThongKeBanChay(@TuNgay DATE = NULL, @DenNgay DATE = NULL, @MaDanhMuc NVARCHAR(20) = NULL, @SoLuongToiThieu INT = 1)`.

- `@TuNgay` / `@DenNgay` cho phép `NULL` (không giới hạn phía tương ứng); `@DenNgay` tính trọn ngày bằng `ThoiDiemDat < DATEADD(DAY, 1, @DenNgay)`.
- `@MaDanhMuc` rỗng/chỉ có khoảng trắng được chuẩn hóa thành `NULL` (bỏ lọc); khi có giá trị, CTE đệ quy tự mở rộng cả danh mục con theo `MaDanhMucCha`.
- `@SoLuongToiThieu` nếu truyền `NULL` được coi là `0`.
- Chỉ tính đơn có `TrangThaiHienTai = N'Hoàn tất'`. Doanh thu là `SUM(ct.ThanhTien)` (trước giảm giá cấp đơn, không cộng phí giao).
- Thứ tự trả về: `ORDER BY DoanhThu DESC, TongSoLuong DESC, sp.MaSanPham`.

| Cột kết quả (theo đúng thứ tự) | Kiểu | Ghi chú |
|---|---|---|
| `XepHang` | `BIGINT` | `RANK()` theo `DoanhThu DESC` |
| `MaSanPham` | `NVARCHAR(20)` | |
| `TenSanPham` | `NVARCHAR(120)` | |
| `TenDanhMuc` | `NVARCHAR(120)` | Danh mục trực tiếp của sản phẩm |
| `LoaiSanPham` | `NVARCHAR(10)` | `Đồ uống` hoặc `Topping` |
| `SoDon` | `INT` | `COUNT(DISTINCT dh.MaDonHang)` |
| `TongSoLuong` | `INT` | `SUM(ct.SoLuong)` |
| `DoanhThu` | `DECIMAL(38,0)` | `SUM(ct.ThanhTien)` (đồng) |
| `DonGiaBinhQuan` | `DECIMAL(19,0)` | `ROUND(SUM(ThanhTien) * 1.0 / SUM(SoLuong), 0)` (đồng) |

| Mã | Ý nghĩa lỗi (2B SP) |
|---|---|
| 53011 | `@TuNgay > @DenNgay`, hoặc `@DenNgay = '9999-12-31'` |
| 53012 | `@SoLuongToiThieu < 0` |
| 53013 | `@MaDanhMuc` không tồn tại trong `DANH_MUC` |

## Giao diện đề xuất cho các đối tượng chưa có source (3A, 3B)

Các tên tham số sau lấy từ blueprint; kiểu, mặc định, alias và mã lỗi cụ thể dưới đây cần chủ đối tượng xác nhận khi nộp source.

**`sp_DanhSachPhienBan` (3A):** đề xuất `@TuKhoa NVARCHAR(200) = NULL`, `@MaDanhMuc NVARCHAR(20) = NULL`, `@GiaTu DECIMAL(19,0) = NULL`, `@GiaDen DECIMAL(19,0) = NULL`, `@TrangThaiKhaDung NVARCHAR(20) = NULL`, `@SapXepTheo NVARCHAR(20) = N'Ten'`, `@Chieu NVARCHAR(4) = N'ASC'`. `NULL` bỏ bộ lọc; danh mục lấy cả con bằng CTE. Đề xuất sort `Ten`/`Gia`/`DanhMuc`, chiều `ASC`/`DESC`; tham số sort khác miền bị từ chối. Giá từ > giá đến dùng lỗi `55xxx`.

Đề xuất cột: `MaPhienBan NVARCHAR(20)`, `MaSanPham NVARCHAR(20)`, `TenSanPham NVARCHAR(120)`, `TenPhienBan NVARCHAR(80)`, `MaDanhMuc NVARCHAR(20)`, `TenDanhMuc NVARCHAR(120)`, `GiaBanHienTai DECIMAL(19,0)`, `TrangThaiKhaDung NVARCHAR(20)`, `DungTichMl`/`KhoiLuongG DECIMAL(9,2) NULL`, `LoaiSanPham NVARCHAR(20)`, `CoTheXoa BIT`. `CoTheXoa` theo blueprint chỉ phản ánh không có tham chiếu đơn/giỏ; SP xóa còn kiểm tra phiên bản cuối (`52015`). UI phải xử lý lỗi khi thao tác xóa thực tế. Mã lỗi và alias cuối chờ 3A.

**`fn_SoTienConPhaiHoan` (3B):** đề xuất `@MaDonHang NVARCHAR(MAX)`, trả `DECIMAL(19,0)`. Blueprint quy định `-1` mã trống/không có đơn; `-2` đơn chưa `Đã hủy`; `-3` còn giao dịch đang chờ; nếu hợp lệ trả số thu trực tuyến thành công trừ số hoàn thành công. COD không tính tiền phải hoàn. Đề xuất kiểm tra theo thứ tự `-1`, `-2`, `-3`; kiểu/mã quá dài và cách xử lý dữ liệu bất nhất chờ 3B. Không dùng `THROW` trong hàm.

## Giao diện test và ghép

`database/tests/run_all_tests.sql` kế thừa `ProjectRoot` và database từ `database/run_all.sql`, include lần lượt:

1. `database\tests\run_1a_tests.sql` (đúng một lần)
2. `database\tests\crud_2a.test.sql`
3. `database\tests\run_2b_tests.sql` (gồm `trg_ctdh_muakem.test.sql` và `sp_thongkebanchay.test.sql`)
4. `database\tests\fn_xephangkhachhang.test.sql`
5. Hai file test đề xuất chờ 3A/3B: `database\tests\sp_danhsachphienban.test.sql` và `database\tests\fn_sotienconphaihoan.test.sql`

Mỗi test phải `THROW` khi assertion sai, rollback dữ liệu thử cả khi lỗi và để `@@TRANCOUNT = 0` khi kết thúc. Runner dùng `:on error exit`. Chưa có file thì dừng, không thay bằng stub PASS.
