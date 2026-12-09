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
    THROW 54001, N'Chạy test 2C ngoài transaction đang mở.', 1;
IF OBJECT_ID(N'dbo.fn_TinhTruocDonHang', N'TF') IS NULL
    THROW 54002, N'Chưa cài hàm dbo.fn_TinhTruocDonHang.', 1;
GO

BEGIN TRY
    BEGIN TRANSACTION;

    IF EXISTS (SELECT 1 FROM dbo.NGUOI_DUNG WHERE MaNguoiDung LIKE N'QA2C%')
       OR EXISTS (SELECT 1 FROM dbo.GIO_HANG WHERE MaGioHang LIKE N'QA2C%')
       OR EXISTS (SELECT 1 FROM dbo.MA_GIAM_GIA WHERE MaDinhDanh LIKE N'QA2C%')
        THROW 54003, N'Tiền tố QA2C đã tồn tại; test không ghi đè dữ liệu.', 1;

    IF NOT EXISTS (SELECT 1 FROM dbo.PHIEN_BAN_SAN_PHAM WHERE MaPhienBan = N'PB001')
       OR NOT EXISTS (SELECT 1 FROM dbo.PHIEN_BAN_SAN_PHAM WHERE MaPhienBan = N'PB014')
        THROW 54004, N'Test cần seed 1A có sẵn PB001 và PB014.', 1;

    DECLARE @Now DATETIME2(0) = DATEADD(HOUR, 7, SYSUTCDATETIME());

    -- Lấy sản phẩm và giá hiện tại của PB001 (đồ uống) và PB014 (topping) từ seed.
    DECLARE @SP1 NVARCHAR(20), @Gia1 DECIMAL(19,0),
            @SP2 NVARCHAR(20), @Gia2 DECIMAL(19,0);
    SELECT @SP1 = MaSanPham, @Gia1 = GiaBanHienTai FROM dbo.PHIEN_BAN_SAN_PHAM WHERE MaPhienBan = N'PB001';
    SELECT @SP2 = MaSanPham, @Gia2 = GiaBanHienTai FROM dbo.PHIEN_BAN_SAN_PHAM WHERE MaPhienBan = N'PB014';

    -- Tạo một phiên bản tạm hết để kiểm tra ca giỏ có món không thể đặt.
    INSERT INTO dbo.PHIEN_BAN_SAN_PHAM (MaPhienBan, TenPhienBan, GiaBanHienTai, TrangThaiKhaDung, DungTichMl, KhoiLuongG, MaSanPham)
    VALUES (N'QA2C_PB_HET', N'QA2C Tạm hết', 30000, N'Tạm hết', 350, NULL, @SP1);

    -- Tạo khách hàng và địa chỉ test.
    INSERT INTO dbo.NGUOI_DUNG (MaNguoiDung, Ho, TenGoi, SoDienThoai)
    VALUES
        (N'QA2C_KH1', N'Test', N'Khách 1', N'0900000201'),
        (N'QA2C_KH2', N'Test', N'Khách 2', N'0900000202'),
        (N'QA2C_KH3', N'Test', N'Khách 3', N'0900000203');

    INSERT INTO dbo.KHACH_HANG (MaNguoiDung, NgayBatDau)
    VALUES
        (N'QA2C_KH1', '2026-01-01'),
        (N'QA2C_KH2', '2026-01-01'),
        (N'QA2C_KH3', '2026-01-01');

    INSERT INTO dbo.DIA_CHI_NHAN_HANG (
        MaDiaChi, TenNguoiNhan, SDTNhanHang, NhanDiaChi,
        SoNhaViTri, Duong, PhuongXa, TinhThanhPho, MaKhachHang
    )
    VALUES
        (N'QA2C_DC_HCM', N'Khách 1', N'0900000201', N'Nhà', N'1', N'Lê Lợi', N'Bến Nghé', N'  tp. Hồ Chí Minh ', N'QA2C_KH1'),
        (N'QA2C_DC_HN',  N'Khách 1', N'0900000201', N'Tỉnh', N'2', N'Hoàng Diệu', N'Ba Đình', N'Hà Nội', N'QA2C_KH1'),
        (N'QA2C_DC_KH2', N'Khách 2', N'0900000202', N'Nhà', N'3', N'Nguyễn Huệ', N'Bến Nghé', N'TP. Hồ Chí Minh', N'QA2C_KH2'),
        (N'QA2C_DC_KH3', N'Khách 3', N'0900000203', N'Nhà', N'4', N'Đồng Khởi', N'Bến Nghé', N'TP. Hồ Chí Minh', N'QA2C_KH3');

    -- Giỏ 1 (KH1): 2 x PB001 + 2 x PB014 (đang hoạt động, hợp lệ).
    -- Giỏ 1 cũ (KH1): đã bỏ.
    -- Giỏ 2 (KH2): giỏ trống đang hoạt động.
    -- Giỏ 3 (KH3): có món tạm hết đang hoạt động.
    INSERT INTO dbo.GIO_HANG (MaGioHang, ThoiDiemTao, ThoiDiemCapNhat, TrangThai, MaKhachHang)
    VALUES
        (N'QA2C_GH1',     @Now, @Now, N'Đang hoạt động', N'QA2C_KH1'),
        (N'QA2C_GH1_OLD', @Now, @Now, N'Đã bỏ',          N'QA2C_KH1'),
        (N'QA2C_GH2',     @Now, @Now, N'Đang hoạt động', N'QA2C_KH2'),
        (N'QA2C_GH3',     @Now, @Now, N'Đang hoạt động', N'QA2C_KH3'),
        (N'QA2C_GH_USED', @Now, @Now, N'Đã chuyển thành đơn', N'QA2C_KH2');

    INSERT INTO dbo.CHI_TIET_GIO_HANG (MaGioHang, STTDong, SoLuong, MaPhienBan, STTDongMuaKem)
    VALUES
        (N'QA2C_GH1', 1, 2, N'PB001', NULL),
        (N'QA2C_GH1', 2, 2, N'PB014', 1),
        (N'QA2C_GH3', 1, 1, N'QA2C_PB_HET', NULL);

    DECLARE @TongGH1 DECIMAL(19,0) = 2 * @Gia1 + 2 * @Gia2;

    -- Tạo các mã giảm giá kiểm thử đầy đủ điều kiện SC08–SC10.
    INSERT INTO dbo.MA_GIAM_GIA (
        MaDinhDanh, ChuoiMaSuDung, TenChuongTrinh, ThoiDiemBatDau, ThoiDiemKetThuc,
        TrangThai, LoaiGiam, GiaTriGiam, MucGiamToiDa, GiaTriDonToiThieu, GioiHanLuotDung
    )
    VALUES
        (N'QA2C_MG_PCT',   N'QA2C_PCT10',   N'Giảm 10% tối đa 50k', DATEADD(DAY, -1, @Now), DATEADD(DAY, 1, @Now), N'Hoạt động',       N'Phần trăm', 10.00, 50000, 0, 5),
        (N'QA2C_MG_CAP',   N'QA2C_CAP5K',   N'Giảm 50% tối đa 5k',  DATEADD(DAY, -1, @Now), DATEADD(DAY, 1, @Now), N'Hoạt động',       N'Phần trăm', 50.00,  5000, 0, 5),
        (N'QA2C_MG_AMT',   N'QA2C_AMT12K',  N'Giảm 12k',            DATEADD(DAY, -1, @Now), DATEADD(DAY, 1, @Now), N'Hoạt động',       N'Số tiền',   12000,  NULL, 0, 5),
        (N'QA2C_MG_FULL',  N'QA2C_FULL',    N'Giảm 100% tiền món',  DATEADD(DAY, -1, @Now), DATEADD(DAY, 1, @Now), N'Hoạt động',       N'Số tiền',   @TongGH1 + 50000, NULL, 0, 5),
        (N'QA2C_MG_OFF',   N'QA2C_OFF',     N'Ngừng hoạt động',     DATEADD(DAY, -1, @Now), DATEADD(DAY, 1, @Now), N'Ngừng hoạt động', N'Số tiền',   10000,  NULL, 0, 5),
        (N'QA2C_MG_EXP',   N'QA2C_EXP',     N'Hết hạn',             DATEADD(DAY, -5, @Now), DATEADD(DAY, -1, @Now),N'Hoạt động',       N'Số tiền',   10000,  NULL, 0, 5),
        (N'QA2C_MG_MIN',   N'QA2C_MIN',     N'Đơn tối thiểu cao',   DATEADD(DAY, -1, @Now), DATEADD(DAY, 1, @Now), N'Hoạt động',       N'Số tiền',   10000,  NULL, @TongGH1 + 1, 5),
        (N'QA2C_MG_SCOPE', N'QA2C_SCOPE',   N'Thiếu SP topping',    DATEADD(DAY, -1, @Now), DATEADD(DAY, 1, @Now), N'Hoạt động',       N'Số tiền',   10000,  NULL, 0, 5),
        (N'QA2C_MG_LIMIT', N'QA2C_LIMIT',   N'Hết lượt dùng',       DATEADD(DAY, -1, @Now), DATEADD(DAY, 1, @Now), N'Hoạt động',       N'Số tiền',   10000,  NULL, 0, 1);

    -- Gán phạm vi sản phẩm cho các mã.
    INSERT INTO dbo.AP_DUNG_MA_GIAM_GIA (MaDinhDanh, MaSanPham)
    VALUES
        (N'QA2C_MG_PCT',   @SP1), (N'QA2C_MG_PCT',   @SP2),
        (N'QA2C_MG_CAP',   @SP1), (N'QA2C_MG_CAP',   @SP2),
        (N'QA2C_MG_AMT',   @SP1), (N'QA2C_MG_AMT',   @SP2),
        (N'QA2C_MG_FULL',  @SP1), (N'QA2C_MG_FULL',  @SP2),
        (N'QA2C_MG_OFF',   @SP1), (N'QA2C_MG_OFF',   @SP2),
        (N'QA2C_MG_EXP',   @SP1), (N'QA2C_MG_EXP',   @SP2),
        (N'QA2C_MG_MIN',   @SP1), (N'QA2C_MG_MIN',   @SP2),
        (N'QA2C_MG_SCOPE', @SP1), -- cố tình thiếu @SP2
        (N'QA2C_MG_LIMIT', @SP1), (N'QA2C_MG_LIMIT', @SP2);

    -- Dùng hết 1 lượt của QA2C_MG_LIMIT bằng một đơn hợp lệ chưa hủy.
    INSERT INTO dbo.DON_HANG (
        MaDonHang, ThoiDiemDat, TrangThaiHienTai, PhuongThucTT, PhiGiaoHang,
        TenNguoiNhan, SDTNguoiNhan, SoNhaViTriNhan, DuongNhan, PhuongXaNhan, TinhThanhPhoNhan,
        MaKhachHang, MaGioHang, MaGiamGia
    )
    VALUES (
        N'QA2C_DH_USED', @Now, N'Chờ xác nhận', N'COD', 15000,
        N'Khách 2', N'0900000202', N'3', N'Nguyễn Huệ', N'Bến Nghé', N'TP. Hồ Chí Minh',
        N'QA2C_KH2', N'QA2C_GH_USED', N'QA2C_MG_LIMIT'
    );
    INSERT INTO dbo.CHI_TIET_DON_HANG (MaDonHang, STTDong, SoLuong, DonGiaLucDat, MaPhienBan)
    VALUES (N'QA2C_DH_USED', 1, 1, @Gia1, N'PB001');
    UPDATE dbo.DON_HANG SET SoTienGiamGia = 10000 WHERE MaDonHang = N'QA2C_DH_USED';

    DECLARE @GiamPct10 DECIMAL(19,0) = CONVERT(DECIMAL(19,0), ROUND(CONVERT(DECIMAL(19,0), @TongGH1) * 10.00 / 100, 0));

    DECLARE @KQ TABLE (
        Ca INT PRIMARY KEY,
        MoTa NVARCHAR(160),
        MongDoiMaLoi INT,
        ThucTeMaLoi INT,
        MongDoiGiam DECIMAL(19,0),
        ThucTeGiam DECIMAL(19,0),
        MongDoiPhaiTra DECIMAL(19,0),
        ThucTePhaiTra DECIMAL(19,0)
    );

    -- Nhóm 1: Kiểm tra tham số đầu vào (57000 / 57005).
    INSERT INTO @KQ
    SELECT 1, N'Ca 1a: MaKhachHang NULL', 57000, MaLoi, 0, SoTienGiamGia, 0, TongTienPhaiTra
    FROM dbo.fn_TinhTruocDonHang(NULL, N'QA2C_GH1', N'QA2C_DC_HCM', N'COD', NULL)
    UNION ALL
    SELECT 2, N'Ca 1b: MaGioHang quá 20 ký tự', 57000, MaLoi, 0, SoTienGiamGia, 0, TongTienPhaiTra
    FROM dbo.fn_TinhTruocDonHang(N'QA2C_KH1', REPLICATE(N'G', 21), N'QA2C_DC_HCM', N'COD', NULL)
    UNION ALL
    SELECT 3, N'Ca 1c: PhuongThucTT không hợp lệ', 57000, MaLoi, 0, SoTienGiamGia, 0, TongTienPhaiTra
    FROM dbo.fn_TinhTruocDonHang(N'QA2C_KH1', N'QA2C_GH1', N'QA2C_DC_HCM', N'Tiền mặt', NULL)
    UNION ALL
    SELECT 4, N'Ca 1d: ChuoiMaSuDung quá 32 ký tự', 57000, MaLoi, 0, SoTienGiamGia, 0, TongTienPhaiTra
    FROM dbo.fn_TinhTruocDonHang(N'QA2C_KH1', N'QA2C_GH1', N'QA2C_DC_HCM', N'COD', REPLICATE(N'M', 33))
    UNION ALL
    SELECT 5, N'Ca 1e: Khách hàng không tồn tại', 57005, MaLoi, 0, SoTienGiamGia, 0, TongTienPhaiTra
    FROM dbo.fn_TinhTruocDonHang(N'QA2C_NO_USER', N'QA2C_GH1', N'QA2C_DC_HCM', N'COD', NULL)

    -- Nhóm 2: Kiểm tra giỏ hàng (57006).
    UNION ALL
    SELECT 6, N'Ca 2a: Giỏ không phải giỏ đang hoạt động', 57006, MaLoi, 0, SoTienGiamGia, 0, TongTienPhaiTra
    FROM dbo.fn_TinhTruocDonHang(N'QA2C_KH1', N'QA2C_GH1_OLD', N'QA2C_DC_HCM', N'COD', NULL)
    UNION ALL
    SELECT 7, N'Ca 2b: Giỏ hàng trống', 57006, MaLoi, 0, SoTienGiamGia, 0, TongTienPhaiTra
    FROM dbo.fn_TinhTruocDonHang(N'QA2C_KH2', N'QA2C_GH2', N'QA2C_DC_KH2', N'COD', NULL)
    UNION ALL
    SELECT 8, N'Ca 2c: Giỏ có phiên bản Tạm hết', 57006, MaLoi, 0, SoTienGiamGia, 0, TongTienPhaiTra
    FROM dbo.fn_TinhTruocDonHang(N'QA2C_KH3', N'QA2C_GH3', N'QA2C_DC_KH3', N'COD', NULL)

    -- Nhóm 3: Kiểm tra địa chỉ (57005 / 57011).
    UNION ALL
    SELECT 9, N'Ca 3a: Địa chỉ không thuộc khách hàng', 57005, MaLoi, 0, SoTienGiamGia, 0, TongTienPhaiTra
    FROM dbo.fn_TinhTruocDonHang(N'QA2C_KH1', N'QA2C_GH1', N'QA2C_DC_KH2', N'COD', NULL)
    UNION ALL
    SELECT 10, N'Ca 3b: Địa chỉ ngoài TP. Hồ Chí Minh', 57011, MaLoi, 0, SoTienGiamGia, 0, TongTienPhaiTra
    FROM dbo.fn_TinhTruocDonHang(N'QA2C_KH1', N'QA2C_GH1', N'QA2C_DC_HN', N'COD', NULL)

    -- Nhóm 4: Tính tiền hợp lệ (không mã, giảm số tiền, giảm phần trăm, chạm trần, cắt khoảng trắng).
    UNION ALL
    SELECT 11, N'Ca 4a: Không áp mã giảm giá (có khoảng trắng đầu/cuối)', 0, MaLoi, 0, SoTienGiamGia, @TongGH1 + 15000, TongTienPhaiTra
    FROM dbo.fn_TinhTruocDonHang(N'  QA2C_KH1  ', N' QA2C_GH1 ', N' QA2C_DC_HCM ', N' COD ', N'   ')
    UNION ALL
    SELECT 12, N'Ca 4b: Áp mã giảm 12.000đ (Số tiền)', 0, MaLoi, 12000, SoTienGiamGia, @TongGH1 - 12000 + 15000, TongTienPhaiTra
    FROM dbo.fn_TinhTruocDonHang(N'QA2C_KH1', N'QA2C_GH1', N'QA2C_DC_HCM', N'COD', N'QA2C_AMT12K')
    UNION ALL
    SELECT 13, N'Ca 4c: Áp mã giảm 10% chưa chạm trần', 0, MaLoi, @GiamPct10, SoTienGiamGia, @TongGH1 - @GiamPct10 + 15000, TongTienPhaiTra
    FROM dbo.fn_TinhTruocDonHang(N'QA2C_KH1', N'QA2C_GH1', N'QA2C_DC_HCM', N'COD', N'QA2C_PCT10')
    UNION ALL
    SELECT 14, N'Ca 4d: Áp mã giảm 50% chạm trần MucGiamToiDa 5.000đ', 0, MaLoi, 5000, SoTienGiamGia, @TongGH1 - 5000 + 15000, TongTienPhaiTra
    FROM dbo.fn_TinhTruocDonHang(N'QA2C_KH1', N'QA2C_GH1', N'QA2C_DC_HCM', N'COD', N'QA2C_CAP5K')
    UNION ALL
    SELECT 15, N'Ca 4e: Giảm hết tiền món + Trực tuyến vẫn hợp lệ (chỉ còn phí ship 15k)', 0, MaLoi, @TongGH1, SoTienGiamGia, 15000, TongTienPhaiTra
    FROM dbo.fn_TinhTruocDonHang(N'QA2C_KH1', N'QA2C_GH1', N'QA2C_DC_HCM', N'Trực tuyến', N'QA2C_FULL')

    -- Nhóm 5: Từ chối COD khi tiền món sau giảm = 0 (57012).
    UNION ALL
    SELECT 16, N'Ca 5: Giảm hết tiền món + COD bị từ chối (57012)', 57012, MaLoi, 0, SoTienGiamGia, 0, TongTienPhaiTra
    FROM dbo.fn_TinhTruocDonHang(N'QA2C_KH1', N'QA2C_GH1', N'QA2C_DC_HCM', N'COD', N'QA2C_FULL')

    -- Nhóm 6: Từ chối mã giảm giá không hợp lệ (57001).
    UNION ALL
    SELECT 17, N'Ca 6a: Mã giảm giá không tồn tại', 57001, MaLoi, 0, SoTienGiamGia, 0, TongTienPhaiTra
    FROM dbo.fn_TinhTruocDonHang(N'QA2C_KH1', N'QA2C_GH1', N'QA2C_DC_HCM', N'COD', N'QA2C_KHONG_CO')
    UNION ALL
    SELECT 18, N'Ca 6b: Mã giảm giá ngừng hoạt động', 57001, MaLoi, 0, SoTienGiamGia, 0, TongTienPhaiTra
    FROM dbo.fn_TinhTruocDonHang(N'QA2C_KH1', N'QA2C_GH1', N'QA2C_DC_HCM', N'COD', N'QA2C_OFF')
    UNION ALL
    SELECT 19, N'Ca 6c: Mã giảm giá hết hạn', 57001, MaLoi, 0, SoTienGiamGia, 0, TongTienPhaiTra
    FROM dbo.fn_TinhTruocDonHang(N'QA2C_KH1', N'QA2C_GH1', N'QA2C_DC_HCM', N'COD', N'QA2C_EXP')
    UNION ALL
    SELECT 20, N'Ca 6d: Chưa đạt giá trị đơn tối thiểu', 57001, MaLoi, 0, SoTienGiamGia, 0, TongTienPhaiTra
    FROM dbo.fn_TinhTruocDonHang(N'QA2C_KH1', N'QA2C_GH1', N'QA2C_DC_HCM', N'COD', N'QA2C_MIN')
    UNION ALL
    SELECT 21, N'Ca 6e: Giỏ có sản phẩm ngoài phạm vi áp mã', 57001, MaLoi, 0, SoTienGiamGia, 0, TongTienPhaiTra
    FROM dbo.fn_TinhTruocDonHang(N'QA2C_KH1', N'QA2C_GH1', N'QA2C_DC_HCM', N'COD', N'QA2C_SCOPE')
    UNION ALL
    SELECT 22, N'Ca 6f: Mã giảm giá đã hết lượt sử dụng', 57001, MaLoi, 0, SoTienGiamGia, 0, TongTienPhaiTra
    FROM dbo.fn_TinhTruocDonHang(N'QA2C_KH1', N'QA2C_GH1', N'QA2C_DC_HCM', N'COD', N'QA2C_LIMIT');

    SELECT
        Ca,
        MoTa,
        MongDoiMaLoi,
        ThucTeMaLoi,
        MongDoiGiam,
        ThucTeGiam,
        MongDoiPhaiTra,
        ThucTePhaiTra,
        CASE
            WHEN ThucTeMaLoi = MongDoiMaLoi
             AND ThucTeGiam = MongDoiGiam
             AND ThucTePhaiTra = MongDoiPhaiTra
            THEN N'PASS'
            ELSE N'FAIL'
        END AS KetQua
    FROM @KQ
    ORDER BY Ca;

    IF EXISTS (
        SELECT 1
        FROM @KQ
        WHERE ThucTeMaLoi <> MongDoiMaLoi
           OR ThucTeGiam <> MongDoiGiam
           OR ThucTePhaiTra <> MongDoiPhaiTra
    )
        THROW 54005, N'FAIL 2C: Có ca kiểm thử fn_TinhTruocDonHang không khớp kết quả mong đợi.', 1;

    -- Kiểm tra thêm MaGiamGia trả về đúng MaDinhDanh khi áp mã hợp lệ.
    IF NOT EXISTS (
        SELECT 1
        FROM dbo.fn_TinhTruocDonHang(N'QA2C_KH1', N'QA2C_GH1', N'QA2C_DC_HCM', N'COD', N'QA2C_AMT12K')
        WHERE MaLoi = 0 AND MaGiamGia = N'QA2C_MG_AMT' AND TienMonSauGiam = @TongGH1 - 12000 AND PhiGiaoHang = 15000
    )
        THROW 54006, N'FAIL 2C: MaGiamGia hoặc TienMonSauGiam không đúng khi áp mã hợp lệ.', 1;

    ROLLBACK TRANSACTION;

    IF EXISTS (SELECT 1 FROM dbo.NGUOI_DUNG WHERE MaNguoiDung LIKE N'QA2C%')
        THROW 54007, N'FAIL 2C: Dữ liệu test chưa được hoàn tác sau ROLLBACK.', 1;

    PRINT N'PASS 2C: Đạt toàn bộ 22 ca kiểm thử cho dbo.fn_TinhTruocDonHang; đã ROLLBACK sạch dữ liệu.';
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0
        ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO
