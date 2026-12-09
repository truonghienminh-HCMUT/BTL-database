-- Mở DB demo mới trong SSMS rồi chạy script bằng tài khoản quản trị.
-- SQL Server phải có sẵn login btl2_app.
SET NOCOUNT ON;
IF COL_LENGTH(N'dbo.DON_HANG', N'SoTienGiaoDichKyVong') IS NULL
    THROW 57010, N'Hãy chọn database demo đã dựng theo lược đồ COD mới.', 1;
IF SUSER_ID(N'btl2_app') IS NULL
    THROW 57010, N'Hãy tạo login SQL Server btl2_app trước.', 1;
IF DATABASE_PRINCIPAL_ID(N'btl2_app') IS NULL
    CREATE USER [btl2_app] FOR LOGIN [btl2_app];
IF DATABASE_PRINCIPAL_ID(N'btl2_ban_hang') IS NULL
    CREATE ROLE [btl2_ban_hang];
IF IS_ROLEMEMBER(N'btl2_ban_hang', N'btl2_app') = 0
    ALTER ROLE [btl2_ban_hang] ADD MEMBER [btl2_app];

GRANT SELECT ON SCHEMA::dbo TO [btl2_ban_hang];
GRANT INSERT, UPDATE ON dbo.NGUOI_DUNG TO [btl2_ban_hang];
GRANT INSERT, UPDATE ON dbo.TAI_KHOAN TO [btl2_ban_hang];
GRANT INSERT ON dbo.KHACH_HANG TO [btl2_ban_hang];
GRANT INSERT, UPDATE, DELETE ON dbo.DIA_CHI_NHAN_HANG TO [btl2_ban_hang];
GRANT INSERT, UPDATE ON dbo.GIO_HANG TO [btl2_ban_hang];
GRANT INSERT, UPDATE, DELETE ON dbo.CHI_TIET_GIO_HANG TO [btl2_ban_hang];
GRANT INSERT, UPDATE ON dbo.DON_HANG TO [btl2_ban_hang];
GRANT INSERT ON dbo.CHI_TIET_DON_HANG TO [btl2_ban_hang];
GRANT INSERT ON dbo.LICH_SU_TRANG_THAI TO [btl2_ban_hang];
GRANT INSERT, UPDATE ON dbo.GIAO_DICH_THANH_TOAN TO [btl2_ban_hang];
GRANT INSERT, UPDATE ON dbo.DANH_GIA TO [btl2_ban_hang];
GRANT INSERT, UPDATE, DELETE ON dbo.DANH_MUC TO [btl2_ban_hang];
GRANT INSERT, UPDATE ON dbo.SAN_PHAM TO [btl2_ban_hang];
GRANT UPDATE ON dbo.PHIEN_BAN_SAN_PHAM TO [btl2_ban_hang];
GRANT INSERT, DELETE ON dbo.HINH_ANH_SAN_PHAM TO [btl2_ban_hang];
GRANT INSERT, UPDATE, DELETE ON dbo.DO_UONG_PHA_CHE TO [btl2_ban_hang];
GRANT INSERT, DELETE ON dbo.TOPPING TO [btl2_ban_hang];
GRANT INSERT, UPDATE ON dbo.MA_GIAM_GIA TO [btl2_ban_hang];
GRANT INSERT, DELETE ON dbo.AP_DUNG_MA_GIAM_GIA TO [btl2_ban_hang];
GRANT INSERT, UPDATE ON dbo.DON_VI_GIAO_HANG TO [btl2_ban_hang];
GRANT INSERT, DELETE ON dbo.SDT_DON_VI_GIAO_HANG TO [btl2_ban_hang];

GRANT EXECUTE ON dbo.sp_DanhSachPhienBan TO [btl2_ban_hang];
GRANT EXECUTE ON dbo.sp_ThemPhienBan TO [btl2_ban_hang];
GRANT EXECUTE ON dbo.sp_SuaPhienBan TO [btl2_ban_hang];
GRANT EXECUTE ON dbo.sp_XoaPhienBan TO [btl2_ban_hang];
GRANT EXECUTE ON dbo.sp_ThongKeBanChay TO [btl2_ban_hang];
GRANT SELECT ON dbo.fn_TinhTruocDonHang TO [btl2_ban_hang];
GRANT EXECUTE ON dbo.fn_SoTienConPhaiHoan TO [btl2_ban_hang];
