-- Bản tích hợp. Chạy sau khi đủ toàn bộ các file của 2A, 2B, 2C, 3A và 3B.
-- SSMS: Query > SQLCMD Mode. Đặt ProjectRoot là đường dẫn tuyệt đối tới thư mục gói.
:setvar ProjectRoot "."
:setvar DatabaseName "CO2013_BTL2_Coffee_B2C"
:on error exit

-- 1A: CSDL riêng, lược đồ và trigger 2.2.2.
:r "$(ProjectRoot)\database\schema\create_database.sql"
:r "$(ProjectRoot)\database\schema\session_options.sql"
:r "$(ProjectRoot)\database\schema\create_tables.sql"
:r "$(ProjectRoot)\database\triggers\derived\trg_ctdh_tinhtien.sql"
:r "$(ProjectRoot)\database\triggers\derived\trg_dh_tinhphaitra.sql"
:r "$(ProjectRoot)\database\triggers\business\trg_1a_semantic.sql"

-- 2B: Trigger SC21 phải có trước khi nạp seed.
:r "$(ProjectRoot)\database\triggers\business\trg_ctdh_muakem.sql"
GO
:r "$(ProjectRoot)\database\seed\seed_data.sql"

-- Hàm của 2C và 3B, procedure của 2A, 3A và 2B.
:r "$(ProjectRoot)\database\functions\fn1\fn_xephangkhachhang.sql"
GO
:r "$(ProjectRoot)\database\functions\fn2\fn_sotienconphaihoan.sql"
GO
:r "$(ProjectRoot)\database\procedures\crud\sp_themphienban.sql"
GO
:r "$(ProjectRoot)\database\procedures\crud\sp_suaphienban.sql"
GO
:r "$(ProjectRoot)\database\procedures\crud\sp_xoaphienban.sql"
GO
:r "$(ProjectRoot)\database\procedures\read\list\sp_danhsachphienban.sql"
GO
:r "$(ProjectRoot)\database\procedures\read\aggregate\sp_thongkebanchay.sql"
GO

-- 2C điều phối test chung. File này include run_1a_tests.sql đúng một lần (xem README).
:r "$(ProjectRoot)\database\tests\run_all_tests.sql"
GO

:r "$(ProjectRoot)\database\schema\extend_storefront.sql"
