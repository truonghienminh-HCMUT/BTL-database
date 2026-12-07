SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
SET NOCOUNT ON;
SET XACT_ABORT OFF;
GO

IF OBJECT_ID(N'dbo.sp_ThongKeBanChay', N'P') IS NULL
    THROW 53999, N'TK00: chưa cài dbo.sp_ThongKeBanChay.', 1;
GO

DROP TABLE IF EXISTS #KyVong;
DROP TABLE IF EXISTS #KetQua;

CREATE TABLE #KyVong (
    Ca NVARCHAR(10) NOT NULL,
    XepHang BIGINT NOT NULL,
    MaSanPham NVARCHAR(20) NOT NULL,
    SoDon INT NOT NULL,
    TongSoLuong INT NOT NULL,
    DoanhThu DECIMAL(38,0) NOT NULL,
    DonGiaBinhQuan DECIMAL(19,0) NOT NULL
);

CREATE TABLE #KetQua (
    XepHang BIGINT NULL,
    MaSanPham NVARCHAR(20) NULL,
    TenSanPham NVARCHAR(120) NULL,
    TenDanhMuc NVARCHAR(120) NULL,
    LoaiSanPham NVARCHAR(10) NULL,
    SoDon INT NULL,
    TongSoLuong INT NULL,
    DoanhThu DECIMAL(38,0) NULL,
    DonGiaBinhQuan DECIMAL(19,0) NULL
);

INSERT #KyVong (Ca, XepHang, MaSanPham, SoDon, TongSoLuong, DoanhThu, DonGiaBinhQuan) VALUES
(N'TK01', 1, N'SP005', 3, 36, 1980000, 55000), (N'TK01', 2, N'SP007', 3, 18, 1006000, 55889),
(N'TK01', 3, N'SP001', 4, 19, 825000, 43421), (N'TK01', 4, N'SP003', 2, 16, 784000, 49000),
(N'TK01', 4, N'SP004', 2, 16, 784000, 49000), (N'TK01', 6, N'SP013', 1, 20, 160000, 8000),
(N'TK01', 7, N'SP006', 1, 1, 44000, 44000), (N'TK01', 8, N'SP011', 1, 2, 18000, 9000),
(N'TK01', 9, N'SP009', 1, 2, 10000, 5000),
(N'TK02', 1, N'SP005', 3, 36, 1980000, 55000), (N'TK02', 2, N'SP007', 3, 18, 1006000, 55889),
(N'TK02', 3, N'SP001', 4, 19, 825000, 43421), (N'TK02', 4, N'SP003', 2, 16, 784000, 49000),
(N'TK02', 4, N'SP004', 2, 16, 784000, 49000), (N'TK02', 6, N'SP013', 1, 20, 160000, 8000),
(N'TK03', 1, N'SP005', 3, 36, 1980000, 55000), (N'TK03', 2, N'SP007', 3, 18, 1006000, 55889),
(N'TK03', 3, N'SP001', 4, 19, 825000, 43421), (N'TK03', 4, N'SP013', 1, 20, 160000, 8000),
(N'TK04', 1, N'SP001', 4, 19, 825000, 43421), (N'TK04', 2, N'SP003', 2, 16, 784000, 49000),
(N'TK04', 2, N'SP004', 2, 16, 784000, 49000),
(N'TK05', 1, N'SP005', 3, 36, 1980000, 55000), (N'TK05', 2, N'SP007', 3, 18, 1006000, 55889),
(N'TK05', 3, N'SP001', 5, 21, 909000, 43286), (N'TK05', 4, N'SP003', 2, 16, 784000, 49000),
(N'TK05', 4, N'SP004', 2, 16, 784000, 49000), (N'TK05', 6, N'SP013', 1, 20, 160000, 8000),
(N'TK05', 7, N'SP006', 1, 1, 44000, 44000), (N'TK05', 8, N'SP011', 2, 3, 27000, 9000),
(N'TK05', 9, N'SP009', 1, 2, 10000, 5000),
(N'TK06', 1, N'SP007', 1, 8, 456000, 57000), (N'TK06', 2, N'SP004', 1, 8, 392000, 49000),
(N'TK06', 3, N'SP001', 1, 2, 70000, 35000), (N'TK06', 4, N'SP009', 1, 2, 10000, 5000);

INSERT #KyVong (Ca, XepHang, MaSanPham, SoDon, TongSoLuong, DoanhThu, DonGiaBinhQuan)
SELECT N'TK07', XepHang, MaSanPham, SoDon, TongSoLuong, DoanhThu, DonGiaBinhQuan
FROM #KyVong WHERE Ca = N'TK01';

DECLARE @Ca TABLE (
    ID INT IDENTITY PRIMARY KEY,
    Ca NVARCHAR(10) NOT NULL,
    MoTa NVARCHAR(200) NOT NULL,
    Lenh NVARCHAR(MAX) NOT NULL,
    LoiMongDoi INT NULL
);

INSERT @Ca (Ca, MoTa, Lenh, LoiMongDoi) VALUES
(N'TK01', N'Năm 2026, ngưỡng 1: 9 sản phẩm, SP003 và SP004 đồng hạng 4',
 N'EXEC dbo.sp_ThongKeBanChay @TuNgay = ''2026-01-01'', @DenNgay = ''2026-12-31'', @MaDanhMuc = NULL, @SoLuongToiThieu = 1;', NULL),
(N'TK02', N'HAVING ngưỡng 16: còn 6 sản phẩm',
 N'EXEC dbo.sp_ThongKeBanChay ''2026-01-01'', ''2026-12-31'', NULL, 16;', NULL),
(N'TK03', N'HAVING ngưỡng 17: còn 4 sản phẩm',
 N'EXEC dbo.sp_ThongKeBanChay ''2026-01-01'', ''2026-12-31'', NULL, 17;', NULL),
(N'TK04', N'Danh mục cha DM001 lấy cả DM002 và DM003',
 N'EXEC dbo.sp_ThongKeBanChay ''2026-01-01'', ''2026-12-31'', N''DM001'', 1;', NULL),
(N'TK05', N'Không giới hạn ngày: SP001 có thêm đơn 2025',
 N'EXEC dbo.sp_ThongKeBanChay NULL, NULL, NULL, 1;', NULL),
(N'TK06', N'Tháng 11/2026, ngày kết thúc tính trọn ngày',
 N'EXEC dbo.sp_ThongKeBanChay ''2026-11-01'', ''2026-11-30'', NULL, 1;', NULL),
(N'TK07', N'Mã danh mục chỉ có khoảng trắng được coi là không lọc',
 N'EXEC dbo.sp_ThongKeBanChay ''2026-01-01'', ''2026-12-31'', N''   '', 1;', NULL),
(N'TK08', N'Khoảng ngày không có đơn: 0 dòng',
 N'EXEC dbo.sp_ThongKeBanChay ''2027-01-01'', ''2027-12-31'', NULL, 1;', NULL),
(N'TK09', N'Ngày bắt đầu sau ngày kết thúc',
 N'EXEC dbo.sp_ThongKeBanChay ''2026-12-31'', ''2026-01-01'', NULL, 1;', 53011),
(N'TK10', N'Ngưỡng số lượng âm',
 N'EXEC dbo.sp_ThongKeBanChay ''2026-01-01'', ''2026-12-31'', NULL, -1;', 53012),
(N'TK11', N'Danh mục không tồn tại',
 N'EXEC dbo.sp_ThongKeBanChay ''2026-01-01'', ''2026-12-31'', N''DM999'', 1;', 53013);

DECLARE @i INT = 1, @n INT = (SELECT COUNT(*) FROM @Ca),
        @Ma NVARCHAR(10), @MoTa NVARCHAR(200), @Lenh NVARCHAR(MAX), @Loi INT,
        @LoiBat INT, @NoiDung NVARCHAR(2048), @SoDong INT;

WHILE @i <= @n
BEGIN
    SELECT @Ma = Ca, @MoTa = MoTa, @Lenh = Lenh, @Loi = LoiMongDoi FROM @Ca WHERE ID = @i;
    TRUNCATE TABLE #KetQua;
    SELECT @LoiBat = NULL, @NoiDung = NULL;

    BEGIN TRY
        INSERT #KetQua EXEC sys.sp_executesql @Lenh;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        SELECT @LoiBat = ERROR_NUMBER(), @NoiDung = ERROR_MESSAGE();
    END CATCH;

    IF @Loi IS NOT NULL
    BEGIN
        IF @LoiBat IS NULL OR @LoiBat <> @Loi
        BEGIN
            SET @NoiDung = CONCAT(@Ma, N' FAIL: mong đợi lỗi ', @Loi, N', nhận ', ISNULL(CONVERT(NVARCHAR(12), @LoiBat), N'không lỗi'), N' ', @NoiDung);
            THROW 53999, @NoiDung, 1;
        END;
        PRINT CONCAT(N'PASS ', @Ma, N': ', @MoTa, N' -> ', @LoiBat, N' ', @NoiDung);
    END
    ELSE
    BEGIN
        IF @LoiBat IS NOT NULL
        BEGIN
            SET @NoiDung = CONCAT(@Ma, N' FAIL (lẽ ra chạy được): ', @LoiBat, N' - ', @NoiDung);
            THROW 53999, @NoiDung, 1;
        END;
        IF EXISTS (
            SELECT XepHang, MaSanPham, SoDon, TongSoLuong, DoanhThu, DonGiaBinhQuan FROM #KetQua
            EXCEPT
            SELECT XepHang, MaSanPham, SoDon, TongSoLuong, DoanhThu, DonGiaBinhQuan FROM #KyVong WHERE Ca = @Ma
        ) OR EXISTS (
            SELECT XepHang, MaSanPham, SoDon, TongSoLuong, DoanhThu, DonGiaBinhQuan FROM #KyVong WHERE Ca = @Ma
            EXCEPT
            SELECT XepHang, MaSanPham, SoDon, TongSoLuong, DoanhThu, DonGiaBinhQuan FROM #KetQua
        )
        BEGIN
            SET @NoiDung = CONCAT(@Ma, N' FAIL: kết quả khác kỳ vọng. Xem bảng #KetQua và #KyVong.');
            SELECT N'Thực tế' AS Nguon, * FROM #KetQua;
            SELECT N'Kỳ vọng' AS Nguon, * FROM #KyVong WHERE Ca = @Ma;
            THROW 53999, @NoiDung, 1;
        END;
        SELECT @SoDong = COUNT(*) FROM #KetQua;
        PRINT CONCAT(N'PASS ', @Ma, N': ', @MoTa, N' (', @SoDong, N' dòng).');
    END;
    SET @i += 1;
END;

TRUNCATE TABLE #KetQua;
INSERT #KetQua EXEC dbo.sp_ThongKeBanChay '2026-01-01', '2026-12-31', NULL, 1;
IF NOT EXISTS (SELECT 1 FROM #KetQua WHERE MaSanPham = N'SP013' AND LoaiSanPham = N'Topping' AND TenDanhMuc = N'Topping')
   OR NOT EXISTS (SELECT 1 FROM #KetQua WHERE MaSanPham = N'SP001' AND LoaiSanPham = N'Đồ uống' AND TenDanhMuc = N'Cà phê pha phin')
    THROW 53999, N'TK12 FAIL: sai cột loại sản phẩm hoặc tên danh mục.', 1;
PRINT N'PASS TK12: cột loại sản phẩm và tên danh mục đúng.';

DROP TABLE #KyVong;
DROP TABLE #KetQua;
PRINT N'PASS TK: SP thống kê bán chạy của 2B (12 ca).';
GO
