# Chạy thử tích hợp 1A + 2A + 2B

`database/run_tich_hop_standalone.sql` là bản gộp tự chứa: tạo CSDL mới, cài lược đồ và trigger của 1A, trigger SC21 của 2B, nạp dữ liệu mẫu, cài SP của 2A và 2B, rồi chạy toàn bộ test của 1A, 2A, 2B.

1. Mở file trong SSMS, bật **Query → SQLCMD Mode**, rồi F5.
2. Tab Messages phải kết thúc bằng `PASS TÍCH HỢP 1A + 2A + 2B.`
3. Chạy lại thì đổi tên CSDL ở dòng `:setvar DatabaseName` (script không ghi đè CSDL cũ).

Sửa bất kỳ file nguồn nào thì sinh lại bản gộp: `python tools/build_2b.py` (Python 3, chỉ thư viện chuẩn). Nguồn module là `database/run_tich_hop_1a_2a_2b.sql`.

Khi 2C, 3A, 3B đủ file, dùng runner chung `database/run_all.sql` của 1A (`python tools/build_sql.py all`). 2C include `database/tests/run_2b_tests.sql` vào `run_all_tests.sql`.
