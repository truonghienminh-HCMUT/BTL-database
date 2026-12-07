CREATE OR ALTER TRIGGER dbo.trg_CTDH_TinhTien
ON dbo.CHI_TIET_DON_HANG
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    -- UPDATE ThanhTien bên dưới có thể gọi lại trigger nếu bật đệ quy trực tiếp.
    IF TRIGGER_NESTLEVEL(OBJECT_ID(N'dbo.trg_CTDH_TinhTien'), 'AFTER', 'DML') > 1
        RETURN;

    DECLARE @DonBiTacDong TABLE (MaDonHang NVARCHAR(20) NOT NULL PRIMARY KEY);
    INSERT INTO @DonBiTacDong (MaDonHang)
    SELECT MaDonHang FROM inserted
    UNION
    SELECT MaDonHang FROM deleted;

    IF NOT EXISTS (SELECT 1 FROM @DonBiTacDong)
        RETURN;

    -- Các giao dịch tính tiền cho cùng đơn phải đi qua cùng khóa đầu đơn.
    -- Dùng khóa cụm để khóa cùng bản ghi với thao tác cập nhật phí hoặc tiền giảm.
    DECLARE @SoDon BIGINT;
    SELECT @SoDon = COUNT_BIG(*)
    FROM @DonBiTacDong AS d
    JOIN dbo.DON_HANG AS dh WITH (UPDLOCK, HOLDLOCK, INDEX(PK_DON_HANG))
      ON dh.MaDonHang = d.MaDonHang;

    IF @SoDon = 0
        RETURN;

    -- 1. Tính thành tiền của mọi dòng mới hoặc sửa trước khi cộng.
    UPDATE ct
    SET ThanhTien = ct.SoLuong * ct.DonGiaLucDat
    FROM dbo.CHI_TIET_DON_HANG AS ct
    JOIN inserted AS i ON i.MaDonHang = ct.MaDonHang AND i.STTDong = ct.STTDong
    WHERE ct.ThanhTien <> ct.SoLuong * ct.DonGiaLucDat;

    -- 2. Cộng theo đơn từ dữ liệu hiện hành. Dùng cả mã cũ lẫn mã mới khi chuyển dòng.
    -- LEFT JOIN giữ đơn vừa mất dòng cuối. Đọc bằng khóa để nhất quán cả khi bật RCSI.
    ;WITH TongTheoDon AS (
        SELECT d.MaDonHang, COALESCE(SUM(ct.ThanhTien), 0) AS TongTienHang
        FROM @DonBiTacDong AS d
        LEFT JOIN dbo.CHI_TIET_DON_HANG AS ct WITH (READCOMMITTEDLOCK)
          ON ct.MaDonHang = d.MaDonHang
        GROUP BY d.MaDonHang
    )
    -- 3. Dùng tổng vừa tính để ghi hai tổng trong cùng UPDATE.
    UPDATE dh
    SET TongTienHang = t.TongTienHang,
        TongTienPhaiTra = t.TongTienHang + dh.PhiGiaoHang - dh.SoTienGiamGia
    FROM dbo.DON_HANG AS dh
    JOIN TongTheoDon AS t ON t.MaDonHang = dh.MaDonHang
    WHERE dh.TongTienHang <> t.TongTienHang
       OR dh.TongTienPhaiTra <> t.TongTienHang + dh.PhiGiaoHang - dh.SoTienGiamGia;
END;
GO
