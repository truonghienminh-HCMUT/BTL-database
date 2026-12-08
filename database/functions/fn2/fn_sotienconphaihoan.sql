SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

CREATE OR ALTER FUNCTION dbo.fn_SoTienConPhaiHoan
(
    @MaDonHang NVARCHAR(MAX)
)
RETURNS DECIMAL(19,0)
AS
BEGIN
    SET @MaDonHang = LTRIM(RTRIM(@MaDonHang));
    IF NULLIF(@MaDonHang, N'') IS NULL OR DATALENGTH(@MaDonHang) > 40
        RETURN -1;

    DECLARE @TrangThaiHienTai NVARCHAR(20);
    SELECT @TrangThaiHienTai = TrangThaiHienTai
    FROM dbo.DON_HANG
    WHERE MaDonHang = @MaDonHang;

    IF @TrangThaiHienTai IS NULL
        RETURN -1;

    IF @TrangThaiHienTai <> N'Đã hủy'
        RETURN -2;

    DECLARE @DaThu DECIMAL(19,0) = 0;
    DECLARE @DaHoan DECIMAL(19,0) = 0;
    DECLARE @LoaiGiaoDich NVARCHAR(20);
    DECLARE @PhuongThuc NVARCHAR(20);
    DECLARE @TrangThai NVARCHAR(20);
    DECLARE @SoTien DECIMAL(19,0);

    DECLARE gd_cursor CURSOR LOCAL FAST_FORWARD FOR
        SELECT LoaiGiaoDich, PhuongThuc, TrangThai, SoTien
        FROM dbo.GIAO_DICH_THANH_TOAN
        WHERE MaDonHang = @MaDonHang
        ORDER BY ThoiDiemKhoiTao ASC, MaGiaoDich ASC;

    OPEN gd_cursor;
    FETCH NEXT FROM gd_cursor INTO @LoaiGiaoDich, @PhuongThuc, @TrangThai, @SoTien;

    WHILE @@FETCH_STATUS = 0
    BEGIN
        IF @TrangThai = N'Đang chờ'
        BEGIN
            CLOSE gd_cursor;
            DEALLOCATE gd_cursor;
            RETURN -3;
        END;

        IF @TrangThai = N'Thành công'
        BEGIN
            IF @LoaiGiaoDich = N'Thu tiền' AND @PhuongThuc <> N'COD'
                SET @DaThu = @SoTien;
            ELSE IF @LoaiGiaoDich = N'Hoàn tiền'
                SET @DaHoan = @DaHoan + @SoTien;
        END;

        FETCH NEXT FROM gd_cursor INTO @LoaiGiaoDich, @PhuongThuc, @TrangThai, @SoTien;
    END;

    CLOSE gd_cursor;
    DEALLOCATE gd_cursor;

    RETURN @DaThu - @DaHoan;
END;
GO
