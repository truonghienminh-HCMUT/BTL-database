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
    THROW 53999, N'Mở cửa sổ mới, không có giao dịch đang mở, rồi chạy lại test 2B.', 1;

IF OBJECT_ID(N'dbo.vw_ViPhamMuaKem', N'V') IS NULL
   OR NOT EXISTS (SELECT 1 FROM sys.triggers WHERE name = N'trg_CTDH_MuaKem'
                  AND parent_id = OBJECT_ID(N'dbo.CHI_TIET_DON_HANG') AND is_disabled = 0)
   OR NOT EXISTS (SELECT 1 FROM sys.triggers WHERE name = N'trg_PB_MuaKem'
                  AND parent_id = OBJECT_ID(N'dbo.PHIEN_BAN_SAN_PHAM') AND is_disabled = 0)
    THROW 53999, N'TRG00: thiếu view hoặc trigger SC21 của 2B.', 1;

IF (SELECT COUNT(*) FROM sys.trigger_events AS e
    JOIN sys.triggers AS t ON t.object_id = e.object_id
    WHERE t.name = N'trg_CTDH_MuaKem' AND e.is_first = 1 AND e.type_desc IN (N'INSERT', N'UPDATE')) <> 2
    THROW 53999, N'TRG00: trg_CTDH_MuaKem phải chạy đầu tiên cho INSERT và UPDATE.', 1;

IF EXISTS (SELECT 1 FROM dbo.vw_ViPhamMuaKem)
    THROW 53999, N'TRG00: dữ liệu mẫu đang có dòng mua kèm vi phạm SC21.', 1;

PRINT N'PASS TRG00: view, hai trigger, thứ tự First và dữ liệu mẫu hợp lệ.';
GO

DECLARE @DungDon NVARCHAR(MAX) = N'
INSERT dbo.GIO_HANG (MaGioHang, ThoiDiemTao, ThoiDiemCapNhat, TrangThai, MaKhachHang)
VALUES (N''GH-T2B'', ''2026-12-01T09:00:00'', ''2026-12-01T09:10:00'', N''Đã chuyển thành đơn'', N''ND003'');
INSERT dbo.DON_HANG
    (MaDonHang, ThoiDiemDat, TrangThaiHienTai, PhuongThucTT, PhiGiaoHang,
     TenNguoiNhan, SDTNguoiNhan, SoNhaViTriNhan, DuongNhan, PhuongXaNhan, TinhThanhPhoNhan,
     MaKhachHang, MaGioHang)
SELECT N''DH-T2B'', ''2026-12-01T09:10:00'', N''Chờ xác nhận'', N''COD'', 15000,
       TenNguoiNhan, SDTNhanHang, SoNhaViTri, Duong, PhuongXa, TinhThanhPho, MaKhachHang, N''GH-T2B''
FROM dbo.DIA_CHI_NHAN_HANG WHERE MaDiaChi = N''DC003'';
INSERT dbo.CHI_TIET_DON_HANG (MaDonHang, STTDong, SoLuong, DonGiaLucDat, MaPhienBan)
VALUES (N''DH-T2B'', 1, 2, 35000, N''PB001'');
INSERT dbo.CHI_TIET_DON_HANG (MaDonHang, STTDong, SoLuong, DonGiaLucDat, MaPhienBan, STTDongMuaKem)
VALUES (N''DH-T2B'', 2, 2, 5000, N''PB014'', 1);
IF NOT EXISTS (SELECT 1 FROM dbo.DON_HANG WHERE MaDonHang = N''DH-T2B'' AND TongTienHang = 80000 AND TongTienPhaiTra = 95000)
    THROW 53998, N''Dựng đơn thử: gắn 2 phần topping vào 2 ly phải hợp lệ và tiền hàng 80.000đ.'', 1;
';

DECLARE @Ca TABLE (
    ID INT IDENTITY PRIMARY KEY,
    Ma NVARCHAR(10) NOT NULL,
    MoTa NVARCHAR(200) NOT NULL,
    Lenh NVARCHAR(MAX) NOT NULL,
    LoiMongDoi INT NULL,
    PhaiChua NVARCHAR(200) NULL
);

INSERT @Ca (Ma, MoTa, Lenh, LoiMongDoi, PhaiChua) VALUES
(N'TRG01', N'INSERT: gắn đồ uống vào đồ uống',
 N'INSERT dbo.CHI_TIET_DON_HANG (MaDonHang, STTDong, SoLuong, DonGiaLucDat, MaPhienBan, STTDongMuaKem) VALUES (N''DH-T2B'', 3, 1, 29000, N''PB003'', 1);',
 53001, N'Đơn DH-T2B, dòng 3: ''Phin đen đá'' không phải topping'),
(N'TRG02', N'INSERT: gắn topping vào topping',
 N'INSERT dbo.CHI_TIET_DON_HANG (MaDonHang, STTDong, SoLuong, DonGiaLucDat, MaPhienBan, STTDongMuaKem) VALUES (N''DH-T2B'', 3, 2, 7000, N''PB015'', 2);',
 53002, N'dòng 2 là ''Trân châu đen'''),
(N'TRG03', N'INSERT: 3 phần topping cho 2 ly',
 N'INSERT dbo.CHI_TIET_DON_HANG (MaDonHang, STTDong, SoLuong, DonGiaLucDat, MaPhienBan, STTDongMuaKem) VALUES (N''DH-T2B'', 3, 3, 7000, N''PB015'', 1);',
 53003, N'Đơn DH-T2B, dòng 3: 3 phần ''Thạch cà phê'' không chia hết cho 2 ly của dòng 1.'),
(N'TRG04', N'UPDATE vai dòng đồ uống: 2 ly thành 3 ly, topping vẫn 2 phần',
 N'UPDATE dbo.CHI_TIET_DON_HANG SET SoLuong = 3 WHERE MaDonHang = N''DH-T2B'' AND STTDong = 1;',
 53003, N'Đơn DH-T2B, dòng 2: 2 phần ''Trân châu đen'' không chia hết cho 3 ly của dòng 1.'),
(N'TRG05', N'UPDATE vai dòng topping: đổi phiên bản topping thành đồ uống',
 N'UPDATE dbo.CHI_TIET_DON_HANG SET MaPhienBan = N''PB003'' WHERE MaDonHang = N''DH-T2B'' AND STTDong = 2;',
 53001, N'Đơn DH-T2B, dòng 2'),
(N'TRG06', N'UPDATE vai dòng đồ uống: đổi phiên bản đồ uống thành topping',
 N'UPDATE dbo.CHI_TIET_DON_HANG SET MaPhienBan = N''PB015'' WHERE MaDonHang = N''DH-T2B'' AND STTDong = 1;',
 53002, N'dòng 1 là ''Thạch cà phê'''),
(N'TRG07', N'UPDATE: chuyển topping sang mua kèm một dòng topping',
 N'INSERT dbo.CHI_TIET_DON_HANG (MaDonHang, STTDong, SoLuong, DonGiaLucDat, MaPhienBan) VALUES (N''DH-T2B'', 3, 1, 7000, N''PB015'');
   UPDATE dbo.CHI_TIET_DON_HANG SET STTDongMuaKem = 3 WHERE MaDonHang = N''DH-T2B'' AND STTDong = 2;',
 53002, N'dòng 3 là ''Thạch cà phê'''),
(N'TRG08', N'Một câu INSERT 3 dòng, dòng giữa sai: hủy cả câu',
 N'INSERT dbo.CHI_TIET_DON_HANG (MaDonHang, STTDong, SoLuong, DonGiaLucDat, MaPhienBan, STTDongMuaKem)
   VALUES (N''DH-T2B'', 3, 2, 7000, N''PB015'', 1), (N''DH-T2B'', 4, 3, 9000, N''PB016'', 1), (N''DH-T2B'', 5, 2, 8000, N''PB018'', 1);',
 53003, N'dòng 4'),
(N'TRG09', N'UPDATE một câu sửa cả số ly và số phần: hợp lệ',
 N'UPDATE dbo.CHI_TIET_DON_HANG SET SoLuong = 3 WHERE MaDonHang = N''DH-T2B'';
   IF NOT EXISTS (SELECT 1 FROM dbo.DON_HANG WHERE MaDonHang = N''DH-T2B'' AND TongTienHang = 120000)
      OR NOT EXISTS (SELECT 1 FROM dbo.CHI_TIET_DON_HANG WHERE MaDonHang = N''DH-T2B'' AND STTDong = 2 AND ThanhTien = 15000)
       THROW 53998, N''Sai tiền sau khi sửa 3 ly và 3 phần.'', 1;',
 NULL, NULL),
(N'TRG10', N'INSERT nhiều dòng hợp lệ: 4 phần cho 2 ly và một topping mua riêng',
 N'INSERT dbo.CHI_TIET_DON_HANG (MaDonHang, STTDong, SoLuong, DonGiaLucDat, MaPhienBan, STTDongMuaKem)
   VALUES (N''DH-T2B'', 3, 4, 9000, N''PB016'', 1), (N''DH-T2B'', 4, 1, 8000, N''PB018'', NULL);
   IF NOT EXISTS (SELECT 1 FROM dbo.DON_HANG WHERE MaDonHang = N''DH-T2B'' AND TongTienHang = 124000)
       THROW 53998, N''Sai tiền hàng sau khi thêm 2 dòng hợp lệ.'', 1;',
 NULL, NULL),
(N'TRG11', N'UPDATE cột không liên quan (ghi chú, đơn giá): không bị chặn',
 N'UPDATE dbo.CHI_TIET_DON_HANG SET GhiChuTuyChinh = N''Ít đá'', DonGiaLucDat = 6000 WHERE MaDonHang = N''DH-T2B'' AND STTDong = 2;
   IF NOT EXISTS (SELECT 1 FROM dbo.DON_HANG WHERE MaDonHang = N''DH-T2B'' AND TongTienHang = 82000)
       THROW 53998, N''Trigger tính tiền 1A phải vẫn chạy khi sửa đơn giá.'', 1;',
 NULL, NULL),
(N'TRG12', N'PHIEN_BAN: chuyển topping đã bán (PB014) sang sản phẩm đồ uống',
 N'UPDATE dbo.PHIEN_BAN_SAN_PHAM SET MaSanPham = N''SP001'', TenPhienBan = N''Size QA'', DungTichMl = 350, KhoiLuongG = NULL WHERE MaPhienBan = N''PB014'';',
 53004, N'Không thể chuyển phiên bản PB014'),
(N'TRG13', N'PHIEN_BAN: chuyển đồ uống đã bán (PB001) sang sản phẩm topping',
 N'UPDATE dbo.PHIEN_BAN_SAN_PHAM SET MaSanPham = N''SP009'', TenPhienBan = N''Phần QA'', DungTichMl = NULL, KhoiLuongG = 20 WHERE MaPhienBan = N''PB001'';',
 53004, N'Không thể chuyển phiên bản PB001'),
(N'TRG14', N'PHIEN_BAN: đổi topping sang topping khác, đổi giá: không bị chặn',
 N'UPDATE dbo.PHIEN_BAN_SAN_PHAM SET MaSanPham = N''SP013'', TenPhienBan = N''Phần QA'' WHERE MaPhienBan = N''PB017'';
   UPDATE dbo.PHIEN_BAN_SAN_PHAM SET GiaBanHienTai = GiaBanHienTai + 1000 WHERE MaPhienBan = N''PB014'';',
 NULL, NULL);

DECLARE @i INT = 1, @n INT = (SELECT COUNT(*) FROM @Ca),
        @Ma NVARCHAR(10), @MoTa NVARCHAR(200), @Lenh NVARCHAR(MAX), @Loi INT, @PhaiChua NVARCHAR(200),
        @ToanBo NVARCHAR(MAX), @LoiBat INT, @NoiDung NVARCHAR(2048);

WHILE @i <= @n
BEGIN
    SELECT @Ma = Ma, @MoTa = MoTa, @Lenh = Lenh, @Loi = LoiMongDoi, @PhaiChua = PhaiChua
    FROM @Ca WHERE ID = @i;
    SET @ToanBo = CONCAT(@DungDon, @Lenh);
    SET @LoiBat = NULL;

    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC sys.sp_executesql @ToanBo;
        ROLLBACK TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        SELECT @LoiBat = ERROR_NUMBER(), @NoiDung = ERROR_MESSAGE();
    END CATCH;

    IF @Loi IS NULL AND @LoiBat IS NOT NULL
    BEGIN
        SET @NoiDung = CONCAT(@Ma, N' FAIL (lẽ ra hợp lệ): ', @LoiBat, N' - ', @NoiDung);
        THROW 53999, @NoiDung, 1;
    END;
    IF @Loi IS NOT NULL AND @LoiBat IS NULL
    BEGIN
        SET @NoiDung = CONCAT(@Ma, N' FAIL: thao tác vi phạm SC21 không bị chặn.');
        THROW 53999, @NoiDung, 1;
    END;
    IF @Loi IS NOT NULL AND (@LoiBat <> @Loi OR CHARINDEX(@PhaiChua, @NoiDung) = 0)
    BEGIN
        SET @NoiDung = CONCAT(@Ma, N' FAIL: mong đợi lỗi ', @Loi, N' chứa "', @PhaiChua, N'", nhận ', @LoiBat, N' - ', @NoiDung);
        THROW 53999, @NoiDung, 1;
    END;

    PRINT CONCAT(N'PASS ', @Ma, N': ', @MoTa, CASE WHEN @Loi IS NOT NULL THEN CONCAT(N' -> ', @LoiBat, N' ', @NoiDung) END);
    SET @i += 1;
END;

IF EXISTS (SELECT 1 FROM dbo.DON_HANG WHERE MaDonHang = N'DH-T2B')
   OR EXISTS (SELECT 1 FROM dbo.GIO_HANG WHERE MaGioHang = N'GH-T2B')
   OR EXISTS (SELECT 1 FROM dbo.PHIEN_BAN_SAN_PHAM WHERE MaPhienBan IN (N'PB014', N'PB017') AND MaSanPham NOT IN (N'SP009', N'SP012'))
    THROW 53999, N'TRG99: dữ liệu thử chưa được hoàn tác.', 1;

PRINT N'PASS TRG: trigger SC21 của 2B (14 ca, dữ liệu thử đã hoàn tác).';
GO
