:on error exit
:r "$(ProjectRoot)\database\tests\trg_ctdh_muakem.test.sql"
:r "$(ProjectRoot)\database\tests\sp_thongkebanchay.test.sql"
PRINT N'PASS 2B: trigger SC21 và SP thống kê bán chạy.';
GO
