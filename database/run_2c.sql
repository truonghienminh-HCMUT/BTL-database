-- Cài nhanh hàm xếp hạng khách hàng của 2C lên CSDL đã dựng (không cần bật SQLCMD Mode).
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO
CREATE OR ALTER FUNCTION dbo.fn_XepHangKhachHang
(
    @MaKhachHang NVARCHAR(MAX),
    @Nam INT
)
RETURNS NVARCHAR(200)
AS
BEGIN
    -- Nhận MAX để phát hiện mã quá dài trước khi SQL Server cắt về 20 ký tự.
    SET @MaKhachHang = LTRIM(RTRIM(@MaKhachHang));
    IF NULLIF(@MaKhachHang, N'') IS NULL OR DATALENGTH(@MaKhachHang) > 40
        RETURN N'LỖI: Mã khách hàng phải có từ 1 đến 20 ký tự.';

    DECLARE @NgayBatDau DATE;
    SELECT @NgayBatDau = NgayBatDau FROM dbo.KHACH_HANG
    WHERE MaNguoiDung = @MaKhachHang;
    IF @NgayBatDau IS NULL
        RETURN N'LỖI: Khách hàng không tồn tại.';
    IF @Nam IS NULL OR @Nam < YEAR(@NgayBatDau) OR @Nam > YEAR(GETDATE())
        RETURN N'LỖI: Năm phải từ năm khách bắt đầu sử dụng đến năm hiện tại.';

    DECLARE @TongTien DECIMAL(38,0) = 0, @SoDon BIGINT = 0,
            @Thang INT, @ThangTruoc INT = NULL, @Chuoi INT = 0,
            @ChuoiDaiNhat INT = 0, @Tien DECIMAL(19,0), @Hang INT;
    -- Cursor LOCAL được đóng và giải phóng trước khi trả kết quả.
    DECLARE don_cursor CURSOR LOCAL FAST_FORWARD FOR
        SELECT MONTH(ThoiDiemDat), TongTienPhaiTra
        FROM dbo.DON_HANG
        WHERE MaKhachHang = @MaKhachHang
          AND TrangThaiHienTai = N'Hoàn tất'
          AND YEAR(ThoiDiemDat) = @Nam
        ORDER BY ThoiDiemDat, MaDonHang;
    OPEN don_cursor;
    FETCH NEXT FROM don_cursor INTO @Thang, @Tien;
    WHILE @@FETCH_STATUS = 0
    BEGIN
        SET @TongTien += @Tien;
        SET @SoDon += 1;
        IF @ThangTruoc IS NULL
            SET @Chuoi = 1;
        ELSE IF @Thang <> @ThangTruoc
        BEGIN
            IF @Thang = @ThangTruoc + 1 SET @Chuoi += 1;
            ELSE SET @Chuoi = 1;
        END;
        IF @Chuoi > @ChuoiDaiNhat SET @ChuoiDaiNhat = @Chuoi;
        SET @ThangTruoc = @Thang;
        FETCH NEXT FROM don_cursor INTO @Thang, @Tien;
    END;
    CLOSE don_cursor;
    DEALLOCATE don_cursor;

    IF @SoDon = 0 RETURN N'Chưa có đơn';
    -- Đơn Hoàn tất có tổng không dương là dữ liệu sai SC07, không phải khách Đồng.
    IF @TongTien <= 0 RETURN N'LỖI: Tổng tiền đơn hoàn tất phải lớn hơn 0.';
    IF @TongTien >= 3000000 AND @SoDon >= 10 SET @Hang = 3;
    ELSE IF @TongTien >= 1000000 SET @Hang = 2;
    ELSE SET @Hang = 1;
    IF @ChuoiDaiNhat >= 3 AND @Hang < 3 SET @Hang += 1;
    IF @Hang = 3 RETURN N'Vàng';
    IF @Hang = 2 RETURN N'Bạc';
    RETURN N'Đồng';
END;
GO
