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
