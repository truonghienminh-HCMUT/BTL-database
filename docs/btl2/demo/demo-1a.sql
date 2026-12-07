-- Chọn CSDL đã dựng từ run_1a.sql hoặc run_all.sql trong thanh chọn database.
-- F5 toàn bộ. Đơn thử và giá phiên bản được hoàn tác ở cuối.
SET ANSI_NULLS ON;
SET ANSI_PADDING ON;
SET ANSI_WARNINGS ON;
SET ARITHABORT ON;
SET CONCAT_NULL_YIELDS_NULL ON;
SET QUOTED_IDENTIFIER ON;
SET NUMERIC_ROUNDABORT OFF;
SET NOCOUNT ON;
SET XACT_ABORT ON;
SET IMPLICIT_TRANSACTIONS OFF;

IF @@TRANCOUNT <> 0
    THROW 51501, N'Hãy mở cửa sổ mới để demo.', 1;

SELECT dh.MaDonHang, dh.TongTienHang, dh.PhiGiaoHang, dh.SoTienGiamGia, dh.TongTienPhaiTra,
       gd.LoaiGiaoDich, gd.PhuongThuc, gd.SoTien, gd.TrangThai
FROM dbo.DON_HANG AS dh
JOIN dbo.GIAO_DICH_THANH_TOAN AS gd ON gd.MaDonHang = dh.MaDonHang
WHERE dh.MaDonHang = N'DH0001';

DECLARE @MaDon NVARCHAR(20) = N'DH-DEMO-1A';
DECLARE @KetQua TABLE (
    Buoc INT NOT NULL PRIMARY KEY,
    ThaoTac NVARCHAR(90) NOT NULL,
    TienHang DECIMAL(19,0) NOT NULL,
    PhaiTra DECIMAL(19,0) NOT NULL
);

BEGIN TRY
    BEGIN TRANSACTION;

    INSERT dbo.GIO_HANG (MaGioHang, ThoiDiemTao, ThoiDiemCapNhat, TrangThai, MaKhachHang)
    VALUES (N'GH-DEMO-1A', '2026-11-10T09:45:00', '2026-11-10T10:15:00', N'Đã chuyển thành đơn', N'ND003');

    INSERT dbo.DON_HANG
        (MaDonHang, ThoiDiemDat, TrangThaiHienTai, PhuongThucTT, PhiGiaoHang,
         TenNguoiNhan, SDTNguoiNhan, SoNhaViTriNhan, DuongNhan, PhuongXaNhan, TinhThanhPhoNhan,
         MaKhachHang, MaGioHang, MaGiamGia)
    SELECT @MaDon, '2026-11-10T10:15:00', N'Chờ xác nhận', N'COD', 15000,
           TenNguoiNhan, SDTNhanHang, SoNhaViTri, Duong, PhuongXa, TinhThanhPho,
           MaKhachHang, N'GH-DEMO-1A', N'GG001'
    FROM dbo.DIA_CHI_NHAN_HANG WHERE MaDiaChi = N'DC003';

    INSERT dbo.CHI_TIET_DON_HANG (MaDonHang, STTDong, SoLuong, DonGiaLucDat, MaPhienBan)
    VALUES (@MaDon, 1, 2, 35000, N'PB001');

    INSERT dbo.CHI_TIET_DON_HANG (MaDonHang, STTDong, SoLuong, DonGiaLucDat, MaPhienBan, STTDongMuaKem)
    VALUES (@MaDon, 2, 2, 5000, N'PB014', 1);

    UPDATE dbo.DON_HANG SET SoTienGiamGia = 8000 WHERE MaDonHang = @MaDon;
    INSERT @KetQua
    SELECT 1, N'Hai ly và hai phần topping, giảm 8.000đ', TongTienHang, TongTienPhaiTra
    FROM dbo.DON_HANG WHERE MaDonHang = @MaDon;

    SELECT STTDong, MaPhienBan, SoLuong, DonGiaLucDat, ThanhTien
    FROM dbo.CHI_TIET_DON_HANG WHERE MaDonHang = @MaDon ORDER BY STTDong;

    UPDATE dbo.CHI_TIET_DON_HANG SET SoLuong = 3 WHERE MaDonHang = @MaDon;
    UPDATE dbo.DON_HANG SET SoTienGiamGia = ROUND(TongTienHang * 0.10, 0) WHERE MaDonHang = @MaDon;
    INSERT @KetQua
    SELECT 2, N'Đổi cả hai dòng lên số lượng 3', TongTienHang, TongTienPhaiTra
    FROM dbo.DON_HANG WHERE MaDonHang = @MaDon;

    DELETE dbo.CHI_TIET_DON_HANG WHERE MaDonHang = @MaDon AND STTDong = 2;
    UPDATE dbo.DON_HANG SET SoTienGiamGia = ROUND(TongTienHang * 0.10, 0) WHERE MaDonHang = @MaDon;
    INSERT @KetQua
    SELECT 3, N'Xóa dòng topping', TongTienHang, TongTienPhaiTra
    FROM dbo.DON_HANG WHERE MaDonHang = @MaDon;

    UPDATE dbo.PHIEN_BAN_SAN_PHAM SET GiaBanHienTai = GiaBanHienTai + 10000 WHERE MaPhienBan = N'PB001';
    INSERT @KetQua
    SELECT 4, N'Đổi giá bán trên menu', TongTienHang, TongTienPhaiTra
    FROM dbo.DON_HANG WHERE MaDonHang = @MaDon;

    SELECT Buoc, ThaoTac, TienHang, PhaiTra FROM @KetQua ORDER BY Buoc;
    ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0
        ROLLBACK TRANSACTION;
    THROW;
END CATCH;

BEGIN TRY
    BEGIN TRANSACTION;
    UPDATE dbo.DON_HANG SET SoTienGiamGia = TongTienHang + 1 WHERE MaDonHang = N'DH0001';
    ROLLBACK TRANSACTION;
    THROW 51502, N'Ca demo phải nhận lỗi CHECK khi tiền giảm vượt tổng hàng.', 1;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0
        ROLLBACK TRANSACTION;
    IF ERROR_NUMBER() <> 547 OR CHARINDEX(N'CK_DON_HANG_Tien', ERROR_MESSAGE()) = 0
        THROW;
    SELECT ERROR_NUMBER() AS MaLoi, ERROR_MESSAGE() AS NoiDungLoiMongDoi;
END CATCH;
GO
