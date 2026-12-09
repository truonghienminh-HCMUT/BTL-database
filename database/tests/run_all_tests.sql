-- Dành cho gói đã ghép đủ source; kế thừa ProjectRoot và database từ run_all.sql.
-- Thiếu file test sẽ dừng bằng SQLCMD, không báo PASS cho phần chưa kiểm thử.
:on error exit
:r "$(ProjectRoot)\database\tests\run_1a_tests.sql"
GO
:r "$(ProjectRoot)\database\tests\crud_2a.test.sql"
GO
:r "$(ProjectRoot)\database\tests\run_2b_tests.sql"
GO
:r "$(ProjectRoot)\database\tests\fn_tinhtruocdonhang.test.sql"
GO
-- Tên file dưới đây là giao diện bàn giao đề xuất cho 3A và 3B.
:r "$(ProjectRoot)\database\tests\sp_danhsachphienban.test.sql"
GO
:r "$(ProjectRoot)\database\tests\fn_sotienconphaihoan.test.sql"
GO
PRINT N'PASS: toàn bộ các bộ test SQL được include đã hoàn thành.';
GO
