-- Include từ run_1a.sql hoặc runner test chung của 2C. Kế thừa ProjectRoot và CSDL đang dùng.
:on error exit
:r "$(ProjectRoot)\database\schema\session_options.sql"
:r "$(ProjectRoot)\database\tests\schema.test.sql"
:r "$(ProjectRoot)\database\tests\seed_data.test.sql"
:r "$(ProjectRoot)\database\tests\trg_ctdh_tinhtien.test.sql"
:r "$(ProjectRoot)\database\tests\trg_dh_tinhphaitra.test.sql"

:r "$(ProjectRoot)\database\tests\semantic_1a.test.sql"

PRINT N'PASS 1A: lược đồ, ràng buộc, dữ liệu mẫu, hai trigger tính tiền và kiểm tra SEM bổ sung.';
GO
