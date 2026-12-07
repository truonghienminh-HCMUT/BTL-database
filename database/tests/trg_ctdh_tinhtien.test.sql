-- Kiểm tra trigger chi tiết bằng hai đơn thử trong một giao dịch, rồi rollback.
SET NOCOUNT ON;

DECLARE @DonA NVARCHAR(20) = N'DH-T1A-01', @DonB NVARCHAR(20) = N'DH-T1A-02';

BEGIN TRY
    BEGIN TRANSACTION;

    INSERT dbo.GIO_HANG (MaGioHang, ThoiDiemTao, ThoiDiemCapNhat, TrangThai, MaKhachHang)
    VALUES
        (N'GH-T1A-01', '2026-11-10T08:30:00', '2026-11-10T09:00:00', N'Đã chuyển thành đơn', N'ND003'),
        (N'GH-T1A-02', '2026-11-10T08:30:00', '2026-11-10T09:00:00', N'Đã chuyển thành đơn', N'ND003');

    INSERT dbo.DON_HANG
        (MaDonHang, ThoiDiemDat, TrangThaiHienTai, PhuongThucTT, PhiGiaoHang, TenNguoiNhan,
         SDTNguoiNhan, SoNhaViTriNhan, DuongNhan, PhuongXaNhan, TinhThanhPhoNhan, MaKhachHang, MaGioHang)
    SELECT d.MaDonHang, '2026-11-10T09:00:00', N'Chờ xác nhận', N'COD', d.PhiGiaoHang,
           dc.TenNguoiNhan, dc.SDTNhanHang, dc.SoNhaViTri, dc.Duong, dc.PhuongXa, dc.TinhThanhPho,
           dc.MaKhachHang, d.MaGioHang
    FROM (VALUES (@DonA, N'GH-T1A-01', 15000), (@DonB, N'GH-T1A-02', 5000))
        AS d(MaDonHang, MaGioHang, PhiGiaoHang)
    CROSS JOIN dbo.DIA_CHI_NHAN_HANG AS dc
    WHERE dc.MaDiaChi = N'DC003';

    IF (SELECT COUNT(*) FROM dbo.DON_HANG WHERE MaDonHang IN (@DonA, @DonB)
          AND TongTienHang = 0 AND TongTienPhaiTra = PhiGiaoHang) <> 2
        THROW 51301, N'CT01: đầu đơn chưa có chi tiết phải phản ánh đúng phí giao hàng.', 1;

    -- Một INSERT, ba dòng, hai đầu đơn. Đơn A có hai dòng cần cộng chung.
    INSERT dbo.CHI_TIET_DON_HANG
        (MaDonHang, STTDong, SoLuong, DonGiaLucDat, MaPhienBan)
    VALUES (@DonA, 1, 2, 35000, N'PB001'), (@DonA, 3, 1, 35000, N'PB001'), (@DonB, 1, 1, 29000, N'PB003');

    IF NOT EXISTS (SELECT 1 FROM dbo.DON_HANG WHERE MaDonHang = @DonA AND TongTienHang = 105000 AND TongTienPhaiTra = 120000)
        OR NOT EXISTS (SELECT 1 FROM dbo.DON_HANG WHERE MaDonHang = @DonB AND TongTienHang = 29000 AND TongTienPhaiTra = 34000)
        OR (SELECT COUNT(*) FROM dbo.CHI_TIET_DON_HANG WHERE MaDonHang IN (@DonA, @DonB) AND ThanhTien = SoLuong * DonGiaLucDat) <> 3
        THROW 51302, N'CT02: INSERT nhiều dòng không cho đúng hai tổng và thành tiền.', 1;

    INSERT dbo.CHI_TIET_DON_HANG
        (MaDonHang, STTDong, SoLuong, DonGiaLucDat, MaPhienBan, STTDongMuaKem)
    VALUES (@DonA, 2, 2, 5000, N'PB014', 1);

    IF NOT EXISTS (SELECT 1 FROM dbo.DON_HANG WHERE MaDonHang = @DonA AND TongTienHang = 115000 AND TongTienPhaiTra = 130000)
        OR NOT EXISTS (SELECT 1 FROM dbo.CHI_TIET_DON_HANG WHERE MaDonHang = @DonA AND STTDong = 2 AND ThanhTien = 10000)
        THROW 51303, N'CT03: tiền topping mua kèm phải được cộng đúng một lần.', 1;

    -- Sửa số ly và số phần cùng lúc. Đồng thời sửa đơn giá lưu trong đơn thử B.
    UPDATE dbo.CHI_TIET_DON_HANG
    SET SoLuong = CASE WHEN MaDonHang = @DonA THEN 3 ELSE 2 END,
        DonGiaLucDat = CASE WHEN MaDonHang = @DonB THEN 30000 ELSE DonGiaLucDat END
    WHERE (MaDonHang = @DonA AND STTDong IN (1, 2)) OR MaDonHang = @DonB;

    IF NOT EXISTS (SELECT 1 FROM dbo.DON_HANG WHERE MaDonHang = @DonA AND TongTienHang = 155000 AND TongTienPhaiTra = 170000)
        OR NOT EXISTS (SELECT 1 FROM dbo.DON_HANG WHERE MaDonHang = @DonB AND TongTienHang = 60000 AND TongTienPhaiTra = 65000)
        OR (SELECT COUNT(*) FROM dbo.CHI_TIET_DON_HANG WHERE MaDonHang IN (@DonA, @DonB) AND ThanhTien = SoLuong * DonGiaLucDat) <> 4
        THROW 51304, N'CT04: UPDATE nhiều dòng không cập nhật đúng số lượng và đơn giá.', 1;

    -- Dòng 3 không gắn topping. Đơn A chỉ xuất hiện ở deleted, đơn B ở inserted.
    UPDATE dbo.CHI_TIET_DON_HANG
    SET MaDonHang = @DonB
    WHERE MaDonHang = @DonA AND STTDong = 3;

    IF NOT EXISTS (SELECT 1 FROM dbo.DON_HANG WHERE MaDonHang = @DonA AND TongTienHang = 120000 AND TongTienPhaiTra = 135000)
        OR NOT EXISTS (SELECT 1 FROM dbo.DON_HANG WHERE MaDonHang = @DonB AND TongTienHang = 95000 AND TongTienPhaiTra = 100000)
        THROW 51305, N'CT05: chuyển dòng phải cập nhật cả đơn nguồn và đích.', 1;

    -- Một DELETE bỏ topping ở A và xóa hết hai dòng ở B.
    DELETE dbo.CHI_TIET_DON_HANG
    WHERE (MaDonHang = @DonA AND STTDong = 2) OR MaDonHang = @DonB;

    IF NOT EXISTS (SELECT 1 FROM dbo.DON_HANG WHERE MaDonHang = @DonA AND TongTienHang = 105000 AND TongTienPhaiTra = 120000)
        OR NOT EXISTS (SELECT 1 FROM dbo.DON_HANG WHERE MaDonHang = @DonB AND TongTienHang = 0 AND TongTienPhaiTra = 5000)
        OR (SELECT COUNT(*) FROM dbo.CHI_TIET_DON_HANG WHERE MaDonHang IN (@DonA, @DonB)) <> 1
        THROW 51306, N'CT06: DELETE nhiều dòng hoặc xử lý đơn mất dòng cuối sai.', 1;

    UPDATE dbo.CHI_TIET_DON_HANG SET SoLuong = 1 WHERE MaDonHang = @DonB;
    IF NOT EXISTS (SELECT 1 FROM dbo.DON_HANG WHERE MaDonHang = @DonB AND TongTienHang = 0 AND TongTienPhaiTra = 5000)
        THROW 51307, N'CT07: UPDATE không trúng dòng đã làm sai tổng.', 1;

    -- Chỉ chỉnh dữ liệu hiện tại. Hai bản chụp ở đơn cũ phải giữ nguyên.
    UPDATE dbo.PHIEN_BAN_SAN_PHAM SET GiaBanHienTai = 48000 WHERE MaPhienBan = N'PB002';
    UPDATE dbo.DIA_CHI_NHAN_HANG SET SoNhaViTri = N'99' WHERE MaDiaChi = N'DC003';

    IF NOT EXISTS (
        SELECT 1 FROM dbo.CHI_TIET_DON_HANG
        WHERE MaDonHang = N'DH0006' AND MaPhienBan = N'PB002' AND DonGiaLucDat = 42000 AND ThanhTien = 84000
    )
        OR NOT EXISTS (SELECT 1 FROM dbo.DON_HANG WHERE MaDonHang = N'DH0006' AND TongTienPhaiTra = 105000)
        OR NOT EXISTS (
            SELECT 1 FROM dbo.DON_HANG WHERE MaDonHang = N'DH0001' AND SoNhaViTriNhan = N'31' AND TongTienPhaiTra = 87000
        )
        THROW 51308, N'CT08: thay đổi giá hiện tại hoặc hồ sơ địa chỉ đã làm lệch bản chụp.', 1;

    ROLLBACK TRANSACTION;
    PRINT N'PASS CT01-08: INSERT/UPDATE/DELETE nhiều dòng, chuyển đơn và giữ bản chụp.';
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0
        ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO
