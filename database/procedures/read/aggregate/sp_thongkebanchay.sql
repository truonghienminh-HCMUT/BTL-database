SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

CREATE OR ALTER PROCEDURE dbo.sp_ThongKeBanChay
    @TuNgay DATE = NULL,
    @DenNgay DATE = NULL,
    @MaDanhMuc NVARCHAR(20) = NULL,
    @SoLuongToiThieu INT = 1
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @ThongBao NVARCHAR(2048);
    SET @MaDanhMuc = NULLIF(LTRIM(RTRIM(@MaDanhMuc)), N'');
    SET @SoLuongToiThieu = ISNULL(@SoLuongToiThieu, 0);

    IF @TuNgay IS NOT NULL AND @DenNgay IS NOT NULL AND @TuNgay > @DenNgay
    BEGIN
        SET @ThongBao = CONCAT(N'Ngày bắt đầu ', CONVERT(NVARCHAR(10), @TuNgay, 103),
                               N' đang sau ngày kết thúc ', CONVERT(NVARCHAR(10), @DenNgay, 103), N'.');
        THROW 53011, @ThongBao, 1;
    END;

    IF @DenNgay = '9999-12-31'
        THROW 53011, N'Ngày kết thúc phải trước ngày 31/12/9999.', 1;

    IF @SoLuongToiThieu < 0
    BEGIN
        SET @ThongBao = CONCAT(N'Số lượng tối thiểu phải không âm, nhưng đang là ', @SoLuongToiThieu, N'.');
        THROW 53012, @ThongBao, 1;
    END;

    IF @MaDanhMuc IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.DANH_MUC WHERE MaDanhMuc = @MaDanhMuc)
    BEGIN
        SET @ThongBao = CONCAT(N'Danh mục ''', @MaDanhMuc, N''' không tồn tại.');
        THROW 53013, @ThongBao, 1;
    END;

    WITH DanhMucLoc AS (
        SELECT dm.MaDanhMuc
        FROM dbo.DANH_MUC AS dm
        WHERE dm.MaDanhMuc = @MaDanhMuc
        UNION ALL
        SELECT con.MaDanhMuc
        FROM dbo.DANH_MUC AS con
        JOIN DanhMucLoc AS cha ON con.MaDanhMucCha = cha.MaDanhMuc
    )
    SELECT
        RANK() OVER (ORDER BY SUM(ct.ThanhTien) DESC) AS XepHang,
        sp.MaSanPham,
        sp.TenSanPham,
        dm.TenDanhMuc,
        CASE WHEN tp.MaSanPham IS NULL THEN N'Đồ uống' ELSE N'Topping' END AS LoaiSanPham,
        COUNT(DISTINCT dh.MaDonHang) AS SoDon,
        SUM(ct.SoLuong) AS TongSoLuong,
        SUM(ct.ThanhTien) AS DoanhThu,
        CAST(ROUND(SUM(ct.ThanhTien) * 1.0 / SUM(ct.SoLuong), 0) AS DECIMAL(19,0)) AS DonGiaBinhQuan
    FROM dbo.DON_HANG AS dh
    JOIN dbo.CHI_TIET_DON_HANG AS ct ON ct.MaDonHang = dh.MaDonHang
    JOIN dbo.PHIEN_BAN_SAN_PHAM AS pb ON pb.MaPhienBan = ct.MaPhienBan
    JOIN dbo.SAN_PHAM AS sp ON sp.MaSanPham = pb.MaSanPham
    JOIN dbo.DANH_MUC AS dm ON dm.MaDanhMuc = sp.MaDanhMuc
    LEFT JOIN dbo.TOPPING AS tp ON tp.MaSanPham = sp.MaSanPham
    WHERE dh.TrangThaiHienTai = N'Hoàn tất'
      AND (@TuNgay IS NULL OR dh.ThoiDiemDat >= @TuNgay)
      AND (@DenNgay IS NULL OR dh.ThoiDiemDat < DATEADD(DAY, 1, @DenNgay))
      AND (@MaDanhMuc IS NULL OR sp.MaDanhMuc IN (SELECT MaDanhMuc FROM DanhMucLoc))
    GROUP BY sp.MaSanPham, sp.TenSanPham, dm.TenDanhMuc, tp.MaSanPham
    HAVING SUM(ct.SoLuong) >= @SoLuongToiThieu
    ORDER BY DoanhThu DESC, TongSoLuong DESC, sp.MaSanPham
    OPTION (RECOMPILE);
END;
GO
