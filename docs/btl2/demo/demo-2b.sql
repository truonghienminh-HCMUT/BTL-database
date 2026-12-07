SET ANSI_NULLS ON;
SET ANSI_PADDING ON;
SET ANSI_WARNINGS ON;
SET ARITHABORT ON;
SET CONCAT_NULL_YIELDS_NULL ON;
SET QUOTED_IDENTIFIER ON;
SET NUMERIC_ROUNDABORT OFF;
SET NOCOUNT ON;
SET XACT_ABORT ON;
GO

IF @@TRANCOUNT <> 0
    THROW 53901, N'Mở cửa sổ mới để chạy demo 2B.', 1;
IF OBJECT_ID(N'dbo.trg_CTDH_MuaKem', N'TR') IS NULL OR OBJECT_ID(N'dbo.sp_ThongKeBanChay', N'P') IS NULL
    THROW 53902, N'Chưa cài phần 2B. Chạy database/run_2b.sql trước.', 1;
GO

SELECT N'Bước 1: dữ liệu mẫu hợp lệ' AS Buoc, ct.MaDonHang, ct.STTDong, sp.TenSanPham, ct.SoLuong,
       ct.STTDongMuaKem, CASE WHEN tp.MaSanPham IS NULL THEN N'Đồ uống' ELSE N'Topping' END AS Loai
FROM dbo.CHI_TIET_DON_HANG AS ct
JOIN dbo.PHIEN_BAN_SAN_PHAM AS pb ON pb.MaPhienBan = ct.MaPhienBan
JOIN dbo.SAN_PHAM AS sp ON sp.MaSanPham = pb.MaSanPham
LEFT JOIN dbo.TOPPING AS tp ON tp.MaSanPham = sp.MaSanPham
WHERE ct.MaDonHang IN (N'DH0001', N'DH0005')
ORDER BY ct.MaDonHang, ct.STTDong;

SELECT COUNT(*) AS SoDongViPhamTrongCSDL FROM dbo.vw_ViPhamMuaKem;
GO

DECLARE @DungDon NVARCHAR(MAX) = N'
INSERT dbo.GIO_HANG (MaGioHang, ThoiDiemTao, ThoiDiemCapNhat, TrangThai, MaKhachHang)
VALUES (N''GH-DEMO-2B'', ''2026-12-01T09:00:00'', ''2026-12-01T09:10:00'', N''Đã chuyển thành đơn'', N''ND003'');
INSERT dbo.DON_HANG
    (MaDonHang, ThoiDiemDat, TrangThaiHienTai, PhuongThucTT, PhiGiaoHang,
     TenNguoiNhan, SDTNguoiNhan, SoNhaViTriNhan, DuongNhan, PhuongXaNhan, TinhThanhPhoNhan,
     MaKhachHang, MaGioHang)
SELECT N''DH-DEMO-2B'', ''2026-12-01T09:10:00'', N''Chờ xác nhận'', N''COD'', 15000,
       TenNguoiNhan, SDTNhanHang, SoNhaViTri, Duong, PhuongXa, TinhThanhPho, MaKhachHang, N''GH-DEMO-2B''
FROM dbo.DIA_CHI_NHAN_HANG WHERE MaDiaChi = N''DC003'';
INSERT dbo.CHI_TIET_DON_HANG (MaDonHang, STTDong, SoLuong, DonGiaLucDat, MaPhienBan)
VALUES (N''DH-DEMO-2B'', 1, 2, 35000, N''PB001'');
';

DECLARE @Buoc TABLE (ID INT IDENTITY PRIMARY KEY, Buoc NVARCHAR(10), ThaoTac NVARCHAR(200), Lenh NVARCHAR(MAX));
INSERT @Buoc (Buoc, ThaoTac, Lenh) VALUES
(N'2a', N'Gắn 2 phần trân châu vào 2 ly phin sữa',
 N'INSERT dbo.CHI_TIET_DON_HANG (MaDonHang, STTDong, SoLuong, DonGiaLucDat, MaPhienBan, STTDongMuaKem) VALUES (N''DH-DEMO-2B'', 2, 2, 5000, N''PB014'', 1);'),
(N'2b', N'Gắn topping vào một dòng topping',
 N'INSERT dbo.CHI_TIET_DON_HANG (MaDonHang, STTDong, SoLuong, DonGiaLucDat, MaPhienBan, STTDongMuaKem) VALUES (N''DH-DEMO-2B'', 2, 2, 5000, N''PB014'', 1);
   INSERT dbo.CHI_TIET_DON_HANG (MaDonHang, STTDong, SoLuong, DonGiaLucDat, MaPhienBan, STTDongMuaKem) VALUES (N''DH-DEMO-2B'', 3, 2, 7000, N''PB015'', 2);'),
(N'2c', N'3 phần thạch cho 2 ly',
 N'INSERT dbo.CHI_TIET_DON_HANG (MaDonHang, STTDong, SoLuong, DonGiaLucDat, MaPhienBan, STTDongMuaKem) VALUES (N''DH-DEMO-2B'', 2, 3, 7000, N''PB015'', 1);'),
(N'2d', N'Đổi dòng đồ uống từ 2 ly thành 3 ly, topping vẫn 2 phần',
 N'INSERT dbo.CHI_TIET_DON_HANG (MaDonHang, STTDong, SoLuong, DonGiaLucDat, MaPhienBan, STTDongMuaKem) VALUES (N''DH-DEMO-2B'', 2, 2, 5000, N''PB014'', 1);
   UPDATE dbo.CHI_TIET_DON_HANG SET SoLuong = 3 WHERE MaDonHang = N''DH-DEMO-2B'' AND STTDong = 1;'),
(N'2e', N'Đổi cả số ly và số phần trong một câu UPDATE',
 N'INSERT dbo.CHI_TIET_DON_HANG (MaDonHang, STTDong, SoLuong, DonGiaLucDat, MaPhienBan, STTDongMuaKem) VALUES (N''DH-DEMO-2B'', 2, 2, 5000, N''PB014'', 1);
   UPDATE dbo.CHI_TIET_DON_HANG SET SoLuong = 3 WHERE MaDonHang = N''DH-DEMO-2B'';'),
(N'2f', N'Gắn ly phin đen (đồ uống) vào ly phin sữa',
 N'INSERT dbo.CHI_TIET_DON_HANG (MaDonHang, STTDong, SoLuong, DonGiaLucDat, MaPhienBan, STTDongMuaKem) VALUES (N''DH-DEMO-2B'', 2, 1, 29000, N''PB003'', 1);'),
(N'3', N'Đổi sản phẩm của phiên bản PB014 (đã bán làm topping) sang đồ uống, đi thẳng không qua SP 2A',
 N'UPDATE dbo.PHIEN_BAN_SAN_PHAM SET MaSanPham = N''SP001'', TenPhienBan = N''Size demo'', DungTichMl = 350, KhoiLuongG = NULL WHERE MaPhienBan = N''PB014'';');

DECLARE @KetQua TABLE (Buoc NVARCHAR(10), ThaoTac NVARCHAR(200), KetQua NVARCHAR(20), MaLoi INT NULL,
                       ThongBao NVARCHAR(2048) NULL, TienHangSauThaoTac DECIMAL(19,0) NULL);
DECLARE @i INT = 1, @n INT = (SELECT COUNT(*) FROM @Buoc), @B NVARCHAR(10), @T NVARCHAR(200),
        @L NVARCHAR(MAX), @ToanBo NVARCHAR(MAX), @Tien DECIMAL(19,0);

WHILE @i <= @n
BEGIN
    SELECT @B = Buoc, @T = ThaoTac, @L = Lenh FROM @Buoc WHERE ID = @i;
    SET @ToanBo = CONCAT(@DungDon, @L);
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC sys.sp_executesql @ToanBo;
        SELECT @Tien = TongTienHang FROM dbo.DON_HANG WHERE MaDonHang = N'DH-DEMO-2B';
        ROLLBACK TRANSACTION;
        INSERT @KetQua VALUES (@B, @T, N'Thành công', NULL, NULL, @Tien);
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        INSERT @KetQua VALUES (@B, @T, N'Bị chặn', ERROR_NUMBER(), ERROR_MESSAGE(), NULL);
    END CATCH;
    SET @i += 1;
END;

SELECT Buoc, ThaoTac, KetQua, MaLoi, ThongBao, TienHangSauThaoTac FROM @KetQua ORDER BY Buoc;
GO

SELECT N'Bước 4: trước khi chạy' AS Buoc, COUNT(*) AS SoDongCuaDH0008 FROM dbo.CHI_TIET_DON_HANG WHERE MaDonHang = N'DH0008';
BEGIN TRY
    INSERT dbo.CHI_TIET_DON_HANG (MaDonHang, STTDong, SoLuong, DonGiaLucDat, MaPhienBan, STTDongMuaKem)
    VALUES (N'DH0008', 3, 1, 9000, N'PB016', 1),
           (N'DH0008', 4, 1, 29000, N'PB003', 1),
           (N'DH0008', 5, 2, 8000, N'PB018', 1);
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    SELECT N'Bước 4: một câu INSERT 3 dòng, dòng 4 sai' AS Buoc, ERROR_NUMBER() AS MaLoi, ERROR_MESSAGE() AS ThongBao;
END CATCH;
SELECT N'Bước 4: sau khi chạy' AS Buoc, COUNT(*) AS SoDongCuaDH0008 FROM dbo.CHI_TIET_DON_HANG WHERE MaDonHang = N'DH0008';
GO

SELECT N'Bước 5a: năm 2026, ngưỡng 16' AS Buoc;
EXEC dbo.sp_ThongKeBanChay @TuNgay = '2026-01-01', @DenNgay = '2026-12-31', @MaDanhMuc = NULL, @SoLuongToiThieu = 16;
SELECT N'Bước 5b: năm 2026, ngưỡng 17' AS Buoc;
EXEC dbo.sp_ThongKeBanChay @TuNgay = '2026-01-01', @DenNgay = '2026-12-31', @MaDanhMuc = NULL, @SoLuongToiThieu = 17;
SELECT N'Bước 5c: danh mục cha Cà phê (DM001)' AS Buoc;
EXEC dbo.sp_ThongKeBanChay @TuNgay = '2026-01-01', @DenNgay = '2026-12-31', @MaDanhMuc = N'DM001', @SoLuongToiThieu = 1;
GO

BEGIN TRY
    EXEC dbo.sp_ThongKeBanChay @TuNgay = '2026-12-31', @DenNgay = '2026-01-01', @MaDanhMuc = NULL, @SoLuongToiThieu = 1;
END TRY
BEGIN CATCH
    SELECT N'Bước 5d: tham số sai' AS Buoc, ERROR_NUMBER() AS MaLoi, ERROR_MESSAGE() AS ThongBao;
END CATCH;
GO
