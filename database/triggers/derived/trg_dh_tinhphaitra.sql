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
