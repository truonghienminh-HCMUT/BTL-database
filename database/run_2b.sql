DROP TRIGGER IF EXISTS dbo.trg_CTGH_MuaKem;
GO

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

CREATE OR ALTER VIEW dbo.vw_ViPhamMuaKem
AS
SELECT
    con.MaDonHang,
    con.STTDong AS STTDongTopping,
    cha.STTDong AS STTDongDoUong,
    con.MaPhienBan AS MaPhienBanTopping,
    cha.MaPhienBan AS MaPhienBanDoUong,
    con.SoLuong AS SoPhan,
    cha.SoLuong AS SoLy,
    loi.MaLoi,
    CASE loi.MaLoi
        WHEN 53001 THEN CONCAT(N'Đơn ', con.MaDonHang, N', dòng ', con.STTDong, N': ''',
                               spCon.TenSanPham, N''' không phải topping nên không thể mua kèm dòng ',
                               cha.STTDong, N'.')
        WHEN 53002 THEN CONCAT(N'Đơn ', con.MaDonHang, N', dòng ', con.STTDong,
                               N': topping chỉ được mua kèm đồ uống pha chế, nhưng dòng ',
                               cha.STTDong, N' là ''', spCha.TenSanPham, N'''.')
        ELSE CONCAT(N'Đơn ', con.MaDonHang, N', dòng ', con.STTDong, N': ', con.SoLuong, N' phần ''',
                    spCon.TenSanPham, N''' không chia hết cho ', cha.SoLuong, N' ly của dòng ',
                    cha.STTDong, N'.')
    END AS ThongBao
FROM dbo.CHI_TIET_DON_HANG AS con
JOIN dbo.CHI_TIET_DON_HANG AS cha
    ON cha.MaDonHang = con.MaDonHang AND cha.STTDong = con.STTDongMuaKem
JOIN dbo.PHIEN_BAN_SAN_PHAM AS pbCon ON pbCon.MaPhienBan = con.MaPhienBan
JOIN dbo.PHIEN_BAN_SAN_PHAM AS pbCha ON pbCha.MaPhienBan = cha.MaPhienBan
JOIN dbo.SAN_PHAM AS spCon ON spCon.MaSanPham = pbCon.MaSanPham
JOIN dbo.SAN_PHAM AS spCha ON spCha.MaSanPham = pbCha.MaSanPham
LEFT JOIN dbo.TOPPING AS tp ON tp.MaSanPham = pbCon.MaSanPham
LEFT JOIN dbo.DO_UONG_PHA_CHE AS du ON du.MaSanPham = pbCha.MaSanPham
CROSS APPLY (VALUES (
    CASE
        WHEN tp.MaSanPham IS NULL THEN 53001
        WHEN du.MaSanPham IS NULL THEN 53002
        WHEN con.SoLuong % cha.SoLuong <> 0 THEN 53003
    END
)) AS loi(MaLoi)
WHERE loi.MaLoi IS NOT NULL;
GO

CREATE OR ALTER TRIGGER dbo.trg_CTDH_MuaKem
ON dbo.CHI_TIET_DON_HANG
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM inserted)
        RETURN;

    IF EXISTS (SELECT 1 FROM deleted)
       AND NOT (UPDATE(MaDonHang) OR UPDATE(STTDong) OR UPDATE(MaPhienBan)
                OR UPDATE(SoLuong) OR UPDATE(STTDongMuaKem))
        RETURN;

    DECLARE @MaLoi INT, @ThongBao NVARCHAR(2048);

    SELECT TOP (1) @MaLoi = v.MaLoi, @ThongBao = v.ThongBao
    FROM dbo.vw_ViPhamMuaKem AS v
    WHERE EXISTS (
        SELECT 1 FROM inserted AS i
        WHERE i.MaDonHang = v.MaDonHang
          AND (i.STTDong = v.STTDongTopping OR i.STTDong = v.STTDongDoUong)
    )
    ORDER BY v.MaDonHang, v.STTDongTopping, v.MaLoi;

    IF @MaLoi IS NOT NULL
        THROW @MaLoi, @ThongBao, 1;
END;
GO

EXEC sys.sp_settriggerorder @triggername = N'dbo.trg_CTDH_MuaKem', @order = N'First', @stmttype = N'INSERT';
EXEC sys.sp_settriggerorder @triggername = N'dbo.trg_CTDH_MuaKem', @order = N'First', @stmttype = N'UPDATE';
GO

CREATE OR ALTER TRIGGER dbo.trg_PB_MuaKem
ON dbo.PHIEN_BAN_SAN_PHAM
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT UPDATE(MaSanPham)
        RETURN;

    DECLARE @MaPhienBan NVARCHAR(20), @ThongBao NVARCHAR(2048);

    SELECT TOP (1) @MaPhienBan = cu.MaPhienBan, @ThongBao = v.ThongBao
    FROM inserted AS moi
    JOIN deleted AS cu ON cu.MaPhienBan = moi.MaPhienBan
    JOIN dbo.vw_ViPhamMuaKem AS v
        ON v.MaPhienBanTopping = cu.MaPhienBan OR v.MaPhienBanDoUong = cu.MaPhienBan
    WHERE moi.MaSanPham <> cu.MaSanPham
    ORDER BY v.MaDonHang, v.STTDongTopping, v.MaLoi;

    IF @MaPhienBan IS NOT NULL
    BEGIN
        SET @ThongBao = CONCAT(N'Không thể chuyển phiên bản ', @MaPhienBan,
                               N' sang sản phẩm khác vì sẽ làm sai dòng mua kèm. ', @ThongBao);
        THROW 53004, @ThongBao, 1;
    END;
END;
GO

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
