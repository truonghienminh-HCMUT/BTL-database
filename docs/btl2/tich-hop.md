# Chạy thử tích hợp 1A + 2A + 2B + 2C

`database/run_tich_hop_standalone.sql` là bản gộp tự chứa: tạo CSDL mới, cài lược đồ và trigger của 1A, trigger SC21 của 2B, nạp dữ liệu mẫu, cài hàm xếp hạng của 2C, cài SP của 2A và 2B, rồi chạy toàn bộ test của 1A, 2A, 2B, 2C.

1. Mở file trong SSMS, bật **Query → SQLCMD Mode**, rồi F5.
2. Tab Messages phải kết thúc bằng `PASS TÍCH HỢP 1A + 2A + 2B + 2C.`
3. Chạy lại thì đổi tên CSDL ở dòng `:setvar DatabaseName` (script không ghi đè CSDL cũ).
4. Demo trên CSDL vừa dựng: `docs/btl2/demo/demo-2b.sql` và `docs/btl2/demo/demo-2c.sql` (không cần SQLCMD Mode).

Sửa bất kỳ file nguồn nào thì sinh lại bản gộp: `python tools/build_2b.py` (Python 3, chỉ thư viện chuẩn). Nguồn module là `database/run_tich_hop_1a_2a_2b_2c.sql`.

Khi 3A, 3B đủ file, dùng runner chung `database/run_all.sql` (`python tools/build_sql.py all`); runner đó gọi `database/tests/run_all_tests.sql` của 2C.
