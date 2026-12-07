-- Ràng buộc liên bảng bổ sung cho 1.1; không thay thế trigger CTDH của 2B.
CREATE OR ALTER TRIGGER dbo.trg_PB_QuyCach
ON dbo.PHIEN_BAN_SAN_PHAM
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (
        SELECT 1 FROM inserted AS i
        LEFT JOIN dbo.DO_UONG_PHA_CHE AS d ON d.MaSanPham = i.MaSanPham
        LEFT JOIN dbo.TOPPING AS t ON t.MaSanPham = i.MaSanPham
        WHERE NOT ((d.MaSanPham IS NOT NULL AND t.MaSanPham IS NULL
                    AND i.DungTichMl IS NOT NULL AND i.KhoiLuongG IS NULL)
                OR (t.MaSanPham IS NOT NULL AND d.MaSanPham IS NULL AND i.DungTichMl IS NULL))
    ) THROW 51601, N'SC04: Phiên bản đồ uống cần dung tích; topping không có dung tích; sản phẩm phải có đúng một loại.', 1;
END;
GO

CREATE OR ALTER TRIGGER dbo.trg_DM_KhongChuTrinh
ON dbo.DANH_MUC
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT UPDATE(MaDanhMucCha) RETURN;
    DECLARE @GioiHan BIGINT;
    SELECT @GioiHan = COUNT_BIG(*) FROM dbo.DANH_MUC WITH (UPDLOCK, HOLDLOCK);
    DECLARE @Nut TABLE (Goc NVARCHAR(20) PRIMARY KEY, HienTai NVARCHAR(20) NOT NULL);
    INSERT @Nut SELECT MaDanhMuc, MaDanhMucCha FROM inserted WHERE MaDanhMucCha IS NOT NULL;
    WHILE EXISTS (SELECT 1 FROM @Nut)
    BEGIN
        IF @GioiHan <= 0 OR EXISTS (SELECT 1 FROM @Nut WHERE Goc = HienTai)
            THROW 51602, N'SC05: Phân cấp danh mục không được có chu trình.', 1;
        DELETE n FROM @Nut AS n JOIN dbo.DANH_MUC AS d ON d.MaDanhMuc = n.HienTai
        WHERE d.MaDanhMucCha IS NULL;
        UPDATE n SET HienTai = d.MaDanhMucCha
        FROM @Nut AS n JOIN dbo.DANH_MUC AS d ON d.MaDanhMuc = n.HienTai;
        SET @GioiHan -= 1;
    END;
END;
GO

CREATE OR ALTER TRIGGER dbo.trg_CTGH_MuaKem
ON dbo.CHI_TIET_GIO_HANG
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (
        SELECT 1 FROM dbo.CHI_TIET_GIO_HANG AS c
        JOIN dbo.CHI_TIET_GIO_HANG AS p ON p.MaGioHang = c.MaGioHang AND p.STTDong = c.STTDongMuaKem
        JOIN dbo.PHIEN_BAN_SAN_PHAM AS vc ON vc.MaPhienBan = c.MaPhienBan
        JOIN dbo.PHIEN_BAN_SAN_PHAM AS vp ON vp.MaPhienBan = p.MaPhienBan
        LEFT JOIN dbo.TOPPING AS t ON t.MaSanPham = vc.MaSanPham
        LEFT JOIN dbo.DO_UONG_PHA_CHE AS d ON d.MaSanPham = vp.MaSanPham
        WHERE c.MaGioHang IN (SELECT MaGioHang FROM inserted UNION SELECT MaGioHang FROM deleted)
          AND (t.MaSanPham IS NULL OR d.MaSanPham IS NULL OR p.STTDongMuaKem IS NOT NULL
               OR c.SoLuong % NULLIF(p.SoLuong,0) <> 0)
    ) THROW 51603, N'SC21: Topping mua kèm phải gắn vào đồ uống cùng giỏ và số phần chia hết cho số ly.', 1;
END;
GO

CREATE OR ALTER TRIGGER dbo.trg_LSTT_Chuoi
ON dbo.LICH_SU_TRANG_THAI
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    -- Chỉ kiểm tra chuỗi hiện có; đầu đơn và bản ghi lịch sử được đồng bộ trong giao dịch nghiệp vụ.
    IF EXISTS (
        SELECT 1 FROM dbo.LICH_SU_TRANG_THAI AS h
        JOIN dbo.DON_HANG AS dh ON dh.MaDonHang = h.MaDonHang
        LEFT JOIN dbo.LICH_SU_TRANG_THAI AS p ON p.MaDonHang = h.MaDonHang AND p.STTTrongDon = h.STTTrongDon - 1
        WHERE h.MaDonHang IN (SELECT MaDonHang FROM inserted UNION SELECT MaDonHang FROM deleted)
          AND (h.ThoiDiemThayDoi < dh.ThoiDiemDat OR (h.STTTrongDon > 1 AND
             (p.STTTrongDon IS NULL OR h.TrangThaiTruoc <> p.TrangThaiSau OR h.ThoiDiemThayDoi < p.ThoiDiemThayDoi)))
    ) THROW 51604, N'SC13/SC14: Lịch sử phải liên tiếp, nối đúng trạng thái và không lùi thời gian.', 1;
END;
GO

CREATE OR ALTER TRIGGER dbo.trg_GD_HoanGoc
ON dbo.GIAO_DICH_THANH_TOAN
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (
        SELECT 1 FROM dbo.GIAO_DICH_THANH_TOAN AS h
        JOIN dbo.GIAO_DICH_THANH_TOAN AS g ON g.MaGiaoDich = h.MaGiaoDichGoc
        JOIN dbo.DON_HANG AS d ON d.MaDonHang = h.MaDonHang
        WHERE h.LoaiGiaoDich = N'Hoàn tiền'
          AND h.MaDonHang IN (SELECT MaDonHang FROM inserted UNION SELECT MaDonHang FROM deleted)
          AND (g.LoaiGiaoDich <> N'Thu tiền' OR g.TrangThai <> N'Thành công' OR g.PhuongThuc <> N'Trực tuyến'
               OR d.TrangThaiHienTai <> N'Đã hủy' OR g.ThoiDiemHoanTat IS NULL
               OR h.ThoiDiemKhoiTao < g.ThoiDiemHoanTat
               OR NOT EXISTS (SELECT 1 FROM dbo.LICH_SU_TRANG_THAI AS ls WHERE ls.MaDonHang=d.MaDonHang
                   AND ls.TrangThaiSau=N'Đã hủy' AND ls.ThoiDiemThayDoi<=h.ThoiDiemKhoiTao))
    ) THROW 51605, N'SC16: Hoàn tiền chỉ cho đơn đã hủy, tham chiếu lần thu trực tuyến thành công trước đó.', 1;
END;
GO

CREATE OR ALTER TRIGGER dbo.trg_DG_SauMua
ON dbo.DANH_GIA
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (
        SELECT 1 FROM inserted AS i
        JOIN dbo.DON_HANG AS d ON d.MaDonHang = i.MaDonHang
        WHERE d.TrangThaiHienTai <> N'Hoàn tất' OR NOT EXISTS (
            SELECT 1 FROM dbo.LICH_SU_TRANG_THAI AS h
            WHERE h.MaDonHang = i.MaDonHang AND h.TrangThaiSau = N'Hoàn tất'
                AND h.ThoiDiemThayDoi <= i.ThoiDiemTao)
    ) THROW 51606, N'SC19: Chỉ đánh giá đơn hoàn tất và sau thời điểm hoàn tất.', 1;
END;
GO

-- Kiểm tra khi ghi khoản giảm đã tính. Khoản 0 ở bước dựng đơn vẫn được phép;
-- không áp hồi tố điều kiện cấu hình mới lên đơn cũ khi chỉ đọc hoặc đổi trạng thái.
CREATE OR ALTER TRIGGER dbo.trg_DH_MaGiamGia
ON dbo.DON_HANG
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT (UPDATE(SoTienGiamGia) OR UPDATE(MaGiamGia) OR UPDATE(ThoiDiemDat)
         OR UPDATE(TrangThaiHienTai)) RETURN;
    DECLARE @Ma TABLE (MaDinhDanh NVARCHAR(20) PRIMARY KEY);
    INSERT @Ma SELECT MaGiamGia FROM inserted WHERE MaGiamGia IS NOT NULL
        UNION SELECT MaGiamGia FROM deleted WHERE MaGiamGia IS NOT NULL;
    DECLARE @So BIGINT;
    SELECT @So = COUNT_BIG(*) FROM dbo.MA_GIAM_GIA AS m WITH (UPDLOCK,HOLDLOCK)
        JOIN @Ma AS a ON a.MaDinhDanh = m.MaDinhDanh;
    IF EXISTS (
        SELECT 1 FROM @Ma AS a JOIN dbo.MA_GIAM_GIA AS m ON m.MaDinhDanh=a.MaDinhDanh
        WHERE (SELECT COUNT_BIG(*) FROM dbo.DON_HANG AS d WITH (READCOMMITTEDLOCK)
               WHERE d.MaGiamGia=a.MaDinhDanh AND d.TrangThaiHienTai<>N'Đã hủy') > m.GioiHanLuotDung
    ) THROW 51607, N'SC10: Vượt giới hạn lượt sử dụng mã giảm giá.', 1;

    IF NOT (UPDATE(SoTienGiamGia) OR UPDATE(MaGiamGia) OR UPDATE(ThoiDiemDat)) RETURN;
    IF EXISTS (
        SELECT 1 FROM inserted AS i
        JOIN dbo.MA_GIAM_GIA AS m ON m.MaDinhDanh=i.MaGiamGia
        LEFT JOIN deleted AS o ON o.MaDonHang=i.MaDonHang
        CROSS APPLY (VALUES (ROUND(i.TongTienHang * m.GiaTriGiam / 100, 0))) AS v(TienPhanTram)
        WHERE i.SoTienGiamGia > 0
          AND (o.MaDonHang IS NULL OR o.SoTienGiamGia<>i.SoTienGiamGia
               OR ISNULL(o.MaGiamGia,N'')<>ISNULL(i.MaGiamGia,N'') OR o.ThoiDiemDat<>i.ThoiDiemDat)
          AND (m.TrangThai<>N'Hoạt động' OR i.ThoiDiemDat<m.ThoiDiemBatDau OR i.ThoiDiemDat>=m.ThoiDiemKetThuc
               OR i.TongTienHang<m.GiaTriDonToiThieu
               OR i.SoTienGiamGia<>CASE WHEN m.LoaiGiam=N'Số tiền' THEN
                      CASE WHEN m.GiaTriGiam>i.TongTienHang THEN i.TongTienHang ELSE m.GiaTriGiam END
                    WHEN v.TienPhanTram>m.MucGiamToiDa THEN m.MucGiamToiDa ELSE v.TienPhanTram END
               OR EXISTS (SELECT 1 FROM dbo.CHI_TIET_DON_HANG AS c
                      JOIN dbo.PHIEN_BAN_SAN_PHAM AS p ON p.MaPhienBan=c.MaPhienBan
                      WHERE c.MaDonHang=i.MaDonHang AND NOT EXISTS
                          (SELECT 1 FROM dbo.AP_DUNG_MA_GIAM_GIA AS a WHERE a.MaDinhDanh=i.MaGiamGia AND a.MaSanPham=p.MaSanPham)))
    ) THROW 51608, N'SC08/SC09: Mã giảm không hợp lệ về thời gian, phạm vi, giá trị tối thiểu hoặc số tiền giảm.', 1;
END;
GO

CREATE OR ALTER TRIGGER dbo.trg_MGG_GioiHan
ON dbo.MA_GIAM_GIA
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT UPDATE(GioiHanLuotDung) RETURN;
    IF EXISTS (SELECT 1 FROM inserted AS i
       WHERE (SELECT COUNT_BIG(*) FROM dbo.DON_HANG AS d WITH (READCOMMITTEDLOCK)
              WHERE d.MaGiamGia=i.MaDinhDanh AND d.TrangThaiHienTai<>N'Đã hủy') > i.GioiHanLuotDung)
       THROW 51607, N'SC10: Không thể hạ giới hạn thấp hơn số lượt đã dùng.', 1;
END;
GO
