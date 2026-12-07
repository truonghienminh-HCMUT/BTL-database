SET NOCOUNT ON;
SET ANSI_NULLS ON;
SET ANSI_PADDING ON;
SET ANSI_WARNINGS ON;
SET ARITHABORT ON;
SET CONCAT_NULL_YIELDS_NULL ON;
SET QUOTED_IDENTIFIER ON;
SET NUMERIC_ROUNDABORT OFF;
SET XACT_ABORT ON;

IF @@TRANCOUNT <> 0
    THROW 56001, N'Chạy test 3B ngoài transaction đang mở.', 1;
IF OBJECT_ID(N'dbo.fn_SoTienConPhaiHoan', N'FN') IS NULL
    THROW 56002, N'Chưa cài hàm dbo.fn_SoTienConPhaiHoan.', 1;
GO

BEGIN TRY
    BEGIN TRANSACTION;

    IF EXISTS (SELECT 1 FROM dbo.NGUOI_DUNG WHERE MaNguoiDung LIKE N'QA3B%')
       OR EXISTS (SELECT 1 FROM dbo.DON_HANG WHERE MaDonHang LIKE N'QA3B%')
        THROW 56003, N'Tiền tố QA3B đã tồn tại; test không ghi đè dữ liệu.', 1;

    IF NOT EXISTS (SELECT 1 FROM dbo.PHIEN_BAN_SAN_PHAM WHERE MaPhienBan = N'PB001')
       OR NOT EXISTS (SELECT 1 FROM dbo.DON_VI_GIAO_HANG WHERE MaDonVi = N'DV001')
        THROW 56004, N'Test cần seed 1A có sẵn PB001 và DV001.', 1;

    INSERT INTO dbo.NGUOI_DUNG (MaNguoiDung, Ho, TenGoi, SoDienThoai)
    VALUES
        (N'QA3B_KH', N'Test', N'Khach 3B', N'0900000301'),
        (N'QA3B_QTV', N'Test', N'Admin 3B', N'0900000302');

    INSERT INTO dbo.KHACH_HANG (MaNguoiDung, NgayBatDau)
    VALUES (N'QA3B_KH', '2026-01-01');

    INSERT INTO dbo.QUAN_TRI_VIEN (MaNguoiDung, MaNhanSu, NgayCapQuyen, TrangThaiQuyen)
    VALUES (N'QA3B_QTV', N'NS_QA3B', '2026-01-01', N'Còn hiệu lực');

    DECLARE @T0 DATETIME2(0) = '2026-11-01 09:00:00';
    DECLARE @T1 DATETIME2(0) = '2026-11-01 09:05:00';
    DECLARE @T2 DATETIME2(0) = '2026-11-01 09:10:00';
    DECLARE @T3 DATETIME2(0) = '2026-11-01 09:15:00';
    DECLARE @T4 DATETIME2(0) = '2026-11-01 09:20:00';

    INSERT INTO dbo.GIO_HANG (MaGioHang, ThoiDiemTao, ThoiDiemCapNhat, TrangThai, MaKhachHang)
    VALUES
        (N'QA3B_GH2A', @T0, @T0, N'Đã chuyển thành đơn', N'QA3B_KH'),
        (N'QA3B_GH2B', @T0, @T0, N'Đã chuyển thành đơn', N'QA3B_KH'),
        (N'QA3B_GH3',  @T0, @T0, N'Đã chuyển thành đơn', N'QA3B_KH'),
        (N'QA3B_GH4',  @T0, @T0, N'Đã chuyển thành đơn', N'QA3B_KH'),
        (N'QA3B_GH5',  @T0, @T0, N'Đã chuyển thành đơn', N'QA3B_KH'),
        (N'QA3B_GH6',  @T0, @T0, N'Đã chuyển thành đơn', N'QA3B_KH');

    INSERT INTO dbo.DON_HANG (
        MaDonHang, ThoiDiemDat, TrangThaiHienTai, PhuongThucTT,
        TenNguoiNhan, SDTNguoiNhan, SoNhaViTriNhan, DuongNhan, PhuongXaNhan, TinhThanhPhoNhan,
        MaKhachHang, MaGioHang, MaDonVi
    )
    VALUES
        (N'QA3B_DH2A', @T0, N'Chờ xác nhận', N'Trực tuyến', N'Test', N'0900000301', N'1', N'A', N'B', N'HCM', N'QA3B_KH', N'QA3B_GH2A', N'DV001'),
        (N'QA3B_DH2B', @T0, N'Chờ xác nhận', N'Trực tuyến', N'Test', N'0900000301', N'1', N'A', N'B', N'HCM', N'QA3B_KH', N'QA3B_GH2B', N'DV001'),
        (N'QA3B_DH3',  @T0, N'Chờ xác nhận', N'Trực tuyến', N'Test', N'0900000301', N'1', N'A', N'B', N'HCM', N'QA3B_KH', N'QA3B_GH3',  N'DV001'),
        (N'QA3B_DH4',  @T0, N'Chờ xác nhận', N'Trực tuyến', N'Test', N'0900000301', N'1', N'A', N'B', N'HCM', N'QA3B_KH', N'QA3B_GH4',  N'DV001'),
        (N'QA3B_DH5',  @T0, N'Chờ xác nhận', N'Trực tuyến', N'Test', N'0900000301', N'1', N'A', N'B', N'HCM', N'QA3B_KH', N'QA3B_GH5',  N'DV001'),
        (N'QA3B_DH6',  @T0, N'Chờ xác nhận', N'COD',        N'Test', N'0900000301', N'1', N'A', N'B', N'HCM', N'QA3B_KH', N'QA3B_GH6',  N'DV001');

    INSERT INTO dbo.CHI_TIET_DON_HANG (MaDonHang, STTDong, SoLuong, DonGiaLucDat, MaPhienBan)
    VALUES
        (N'QA3B_DH2A', 1, 2, 60000, N'PB001'),
        (N'QA3B_DH2B', 1, 2, 60000, N'PB001'),
        (N'QA3B_DH3',  1, 2, 60000, N'PB001'),
        (N'QA3B_DH4',  1, 2, 60000, N'PB001'),
        (N'QA3B_DH5',  1, 2, 60000, N'PB001'),
        (N'QA3B_DH6',  1, 1, 85000, N'PB001');

    UPDATE dbo.DON_HANG SET TrangThaiHienTai = N'Hoàn tất' WHERE MaDonHang = N'QA3B_DH2A';
    UPDATE dbo.DON_HANG SET TrangThaiHienTai = N'Đang giao' WHERE MaDonHang = N'QA3B_DH2B';
    UPDATE dbo.DON_HANG
    SET TrangThaiHienTai = N'Đã hủy', LyDoHuy = N'Test 3B'
    WHERE MaDonHang IN (N'QA3B_DH3', N'QA3B_DH4', N'QA3B_DH5', N'QA3B_DH6');

    INSERT INTO dbo.LICH_SU_TRANG_THAI (MaDonHang, STTTrongDon, TrangThaiTruoc, TrangThaiSau, ThoiDiemThayDoi, MaNguoiDung)
    VALUES
        (N'QA3B_DH3', 1, NULL, N'Chờ xác nhận', @T0, N'QA3B_KH'),
        (N'QA3B_DH3', 2, N'Chờ xác nhận', N'Đã hủy', @T2, N'QA3B_QTV'),
        (N'QA3B_DH4', 1, NULL, N'Chờ xác nhận', @T0, N'QA3B_KH'),
        (N'QA3B_DH4', 2, N'Chờ xác nhận', N'Đã hủy', @T2, N'QA3B_QTV'),
        (N'QA3B_DH5', 1, NULL, N'Chờ xác nhận', @T0, N'QA3B_KH'),
        (N'QA3B_DH5', 2, N'Chờ xác nhận', N'Đã hủy', @T2, N'QA3B_QTV'),
        (N'QA3B_DH6', 1, NULL, N'Chờ xác nhận', @T0, N'QA3B_KH'),
        (N'QA3B_DH6', 2, N'Chờ xác nhận', N'Đã xác nhận', @T1, N'QA3B_QTV'),
        (N'QA3B_DH6', 3, N'Đã xác nhận', N'Đang chuẩn bị', @T1, N'QA3B_QTV'),
        (N'QA3B_DH6', 4, N'Đang chuẩn bị', N'Đang giao', @T1, N'QA3B_QTV'),
        (N'QA3B_DH6', 5, N'Đang giao', N'Đã hủy', @T2, N'QA3B_QTV');

    INSERT INTO dbo.GIAO_DICH_THANH_TOAN (
        MaGiaoDich, LoaiGiaoDich, PhuongThuc, SoTien, ThoiDiemKhoiTao, ThoiDiemHoanTat,
        TrangThai, MaDonHang, MaGiaoDichGoc, MaQTV
    )
    VALUES
        (N'QA3B_GD3_THU',  N'Thu tiền',  N'Trực tuyến', 120000, @T0, @T1,  N'Thành công', N'QA3B_DH3', NULL, NULL),
        (N'QA3B_GD3_HOAN', N'Hoàn tiền', N'Trực tuyến', 120000, @T3, NULL, N'Đang chờ',   N'QA3B_DH3', N'QA3B_GD3_THU', N'QA3B_QTV'),
        (N'QA3B_GD4_THU',  N'Thu tiền',  N'Trực tuyến', 120000, @T0, @T1,  N'Thành công', N'QA3B_DH4', NULL, NULL),
        (N'QA3B_GD4_FAIL', N'Hoàn tiền', N'Trực tuyến', 120000, @T3, @T3,  N'Thất bại',   N'QA3B_DH4', N'QA3B_GD4_THU', N'QA3B_QTV'),
        (N'QA3B_GD5_THU',  N'Thu tiền',  N'Trực tuyến', 120000, @T0, @T1,  N'Thành công', N'QA3B_DH5', NULL, NULL),
        (N'QA3B_GD5_HOAN', N'Hoàn tiền', N'Trực tuyến', 120000, @T3, @T4,  N'Thành công', N'QA3B_DH5', N'QA3B_GD5_THU', N'QA3B_QTV'),
        (N'QA3B_GD6_COD',  N'Thu tiền',  N'COD',        85000,  @T0, @T1,  N'Thành công', N'QA3B_DH6', NULL, NULL);

    DECLARE @KQ TABLE (
        Ca INT PRIMARY KEY,
        MoTa NVARCHAR(150),
        MongDoi DECIMAL(19,0),
        ThucTe DECIMAL(19,0)
    );

    INSERT INTO @KQ (Ca, MoTa, MongDoi, ThucTe)
    VALUES
        (1, N'Ca 1a: Mã đơn NULL', -1, dbo.fn_SoTienConPhaiHoan(NULL)),
        (2, N'Ca 1b: Mã đơn rỗng', -1, dbo.fn_SoTienConPhaiHoan(N'   ')),
        (3, N'Ca 1c: Mã đơn không tồn tại', -1, dbo.fn_SoTienConPhaiHoan(N'QA3B_KHONG_CO')),
        (4, N'Ca 1d: Mã đơn quá 20 ký tự', -1, dbo.fn_SoTienConPhaiHoan(REPLICATE(N'X', 21))),
        (5, N'Ca 2a: Đơn Hoàn tất (chưa hủy)', -2, dbo.fn_SoTienConPhaiHoan(N'QA3B_DH2A')),
        (6, N'Ca 2b: Đơn Đang giao (chưa hủy)', -2, dbo.fn_SoTienConPhaiHoan(N'QA3B_DH2B')),
        (7, N'Ca 3: Đơn Đã hủy còn giao dịch hoàn Đang chờ', -3, dbo.fn_SoTienConPhaiHoan(N'QA3B_DH3')),
        (8, N'Ca 4: Đơn trực tuyến Đã hủy chưa hoàn thành công', 120000, dbo.fn_SoTienConPhaiHoan(N'QA3B_DH4')),
        (9, N'Ca 5: Đơn trực tuyến Đã hủy đã hoàn thành công', 0, dbo.fn_SoTienConPhaiHoan(N'QA3B_DH5')),
        (10, N'Ca 6: Đơn COD giao thất bại chuyển Đã hủy', 0, dbo.fn_SoTienConPhaiHoan(N'QA3B_DH6'));

    SELECT
        Ca,
        MoTa,
        MongDoi,
        ThucTe,
        CASE WHEN ThucTe = MongDoi THEN N'PASS' ELSE N'FAIL' END AS KetQua
    FROM @KQ
    ORDER BY Ca;

    IF EXISTS (SELECT 1 FROM @KQ WHERE ThucTe IS NULL OR ThucTe <> MongDoi)
        THROW 56005, N'FAIL 3B: Có ca kiểm thử fn_SoTienConPhaiHoan không khớp kết quả mong đợi.', 1;

    ROLLBACK TRANSACTION;

    IF EXISTS (SELECT 1 FROM dbo.NGUOI_DUNG WHERE MaNguoiDung LIKE N'QA3B%')
        THROW 56006, N'FAIL 3B: Dữ liệu test chưa được hoàn tác sau ROLLBACK.', 1;

    PRINT N'PASS 3B: Đạt cả 6 kịch bản (10 assertion) cho dbo.fn_SoTienConPhaiHoan; đã ROLLBACK sạch dữ liệu.';
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0
        ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO
