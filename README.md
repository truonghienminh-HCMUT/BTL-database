# BTL2 CO2013 – Online Coffee Store (1A)

Phần 1A gồm lược đồ 22 bảng, dữ liệu mẫu, 2 trigger tính tiền (2.2.2), 8 trigger kiểm tra liên bảng (1.1), bộ kiểm thử và hợp đồng lược đồ.

## Chạy phần 1A

1. Giải nén toàn bộ ZIP vào thư mục bất kỳ. Mở SSMS, kết nối SQL Server trên máy của mình (ví dụ `localhost`, Windows Authentication, quyền tạo database).
2. Mở `database/run_1a.sql`, bật **Query → SQLCMD Mode**. Không cần chỉnh đường dẫn hoặc cài Python.
3. Database mặc định: `CO2013_BTL2_Coffee_1A`. Nếu đã tồn tại, đổi `DatabaseName` ở đầu file sang tên mới (chữ cái, số, gạch dưới). Script không xóa database cũ.
4. Bỏ vùng bôi đen và F5. Xem 22 bảng trong Results và dòng `PASS 1A` trong Messages.

Nếu cần chạy riêng bộ test, dùng `python tools/build_sql.py tests` để tạo `database/tests/run_1a_tests_standalone.sql`, mở file này, chọn đúng database đã dựng (không chọn master), bật SQLCMD Mode và F5.

Demo: mở `docs/btl2/demo/demo-1a.sql`, chọn đúng database và F5. Script tự rollback dữ liệu thử. Xem kết quả dự kiến trong báo cáo.

## Phát triển và ghép bài

- Sửa SQL ở các file riêng trong `database/schema`, `seed`, `triggers`, `tests` và các thư mục theo phân công; không sửa logic trực tiếp trong file SQL gộp.
- Không tự ý đổi tên bảng/cột, kiểu dữ liệu, miền trạng thái, khóa hoặc mã dữ liệu mẫu trong Schema Contract. Backend dùng cấu hình kết nối SQL Server của máy chạy ứng dụng.
- `run_1a_modular.sql`, `run_all.sql` và `run_1a_tests.sql` là runner dạng module. Chỉ khi chạy trực tiếp dạng module mới cần `ProjectRoot` tuyệt đối tới thư mục chứa README. Ưu tiên bản gộp tự chứa.
- Khi sửa nguồn, mở Terminal tại thư mục chứa README và chạy Python 3 (chỉ thư viện chuẩn):

  ```text
  python tools/build_sql.py 1a
  python tools/build_sql.py tests
  ```

  Có thể dùng `py -3` thay `python` trên Windows.

| Vai | File SQL cần ghép (tương đối từ thư mục gói) |
|---|---|
| 2A | `database/procedures/crud/sp_themphienban.sql`, `sp_suaphienban.sql`, `sp_xoaphienban.sql` cùng thư mục |
| 2B | `database/triggers/business/trg_ctdh_muakem.sql`, `database/procedures/read/aggregate/sp_thongkebanchay.sql` |
| 2C | `database/functions/fn1/fn_xephangkhachhang.sql`, `database/tests/run_all_tests.sql` |
| 3A | `database/procedures/read/list/sp_danhsachphienban.sql` |
| 3B | `database/functions/fn2/fn_sotienconphaihoan.sql` |

Runner test chung của 2C gọi bộ test 1A đúng một lần, dùng cùng `ProjectRoot` và database:

```sql
:r "$(ProjectRoot)\database\tests\run_1a_tests.sql"
```

Sau khi đủ các file, chạy `python tools/build_sql.py all` để sinh `database/run_all_standalone.sql`. Mở bản gộp trong SSMS, bật SQLCMD Mode và F5; không cần chỉnh đường dẫn. Tên database tích hợp mặc định: `CO2013_BTL2_Coffee_B2C`. Tool báo thiếu file nếu chưa đủ phần của nhóm. Không dùng bản gộp cũ sau khi thay đổi nguồn.

Runner tích hợp cài trigger 2B trước seed, rồi đến các hàm/SP và test chung. Các test sửa dữ liệu cần rollback. Các file SQL dùng UTF-8 BOM; khi ghi dữ liệu từ phiên mới, áp dụng `database/schema/session_options.sql` (tùy chọn phiên cho filtered index).

## Tài liệu

- [Schema Contract](docs/btl2/contracts/schema-contract.md): tên cột, kiểu, khóa, trạng thái và lưu ý tích hợp.
- [Báo cáo 1A](docs/btl2/report-final/phan-1a.md): lược đồ, dữ liệu mẫu, SC01–SC21, trigger, mã lỗi, demo và phần còn phụ thuộc nhóm.
- [Đóng góp 1A](docs/btl2/contributions/1a.md).
- [Log kiểm thử](docs/btl2/test-results-1a.txt).

## Kết quả kiểm thử

Bộ kiểm thử đã chạy trên SQL Server 2025 ngày 28/11/2026 lúc 21:55 (UTC+7): DDL00–34, SEED01–13, CT01–08, DH01–05 và SEM1–13 đều PASS, tổng cộng 74 mục. Hai cảnh báo NULL không làm dừng test. Log lưu lần thực thi với tên database khi kiểm thử; logic SQL hiện tại không đổi, tên database mặc định đã được chuẩn hóa. Chưa chạy lại gói bàn giao hoặc demo SQL; test tích hợp thực hiện khi đủ phần của nhóm. Phạm vi bảo đảm SC01–SC21 được mô tả trong báo cáo.
