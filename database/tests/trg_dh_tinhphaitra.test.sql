-- Kiểm tra điều chỉnh tổng phải trả cho hai đơn thử, trước khi có giao dịch thu.
SET NOCOUNT ON;

DECLARE @DonA NVARCHAR(20) = N'DH-T1A-03', @DonB NVARCHAR(20) = N'DH-T1A-04';
DECLARE @ThuXoaDongSauGiam BIT = 0;

BEGIN TRY
    BEGIN TRANSACTION;

    INSERT dbo.GIO_HANG (MaGioHang, ThoiDiemTao, ThoiDiemCapNhat, TrangThai, MaKhachHang)
    VALUES
        (N'GH-T1A-03', '2026-11-10T08:30:00', '2026-11-10T09:00:00', N'Đã chuyển thành đơn', N'ND003'),
        (N'GH-T1A-04', '2026-11-10T08:30:00', '2026-11-10T09:00:00', N'Đã chuyển thành đơn', N'ND003');

    INSERT dbo.DON_HANG
        (MaDonHang, ThoiDiemDat, TrangThaiHienTai, PhuongThucTT, PhiGiaoHang, TenNguoiNhan,
         SDTNguoiNhan, SoNhaViTriNhan, DuongNhan, PhuongXaNhan, TinhThanhPhoNhan, MaKhachHang, MaGioHang, MaGiamGia)
    SELECT d.MaDonHang, '2026-11-10T09:00:00', N'Chờ xác nhận', N'COD', 5000,
           dc.TenNguoiNhan, dc.SDTNhanHang, dc.SoNhaViTri, dc.Duong, dc.PhuongXa, dc.TinhThanhPho,
           dc.MaKhachHang, d.MaGioHang, d.MaGiamGia
    FROM (VALUES (@DonA, N'GH-T1A-03', N'GG001'), (@DonB, N'GH-T1A-04', NULL))
        AS d(MaDonHang, MaGioHang, MaGiamGia)
    CROSS JOIN dbo.DIA_CHI_NHAN_HANG AS dc
    WHERE dc.MaDiaChi = N'DC003';

    INSERT dbo.CHI_TIET_DON_HANG (MaDonHang, STTDong, SoLuong, DonGiaLucDat, MaPhienBan)
    VALUES (@DonA, 1, 2, 35000, N'PB001'), (@DonB, 1, 1, 29000, N'PB003');

    INSERT dbo.CHI_TIET_DON_HANG (MaDonHang, STTDong, SoLuong, DonGiaLucDat, MaPhienBan, STTDongMuaKem)
    VALUES (@DonA, 2, 2, 5000, N'PB014', 1);

    -- Sửa đồng thời hai đầu đơn. Tiền hàng không đổi.
    UPDATE dbo.DON_HANG
    SET PhiGiaoHang = CASE WHEN MaDonHang = @DonA THEN 15000 ELSE 7000 END,
        SoTienGiamGia = CASE WHEN MaDonHang = @DonA THEN 8000 ELSE 0 END
    WHERE MaDonHang IN (@DonA, @DonB);

    IF NOT EXISTS (SELECT 1 FROM dbo.DON_HANG WHERE MaDonHang = @DonA AND TongTienHang = 80000 AND TongTienPhaiTra = 87000)
        OR NOT EXISTS (SELECT 1 FROM dbo.DON_HANG WHERE MaDonHang = @DonB AND TongTienHang = 29000 AND TongTienPhaiTra = 36000)
        OR NOT EXISTS (SELECT 1 FROM dbo.CHI_TIET_DON_HANG WHERE MaDonHang = @DonA AND STTDong = 1 AND ThanhTien = 70000)
        OR NOT EXISTS (SELECT 1 FROM dbo.CHI_TIET_DON_HANG WHERE MaDonHang = @DonA AND STTDong = 2 AND ThanhTien = 10000)
        THROW 51401, N'DH01: sửa phí và tiền giảm hàng loạt phải chỉ đổi tổng phải trả.', 1;

    UPDATE dbo.DON_HANG SET PhiGiaoHang = 0 WHERE MaDonHang = @DonB;
    IF NOT EXISTS (SELECT 1 FROM dbo.DON_HANG WHERE MaDonHang = @DonB AND TongTienHang = 29000 AND TongTienPhaiTra = 29000)
        THROW 51402, N'DH02: chỉ sửa phí cũng phải tính lại tổng phải trả.', 1;

    UPDATE dbo.DON_HANG SET SoTienGiamGia = 0 WHERE MaDonHang = @DonA;
    IF NOT EXISTS (SELECT 1 FROM dbo.DON_HANG WHERE MaDonHang = @DonA AND TongTienHang = 80000 AND TongTienPhaiTra = 95000)
        THROW 51403, N'DH03: chỉ sửa tiền giảm cũng phải tính lại tổng phải trả.', 1;

    UPDATE dbo.DON_HANG SET SoTienGiamGia = 8000 WHERE MaDonHang = @DonA;
    DELETE dbo.CHI_TIET_DON_HANG WHERE MaDonHang = @DonA AND STTDong = 2;

    -- Khi mất dòng cuối, CHECK của đầu đơn phải chặn tiền giảm vượt tổng mới.
    SET @ThuXoaDongSauGiam = 1;
    DELETE dbo.CHI_TIET_DON_HANG WHERE MaDonHang = @DonA AND STTDong = 1;
    THROW 51404, N'DH04: xóa dòng cuối khi còn tiền giảm phải bị chặn.', 1;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0
        ROLLBACK TRANSACTION;

    IF @ThuXoaDongSauGiam = 0 OR ERROR_NUMBER() <> 547 OR CHARINDEX(N'CK_DON_HANG_Tien', ERROR_MESSAGE()) = 0
        THROW;
END CATCH;

IF EXISTS (SELECT 1 FROM dbo.DON_HANG WHERE MaDonHang IN (@DonA, @DonB))
    THROW 51405, N'DH05: dữ liệu đơn thử phải được rollback hết.', 1;

PRINT N'PASS DH01-05: sửa phí/giảm giá, CHECK khi xóa dòng cuối và rollback.';
GO
