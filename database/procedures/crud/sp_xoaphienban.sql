SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO
CREATE OR ALTER PROCEDURE dbo.sp_XoaPhienBan
    @MaPhienBan nvarchar(max),
    @XoaMem bit = 0
AS
BEGIN
    SET NOCOUNT ON;
    SET ANSI_WARNINGS ON;
    SET ANSI_PADDING ON;
    SET ARITHABORT ON;
    SET CONCAT_NULL_YIELDS_NULL ON;
    SET NUMERIC_ROUNDABORT OFF;
    -- Giữ giao dịch ngoài của bên gọi nếu SQL Server còn cho phép rollback về savepoint.
    DECLARE @Ngoai int = @@TRANCOUNT, @SanPhamCu nvarchar(20), @DaXoa bit;
    BEGIN TRY
        IF @Ngoai = 0 BEGIN TRANSACTION;
        ELSE SAVE TRANSACTION CRUD2A;
        SET @MaPhienBan = LTRIM(RTRIM(@MaPhienBan));
        IF NULLIF(@MaPhienBan,N'') IS NULL OR DATALENGTH(@MaPhienBan)>40
            THROW 52001, N'Mã phiên bản phải có từ 1 đến 20 ký tự.', 1;
        SELECT @SanPhamCu = MaSanPham, @DaXoa = DaXoa FROM dbo.PHIEN_BAN_SAN_PHAM WITH (UPDLOCK,HOLDLOCK)
        WHERE MaPhienBan = @MaPhienBan;
        IF @SanPhamCu IS NULL OR (@DaXoa=1 AND ISNULL(@XoaMem,0)=0)
            THROW 52003, N'Không tìm thấy phiên bản.', 1;
        IF @DaXoa=1
        BEGIN
            IF @Ngoai=0 COMMIT;
            RETURN;
        END;

        DECLARE @CoTrongDon bit = 0;
        IF EXISTS (SELECT 1 FROM dbo.CHI_TIET_DON_HANG WITH (HOLDLOCK) WHERE MaPhienBan=@MaPhienBan)
            SET @CoTrongDon=1;
        DECLARE @SoGio int, @SoGioHoatDong int;
        SELECT @SoGio=COUNT(DISTINCT c.MaGioHang),
               @SoGioHoatDong=COUNT(DISTINCT CASE WHEN g.TrangThai=N'Đang hoạt động' THEN c.MaGioHang END)
        FROM dbo.CHI_TIET_GIO_HANG c WITH (HOLDLOCK)
        JOIN dbo.GIO_HANG g ON g.MaGioHang=c.MaGioHang
        WHERE c.MaPhienBan=@MaPhienBan;

        IF @XoaMem=1 AND (@CoTrongDon=1 OR @SoGio>0)
        BEGIN
            DELETE c
            FROM dbo.CHI_TIET_GIO_HANG c
            JOIN dbo.GIO_HANG g ON g.MaGioHang=c.MaGioHang AND g.TrangThai=N'Đang hoạt động'
            WHERE c.MaPhienBan=@MaPhienBan OR EXISTS (
                SELECT 1 FROM dbo.CHI_TIET_GIO_HANG p
                WHERE p.MaGioHang=c.MaGioHang AND p.STTDong=c.STTDongMuaKem AND p.MaPhienBan=@MaPhienBan
            );
            UPDATE dbo.PHIEN_BAN_SAN_PHAM
            SET DaXoa=1, TrangThaiKhaDung=N'Không khả dụng'
            WHERE MaPhienBan=@MaPhienBan;
            IF @Ngoai=0 COMMIT;
            RETURN;
        END;

        IF @CoTrongDon=1
            THROW 52013, N'Phiên bản đã có trong đơn hàng. Hãy xác nhận xóa mềm để giữ lịch sử đơn.', 1;
        IF @SoGio>0
        BEGIN
            DECLARE @Loi nvarchar(2048)=CONCAT(N'Phiên bản đã nằm trong ',@SoGio,N' giỏ, gồm ',@SoGioHoatDong,N' giỏ đang hoạt động.');
            THROW 52014,@Loi,1;
        END;
        IF NOT EXISTS (SELECT 1 FROM dbo.PHIEN_BAN_SAN_PHAM WITH (UPDLOCK,HOLDLOCK)
                       WHERE MaSanPham=@SanPhamCu AND MaPhienBan<>@MaPhienBan AND DaXoa=0)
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
