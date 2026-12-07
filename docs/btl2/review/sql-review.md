# Review SQL Phần 2 (Vai 2C)

Cập nhật ngày 07/12/2026. Phạm vi đã đọc source **và chạy kiểm thử thực tế trên SQL Server**: lược đồ, seed, hai trigger tính tiền và tám trigger ngữ nghĩa của 1A; ba SP CRUD và bộ test của 2A; view/hai trigger SC21, SP thống kê bán chạy và bộ test của 2B; hàm xếp hạng khách hàng, test và kịch bản demo của 2C. Chỉ còn 3A và 3B chưa có source.

## Kết quả chạy tích hợp 1A + 2A + 2B + 2C (07/12/2026)

Chạy từ CSDL trống bằng `SQLCMD` trên SQL Server local (Windows Authentication), nạp lược đồ 1A → trigger tính tiền & ngữ nghĩa 1A → trigger SC21 2B → seed 1A → hàm 2C → SP 2A & 2B → toàn bộ test 1A, 2A, 2B, 2C và demo 2C:

- **1A:** PASS toàn bộ `DDL00–34`, `SEED01–13`, `CT01–08`, `DH01–05`, `SEM1–13` (`PASS 1A`).
- **2A:** PASS toàn bộ luồng thêm/sửa/xóa và 16 ca lỗi (`PASS CRUD 2A`).
- **2B:** PASS `TRG00–14` (14 ca trigger SC21 + dữ liệu mẫu sạch) và `TK01–12` (12 ca SP thống kê bán chạy khớp từng dòng kỳ vọng) (`PASS 2B`).
- **2C:** PASS 16 ca kết quả xếp hạng/nâng hạng và 7 ca lỗi tham số, rollback sạch fixture `QA2C%` (`PASS 2C`); `demo-2c.sql` trên seed 2026 trả khớp 5/5 khách hàng (`ND001` Vàng, `ND002` Bạc, `ND003` Đồng, `ND004` Bạc, `ND008` Chưa có đơn) và ví dụ lỗi `LỖI: Khách hàng không tồn tại.`. Kiểm tra cài đè bằng `database/run_2c.sql` (`CREATE OR ALTER`) và chạy lại test đều PASS.

## Điểm cần báo nhóm

| Mục | Bằng chứng và ảnh hưởng | Hướng xử lý |
|---|---|---|
| Tài liệu khóa lịch sử không đồng bộ | Blueprint ghi `MaLichSu`; `create_tables.sql` dùng `STTTrongDon` trong PK ghép `(MaDonHang, STTTrongDon)`. Báo cáo 1A mục Bàn giao đã ghi quyết định này. | Contract 2C bám DDL hiện có; chủ tài liệu đồng bộ báo cáo cuối trước khi nộp. Không phải lỗi chạy SQL. |
| Mã giảm phần trăm có thể lệch nếu sửa chi tiết riêng lẻ | `trg_CTDH_TinhTien` thay đổi `TongTienHang`; `trg_DH_MaGiamGia` chỉ kiểm tra công thức khi ghi `SoTienGiamGia`/`MaGiamGia`/`ThoiDiemDat`. Một `UPDATE` số lượng làm tổng thay đổi không tự cập nhật lại tiền giảm. | Luồng nghiệp vụ (backend 3A) phải tính lại tiền giảm trong cùng transaction hoặc không cho sửa chi tiết đơn đã chốt. |
| Trạng thái `Hoàn tất` không đồng nghĩa DB đã tự đồng bộ lịch sử/thu tiền | Trigger lịch sử chỉ kiểm tra chuỗi hiện có, không bắt buộc mỗi đơn phải có lịch sử và không tự đồng bộ `DON_HANG.TrangThaiHienTai`. | Hàm 2C và SP2 2B đọc `TrangThaiHienTai` theo blueprint. Backend phải giữ SC13/SC18 trong cùng giao dịch. |
| Độ phủ test 2A còn một vài biên chưa kiểm riêng | `crud_2a.test.sql` PASS đầy đủ luồng chính và 16 ca lỗi nhưng chưa kiểm riêng mã `52009`, mã quá dài, một số tổ hợp quy cách NULL/âm hoặc tranh chấp đồng thời. | Có thể bổ sung ở phần 2A nếu còn thời gian; không có lỗi ở các ca đã chạy. |
| `CoTheXoa` theo blueprint chưa phản ánh điều kiện phiên bản cuối | Blueprint mô tả `CoTheXoa` của SP1 (3A) chỉ xét đơn/giỏ; `sp_XoaPhienBan` (2A) còn chặn phiên bản cuối bằng mã `52015`. | Đã ghi rõ trong `sql-contract.md` v1.1 để UI (3B) luôn bắt và hiện nguyên văn lỗi từ SP xóa. |
| Hai trigger SC21 trên giỏ (1A) và đơn (2B) | 1A giữ `trg_CTGH_MuaKem` (mục 1.1 trên `CHI_TIET_GIO_HANG`), 2B cài `trg_CTDH_MuaKem` + `trg_PB_MuaKem` (mục 2.2.1 trên `CHI_TIET_DON_HANG` và `PHIEN_BAN_SAN_PHAM`). Đã chạy kiểm thử cùng nhau, không xung đột. | Báo cáo 2B đã giải thích rõ sự khác biệt phạm vi và mục chấm để tránh bị hiểu nhầm lặp nội dung khi vấn đáp. |
| Runner tổng chờ 3A và 3B | `run_all.sql` và `run_all_tests.sql` cần thêm 2 file đối tượng và 2 file test của 3A/3B mới build trọn gói bằng `tools/build_sql.py all`. | Giữ nguyên cơ chế dừng khi thiếu file (không stub PASS); chạy lại `run_all` ngay sau khi 3A và 3B merge. |

## Kết quả review chi tiết từng nhóm

- **1A (`trg_CTDH_TinhTien`, `trg_DH_TinhPhaiTra`, `trg_1a_semantic.sql`):** Xử lý theo tập dòng bằng `inserted`/`deleted`, tính `ThanhTien` trước `TongTienHang` và `TongTienPhaiTra`, xử lý chuyển dòng sang đơn khác, có chặn đệ quy trực tiếp và dùng `UPDLOCK`/`HOLDLOCK`. Tất cả 74 mục test PASS khi chạy cùng trigger 2B.
- **2A (`sp_ThemPhienBan`, `sp_SuaPhienBan`, `sp_XoaPhienBan`):** Kiểm tra đầu vào bằng `NVARCHAR(MAX)` + `DATALENGTH`, phân loại sản phẩm theo lớp con, kiểm tra tham chiếu đơn/giỏ/phiên bản cuối, dùng transaction + savepoint và `THROW` mã `52001–52015`. PASS `crud_2a.test.sql`.
- **2B (`trg_ctdh_muakem.sql`, `sp_thongkebanchay.sql`):**
  - *Trigger SC21:* Thiết kế view `vw_ViPhamMuaKem` đóng vai truy vấn ASSERTION dùng chung cho `trg_CTDH_MuaKem` và `trg_PB_MuaKem` là sạch và tránh lặp logic; xử lý nhiều dòng và xét cả hai vai (dòng topping và dòng đồ uống); đặt `sp_settriggerorder` = `First` cho INSERT/UPDATE và thoát sớm khi chỉ cập nhật `ThanhTien` (tránh kiểm tra thừa khi 1A chạy lồng). Mã lỗi `53001–53004` rõ từng dòng.
  - *SP thống kê bán chạy:* Nối 5 bảng + `LEFT JOIN TOPPING`, lọc đơn `Hoàn tất`, biên ngày cuối cộng 1 ngày (`< DATEADD(DAY, 1, @DenNgay)` — có chặn tràn `'9999-12-31'`), mở rộng danh mục con bằng CTE đệ quy, dùng `COUNT(DISTINCT dh.MaDonHang)` tránh nhân đôi số đơn, `HAVING SUM(ct.SoLuong) >= @SoLuongToiThieu`, `RANK()`, `OPTION (RECOMPILE)`. Mã lỗi `53011–53013`. Giao diện thực tế (9 cột, tên cột `DonGiaBinhQuan`) đã được đồng bộ vào `sql-contract.md` v1.1 để 3A/3B bám đúng.
  - *Lưu ý nhỏ khi vấn đáp 2B:* Đổi loại sản phẩm trực tiếp trên bảng `TOPPING`/`DO_UONG_PHA_CHE` không có trigger riêng; báo cáo `2b.md` đã phân tích rõ đây là cấu hình cố định khi tạo sản phẩm.
- **2C (`fn_XepHangKhachHang`):** Kiểm tra mã/năm bằng giá trị trả về tiền tố `LỖI:` (không `THROW`), dùng `CURSOR LOCAL FAST_FORWARD` có `CLOSE`/`DEALLOCATE`, cộng tiền `DECIMAL(38,0)`, xử lý đúng nhiều đơn cùng tháng, ngắt tháng và nâng tối đa 1 hạng. Bộ test 23 ca độc lập (gồm các biên 999.999/1.000.000/2.999.999/3.000.000 và 9/10 đơn) và `demo-2c.sql` đều PASS.

## Các phần còn chờ source (3A, 3B)

| Đối tượng | Cần review khi nhận PR |
|---|---|
| `sp_DanhSachPhienBan` (3A) | CTE danh mục con; bộ lọc `NULL`; từ khóa trên cả tên SP và tên phiên bản; miền sort và chống SQL injection (không ghép chuỗi động); ổn định thứ tự; cột `CoTheXoa`; mã lỗi `55xxx` |
| `fn_SoTienConPhaiHoan` (3B) | Thứ tự kiểm tra `-1`/`-2`/`-3`; xử lý COD không hoàn; bỏ qua giao dịch thất bại; phát hiện giao dịch đang chờ; đóng và giải phóng cursor; không dùng `THROW` |
