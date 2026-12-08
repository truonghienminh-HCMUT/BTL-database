CREATE OR ALTER TRIGGER dbo.trg_DH_TinhPhaiTra
ON dbo.DON_HANG
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF TRIGGER_NESTLEVEL(OBJECT_ID(N'dbo.trg_DH_TinhPhaiTra'), 'AFTER', 'DML') > 1
        RETURN;
    IF NOT (UPDATE(PhiGiaoHang) OR UPDATE(SoTienGiamGia)
        OR UPDATE(TongTienHang) OR UPDATE(TongTienPhaiTra))
        RETURN;

    -- Khóa ngoại COD bảo vệ khoản ứng. Bảo vệ thêm phí giao và các khoản đã chốt.
    IF EXISTS (
        SELECT 1
        FROM inserted AS i
        JOIN deleted AS d ON d.MaDonHang = i.MaDonHang
        JOIN dbo.GIAO_DICH_THANH_TOAN AS gd WITH (UPDLOCK, HOLDLOCK) ON gd.MaDonHang = i.MaDonHang
        WHERE d.PhuongThucTT = N'COD'
          AND (i.PhiGiaoHang <> d.PhiGiaoHang OR i.SoTienGiamGia <> d.SoTienGiamGia
               OR i.TongTienHang <> d.TongTienHang OR i.TongTienPhaiTra <> d.TongTienPhaiTra)
    )
        THROW 51609, N'Không thể đổi các khoản tiền của đơn COD đã có giao dịch.', 1;

    -- Không tin giá trị tổng được nhập trực tiếp: luôn đối chiếu chi tiết thực tế.
    -- Trigger CTDH đã cập nhật đúng cả hai tổng; WHERE tránh ghi lặp nếu đã khớp.
    UPDATE dh
    SET TongTienHang = t.TongHang,
        TongTienPhaiTra = t.TongHang + dh.PhiGiaoHang - dh.SoTienGiamGia
    FROM dbo.DON_HANG AS dh
    JOIN inserted AS i ON i.MaDonHang = dh.MaDonHang
    CROSS APPLY (
        SELECT COALESCE(SUM(ct.ThanhTien), 0) AS TongHang
        FROM dbo.CHI_TIET_DON_HANG AS ct WITH (READCOMMITTEDLOCK)
        WHERE ct.MaDonHang = dh.MaDonHang
    ) AS t
    WHERE dh.TongTienHang <> t.TongHang
       OR dh.TongTienPhaiTra <> t.TongHang + dh.PhiGiaoHang - dh.SoTienGiamGia;
END;
GO
