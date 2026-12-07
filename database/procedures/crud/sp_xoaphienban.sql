SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO
CREATE OR ALTER PROCEDURE dbo.sp_XoaPhienBan
    @MaPhienBan nvarchar(max)
AS
BEGIN
    SET NOCOUNT ON;
    SET ANSI_WARNINGS ON;
    SET ANSI_PADDING ON;
    SET ARITHABORT ON;
    SET CONCAT_NULL_YIELDS_NULL ON;
    SET NUMERIC_ROUNDABORT OFF;
    -- Giữ giao dịch ngoài của bên gọi nếu SQL Server còn cho phép rollback về savepoint.
    DECLARE @Ngoai int = @@TRANCOUNT, @SanPhamCu nvarchar(20);
    BEGIN TRY
        IF @Ngoai = 0 BEGIN TRANSACTION;
        ELSE SAVE TRANSACTION CRUD2A;
        SET @MaPhienBan = LTRIM(RTRIM(@MaPhienBan));
        IF NULLIF(@MaPhienBan,N'') IS NULL OR DATALENGTH(@MaPhienBan)>40
            THROW 52001, N'Mã phiên bản phải có từ 1 đến 20 ký tự.', 1;
        SELECT @SanPhamCu = MaSanPham FROM dbo.PHIEN_BAN_SAN_PHAM WITH (UPDLOCK,HOLDLOCK)
        WHERE MaPhienBan = @MaPhienBan;
        IF @SanPhamCu IS NULL
            THROW 52003, N'Không tìm thấy phiên bản.', 1;
        IF EXISTS (SELECT 1 FROM dbo.CHI_TIET_DON_HANG WITH (HOLDLOCK) WHERE MaPhienBan=@MaPhienBan)
            THROW 52013, N'Phiên bản đã có trong đơn hàng. Hãy giữ sản phẩm gốc và chuyển sang Không khả dụng nếu cần ngừng bán.', 1;
        DECLARE @SoGio int, @SoGioHoatDong int;
        SELECT @SoGio=COUNT(DISTINCT c.MaGioHang),
               @SoGioHoatDong=COUNT(DISTINCT CASE WHEN g.TrangThai=N'Đang hoạt động' THEN c.MaGioHang END)
        FROM dbo.CHI_TIET_GIO_HANG c WITH (HOLDLOCK)
        JOIN dbo.GIO_HANG g ON g.MaGioHang=c.MaGioHang
        WHERE c.MaPhienBan=@MaPhienBan;
        IF @SoGio>0
        BEGIN
            DECLARE @Loi nvarchar(2048)=CONCAT(N'Phiên bản đã nằm trong ',@SoGio,N' giỏ, gồm ',@SoGioHoatDong,N' giỏ đang hoạt động.');
            THROW 52014,@Loi,1;
        END;
        IF NOT EXISTS (SELECT 1 FROM dbo.PHIEN_BAN_SAN_PHAM WITH (UPDLOCK,HOLDLOCK)
                       WHERE MaSanPham=@SanPhamCu AND MaPhienBan<>@MaPhienBan)
            THROW 52015, N'Sản phẩm phải giữ ít nhất một phiên bản.', 1;
        DELETE dbo.PHIEN_BAN_SAN_PHAM WHERE MaPhienBan=@MaPhienBan;
        IF @Ngoai=0 COMMIT;
    END TRY
    BEGIN CATCH
        IF @Ngoai=0 AND XACT_STATE()<>0 ROLLBACK;
        ELSE IF @Ngoai>0 AND XACT_STATE()=1 ROLLBACK TRANSACTION CRUD2A;
        THROW;
    END CATCH;
END;
GO
