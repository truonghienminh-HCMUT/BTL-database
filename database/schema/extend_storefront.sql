-- Run in the application database. Safe to apply again.
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
SET XACT_ABORT ON;
BEGIN TRANSACTION;
IF COL_LENGTH(N'dbo.DON_HANG', N'HinhThucNhan') IS NULL
BEGIN
    ALTER TABLE dbo.DON_HANG ADD HinhThucNhan NVARCHAR(20) NOT NULL
        CONSTRAINT DF_DON_HANG_HinhThucNhan DEFAULT N'Giao hàng', ViTriTaiQuan NVARCHAR(50) NULL;
    ALTER TABLE dbo.DON_HANG DROP CONSTRAINT CK_DON_HANG_PhanCong, CK_DON_HANG_PhuongThuc;
    ALTER TABLE dbo.DON_HANG ALTER COLUMN TenNguoiNhan NVARCHAR(120) NULL;
    ALTER TABLE dbo.DON_HANG ALTER COLUMN SDTNguoiNhan NVARCHAR(20) NULL;
    ALTER TABLE dbo.DON_HANG ALTER COLUMN SoNhaViTriNhan NVARCHAR(120) NULL;
    ALTER TABLE dbo.DON_HANG ALTER COLUMN DuongNhan NVARCHAR(120) NULL;
    ALTER TABLE dbo.DON_HANG ALTER COLUMN PhuongXaNhan NVARCHAR(100) NULL;
    ALTER TABLE dbo.DON_HANG ALTER COLUMN TinhThanhPhoNhan NVARCHAR(100) NULL;
END;
GO
IF OBJECT_ID(N'dbo.CK_DON_HANG_HinhThucNhan', N'C') IS NULL
BEGIN
    ALTER TABLE dbo.DON_HANG ADD CONSTRAINT CK_DON_HANG_HinhThucNhan CHECK (
        (HinhThucNhan=N'Giao hàng' AND PhuongThucTT IN (N'COD',N'Trực tuyến') AND ViTriTaiQuan IS NULL
         AND TenNguoiNhan IS NOT NULL AND SDTNguoiNhan IS NOT NULL
         AND SoNhaViTriNhan IS NOT NULL AND DuongNhan IS NOT NULL AND PhuongXaNhan IS NOT NULL AND TinhThanhPhoNhan IS NOT NULL
         AND ((TrangThaiHienTai NOT IN (N'Đang giao',N'Hoàn tất') AND MaVanDon IS NULL) OR MaDonVi IS NOT NULL))
        OR
        (HinhThucNhan=N'Tại quán' AND PhuongThucTT=N'Tiền mặt' AND PhiGiaoHang=0
         AND TrangThaiHienTai<>N'Đang giao' AND MaDonVi IS NULL AND MaVanDon IS NULL
         AND SoNhaViTriNhan IS NULL AND DuongNhan IS NULL AND PhuongXaNhan IS NULL AND TinhThanhPhoNhan IS NULL)
    );
    ALTER TABLE dbo.LICH_SU_TRANG_THAI DROP CONSTRAINT CK_LICH_SU_TRANG_THAI_Buoc;
    ALTER TABLE dbo.LICH_SU_TRANG_THAI ADD CONSTRAINT CK_LICH_SU_TRANG_THAI_Buoc CHECK (
        (STTTrongDon=1 AND TrangThaiTruoc IS NULL AND TrangThaiSau=N'Chờ xác nhận')
        OR (STTTrongDon>1 AND TrangThaiTruoc IS NOT NULL AND (
            (TrangThaiTruoc=N'Chờ xác nhận' AND TrangThaiSau IN (N'Đã xác nhận',N'Đã hủy'))
            OR (TrangThaiTruoc=N'Đã xác nhận' AND TrangThaiSau IN (N'Đang chuẩn bị',N'Đã hủy'))
            OR (TrangThaiTruoc=N'Đang chuẩn bị' AND TrangThaiSau IN (N'Đang giao',N'Hoàn tất',N'Đã hủy'))
            OR (TrangThaiTruoc=N'Đang giao' AND TrangThaiSau IN (N'Hoàn tất',N'Đã hủy'))
        ))
    );
END;

IF COL_LENGTH(N'dbo.DON_HANG', N'YeuCauHoanTienLuc') IS NULL
    ALTER TABLE dbo.DON_HANG ADD YeuCauHoanTienLuc DATETIME2(0) NULL, LyDoYeuCauHoanTien NVARCHAR(250) NULL;

IF COL_LENGTH(N'dbo.PHIEN_BAN_SAN_PHAM', N'DaXoa') IS NULL
    ALTER TABLE dbo.PHIEN_BAN_SAN_PHAM ADD DaXoa BIT NOT NULL
        CONSTRAINT DF_PHIEN_BAN_SAN_PHAM_DaXoa DEFAULT (0);

IF COL_LENGTH(N'dbo.DANH_MUC', N'DaXoa') IS NULL
    ALTER TABLE dbo.DANH_MUC ADD DaXoa BIT NOT NULL
        CONSTRAINT DF_DANH_MUC_DaXoa DEFAULT (0);

IF COL_LENGTH(N'dbo.DON_HANG', N'TuChoiHoanTienLuc') IS NULL
    ALTER TABLE dbo.DON_HANG ADD TuChoiHoanTienLuc DATETIME2(0) NULL;

IF NOT EXISTS (SELECT 1 FROM dbo.NGUOI_DUNG WHERE MaNguoiDung=N'ND_KHACH_LE')
    INSERT dbo.NGUOI_DUNG(MaNguoiDung,Ho,TenGoi,SoDienThoai) VALUES(N'ND_KHACH_LE',N'Khách',N'lẻ',N'');
IF NOT EXISTS (SELECT 1 FROM dbo.KHACH_HANG WHERE MaNguoiDung=N'ND_KHACH_LE')
    INSERT dbo.KHACH_HANG(MaNguoiDung,NgayBatDau) VALUES(N'ND_KHACH_LE',CONVERT(date,DATEADD(HOUR,7,SYSUTCDATETIME())));

GO
CREATE OR ALTER TRIGGER dbo.trg_LSTT_HinhThucNhan
ON dbo.LICH_SU_TRANG_THAI
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (
        SELECT 1 FROM inserted AS i JOIN dbo.DON_HANG AS d ON d.MaDonHang=i.MaDonHang
        WHERE (d.HinhThucNhan=N'Tại quán' AND (i.TrangThaiTruoc=N'Đang giao' OR i.TrangThaiSau=N'Đang giao'))
           OR (d.HinhThucNhan=N'Giao hàng' AND i.TrangThaiTruoc=N'Đang chuẩn bị'
               AND i.TrangThaiSau=N'Hoàn tất')
    ) THROW 51604, N'Bước xử lý không phù hợp với hình thức nhận đơn.', 1;
END;
GO
CREATE OR ALTER PROCEDURE dbo.sp_DanhSachPhienBan
    @TuKhoa NVARCHAR(200) = NULL,
    @MaDanhMuc NVARCHAR(20) = NULL,
    @GiaTu DECIMAL(19,0) = NULL,
    @GiaDen DECIMAL(19,0) = NULL,
    @TrangThaiKhaDung NVARCHAR(20) = NULL,
    @SapXepTheo NVARCHAR(20) = N'Ten',
    @Chieu NVARCHAR(4) = N'ASC'
AS
BEGIN
    SET NOCOUNT ON;

    SET @TuKhoa = NULLIF(LTRIM(RTRIM(@TuKhoa)), N'');
    SET @MaDanhMuc = NULLIF(LTRIM(RTRIM(@MaDanhMuc)), N'');
    SET @TrangThaiKhaDung = NULLIF(LTRIM(RTRIM(@TrangThaiKhaDung)), N'');
    SET @SapXepTheo = COALESCE(NULLIF(UPPER(LTRIM(RTRIM(@SapXepTheo))), N''), N'TEN');
    SET @Chieu = COALESCE(NULLIF(UPPER(LTRIM(RTRIM(@Chieu))), N''), N'ASC');

    IF @GiaTu > @GiaDen
        THROW 55001, N'Giá từ không được lớn hơn giá đến.', 1;
    IF @SapXepTheo NOT IN (N'TEN', N'GIA', N'DANHMUC')
        THROW 55002, N'Sắp xếp theo phải là Ten, Gia hoặc DanhMuc.', 1;
    IF @Chieu NOT IN (N'ASC', N'DESC')
        THROW 55003, N'Chiều sắp xếp phải là ASC hoặc DESC.', 1;
    IF @TrangThaiKhaDung NOT IN (N'Đang bán', N'Tạm hết', N'Không khả dụng')
        THROW 55004, N'Trạng thái khả dụng không hợp lệ.', 1;
    IF @MaDanhMuc IS NOT NULL AND NOT EXISTS (
        SELECT 1 FROM dbo.DANH_MUC WHERE MaDanhMuc = @MaDanhMuc
    )
        THROW 55005, N'Danh mục không tồn tại.', 1;

    ;WITH DanhMucLoc AS (
        SELECT MaDanhMuc
        FROM dbo.DANH_MUC
        WHERE MaDanhMuc = @MaDanhMuc

        UNION ALL

        SELECT con.MaDanhMuc
        FROM dbo.DANH_MUC AS con
        JOIN DanhMucLoc AS cha ON con.MaDanhMucCha = cha.MaDanhMuc
    )
    SELECT pb.MaPhienBan, sp.MaSanPham, sp.TenSanPham, pb.TenPhienBan,
           dm.MaDanhMuc, dm.TenDanhMuc, pb.GiaBanHienTai, pb.TrangThaiKhaDung,
           pb.DungTichMl, pb.KhoiLuongG,
           CONVERT(NVARCHAR(20),
               CASE WHEN du.MaSanPham IS NOT NULL AND tp.MaSanPham IS NULL THEN N'Đồ uống'
                    WHEN tp.MaSanPham IS NOT NULL AND du.MaSanPham IS NULL THEN N'Topping'
               END) AS LoaiSanPham,
           CONVERT(BIT, 1) AS CoTheXoa
    FROM dbo.PHIEN_BAN_SAN_PHAM AS pb
    JOIN dbo.SAN_PHAM AS sp ON sp.MaSanPham = pb.MaSanPham
    JOIN dbo.DANH_MUC AS dm ON dm.MaDanhMuc = sp.MaDanhMuc
    LEFT JOIN dbo.DO_UONG_PHA_CHE AS du ON du.MaSanPham = sp.MaSanPham
    LEFT JOIN dbo.TOPPING AS tp ON tp.MaSanPham = sp.MaSanPham
    WHERE pb.DaXoa = 0
      AND (@MaDanhMuc IS NULL OR dm.MaDanhMuc IN (SELECT MaDanhMuc FROM DanhMucLoc))
      AND (@TuKhoa IS NULL OR CHARINDEX(@TuKhoa, sp.TenSanPham) > 0
                           OR CHARINDEX(@TuKhoa, pb.TenPhienBan) > 0)
      AND (@GiaTu IS NULL OR pb.GiaBanHienTai >= @GiaTu)
      AND (@GiaDen IS NULL OR pb.GiaBanHienTai <= @GiaDen)
      AND (@TrangThaiKhaDung IS NULL OR pb.TrangThaiKhaDung = @TrangThaiKhaDung)
    ORDER BY
        CASE WHEN @SapXepTheo = N'TEN' AND @Chieu = N'ASC' THEN sp.TenSanPham END ASC,
        CASE WHEN @SapXepTheo = N'TEN' AND @Chieu = N'DESC' THEN sp.TenSanPham END DESC,
        CASE WHEN @SapXepTheo = N'GIA' AND @Chieu = N'ASC' THEN pb.GiaBanHienTai END ASC,
        CASE WHEN @SapXepTheo = N'GIA' AND @Chieu = N'DESC' THEN pb.GiaBanHienTai END DESC,
        CASE WHEN @SapXepTheo = N'DANHMUC' AND @Chieu = N'ASC' THEN dm.TenDanhMuc END ASC,
        CASE WHEN @SapXepTheo = N'DANHMUC' AND @Chieu = N'DESC' THEN dm.TenDanhMuc END DESC,
        pb.MaPhienBan ASC
    OPTION (MAXRECURSION 0);
END;
GO
COMMIT TRANSACTION;
GO
