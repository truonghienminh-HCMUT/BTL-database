-- Demo hàm dbo.fn_TinhTruocDonHang trên dữ liệu thử trong transaction (tự ROLLBACK).
SET NOCOUNT ON;
SET ANSI_NULLS ON;
SET ANSI_PADDING ON;
SET ANSI_WARNINGS ON;
SET ARITHABORT ON;
SET CONCAT_NULL_YIELDS_NULL ON;
SET QUOTED_IDENTIFIER ON;
SET NUMERIC_ROUNDABORT OFF;
SET XACT_ABORT ON;

BEGIN TRY
    BEGIN TRANSACTION;

    DECLARE @Now DATETIME2(0) = DATEADD(HOUR, 7, SYSUTCDATETIME());

    INSERT INTO dbo.NGUOI_DUNG (MaNguoiDung, Ho, TenGoi, SoDienThoai)
    VALUES (N'DEMO2C_KH', N'Demo', N'Khách 2C', N'0900000299');

    INSERT INTO dbo.KHACH_HANG (MaNguoiDung, NgayBatDau)
    VALUES (N'DEMO2C_KH', CONVERT(DATE, @Now));

    INSERT INTO dbo.DIA_CHI_NHAN_HANG (
        MaDiaChi, TenNguoiNhan, SDTNhanHang, NhanDiaChi,
        SoNhaViTri, Duong, PhuongXa, TinhThanhPho, MaKhachHang
    )
    VALUES
        (N'DEMO2C_DC1', N'Demo 2C', N'0900000299', N'Nhà', N'1', N'Lê Lợi', N'Bến Nghé', N'TP. Hồ Chí Minh', N'DEMO2C_KH'),
        (N'DEMO2C_DC2', N'Demo 2C', N'0900000299', N'Tỉnh', N'2', N'Trần Phú', N'Hải Châu', N'Đà Nẵng', N'DEMO2C_KH');

    INSERT INTO dbo.GIO_HANG (MaGioHang, ThoiDiemTao, ThoiDiemCapNhat, TrangThai, MaKhachHang)
    VALUES (N'DEMO2C_GH1', @Now, @Now, N'Đang hoạt động', N'DEMO2C_KH');

    INSERT INTO dbo.CHI_TIET_GIO_HANG (MaGioHang, STTDong, SoLuong, MaPhienBan)
    VALUES (N'DEMO2C_GH1', 1, 3, N'PB001');

    INSERT INTO dbo.MA_GIAM_GIA (
        MaDinhDanh, ChuoiMaSuDung, TenChuongTrinh, ThoiDiemBatDau, ThoiDiemKetThuc,
        TrangThai, LoaiGiam, GiaTriGiam, MucGiamToiDa, GiaTriDonToiThieu, GioiHanLuotDung
    )
    VALUES (
        N'DEMO2C_MG1', N'DEMO2C15', N'Demo giảm 15%', DATEADD(DAY, -1, @Now), DATEADD(DAY, 1, @Now),
        N'Hoạt động', N'Phần trăm', 15.00, 20000, 50000, 10
    );

    INSERT INTO dbo.AP_DUNG_MA_GIAM_GIA (MaDinhDanh, MaSanPham)
    SELECT N'DEMO2C_MG1', MaSanPham FROM dbo.PHIEN_BAN_SAN_PHAM WHERE MaPhienBan = N'PB001';

    SELECT N'1. Không áp mã giảm giá' AS KichBan, *
    FROM dbo.fn_TinhTruocDonHang(N'DEMO2C_KH', N'DEMO2C_GH1', N'DEMO2C_DC1', N'COD', NULL);

    SELECT N'2. Áp mã DEMO2C15 hợp lệ' AS KichBan, *
    FROM dbo.fn_TinhTruocDonHang(N'DEMO2C_KH', N'DEMO2C_GH1', N'DEMO2C_DC1', N'COD', N'DEMO2C15');

    SELECT N'3. Địa chỉ ngoài TP.HCM (lỗi 57011)' AS KichBan, *
    FROM dbo.fn_TinhTruocDonHang(N'DEMO2C_KH', N'DEMO2C_GH1', N'DEMO2C_DC2', N'COD', NULL);

    SELECT N'4. Mã giảm giá không tồn tại (lỗi 57001)' AS KichBan, *
    FROM dbo.fn_TinhTruocDonHang(N'DEMO2C_KH', N'DEMO2C_GH1', N'DEMO2C_DC1', N'COD', N'KHONG_CO');

    SELECT N'5. Tham số sai phương thức TT (lỗi 57000)' AS KichBan, *
    FROM dbo.fn_TinhTruocDonHang(N'DEMO2C_KH', N'DEMO2C_GH1', N'DEMO2C_DC1', N'Tiền mặt', NULL);

    ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO
