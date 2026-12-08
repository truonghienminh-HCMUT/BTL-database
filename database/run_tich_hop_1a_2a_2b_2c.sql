:setvar ProjectRoot "."
:setvar DatabaseName "CO2013_BTL2_TichHop_2B"
:on error exit
:r "$(ProjectRoot)\database\schema\create_database.sql"
:r "$(ProjectRoot)\database\schema\session_options.sql"
:r "$(ProjectRoot)\database\schema\create_tables.sql"
:r "$(ProjectRoot)\database\triggers\derived\trg_ctdh_tinhtien.sql"
:r "$(ProjectRoot)\database\triggers\derived\trg_dh_tinhphaitra.sql"
:r "$(ProjectRoot)\database\triggers\business\trg_1a_semantic.sql"
:r "$(ProjectRoot)\database\triggers\business\trg_ctdh_muakem.sql"
GO
:r "$(ProjectRoot)\database\schema\session_options.sql"
:r "$(ProjectRoot)\database\seed\seed_data.sql"
:r "$(ProjectRoot)\database\functions\fn1\fn_xephangkhachhang.sql"
GO
:r "$(ProjectRoot)\database\procedures\crud\sp_themphienban.sql"
GO
:r "$(ProjectRoot)\database\procedures\crud\sp_suaphienban.sql"
GO
:r "$(ProjectRoot)\database\procedures\crud\sp_xoaphienban.sql"
GO
:r "$(ProjectRoot)\database\procedures\read\aggregate\sp_thongkebanchay.sql"
GO
:r "$(ProjectRoot)\database\tests\run_1a_tests.sql"
:r "$(ProjectRoot)\database\tests\crud_2a.test.sql"
GO
PRINT N'PASS 2A: thêm, sửa, xóa phiên bản.';
GO
:r "$(ProjectRoot)\database\tests\run_2b_tests.sql"
:r "$(ProjectRoot)\database\tests\fn_xephangkhachhang.test.sql"
GO
SELECT t.name AS BangDuLieu, SUM(p.rows) AS SoDong
FROM sys.tables AS t JOIN sys.partitions AS p ON p.object_id = t.object_id AND p.index_id IN (0, 1)
GROUP BY t.name ORDER BY t.name;
PRINT N'PASS TÍCH HỢP 1A + 2A + 2B + 2C.';
GO
