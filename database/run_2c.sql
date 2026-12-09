-- Cài nhanh hàm tính trước đơn hàng của 2C lên CSDL đã dựng (không cần bật SQLCMD Mode).
-- Đồng thời gỡ hàm xếp hạng khách hàng cũ nếu còn tồn tại.
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

DROP FUNCTION IF EXISTS dbo.fn_XepHangKhachHang;
GO

CREATE OR ALTER FUNCTION dbo.fn_TinhTruocDonHang
(
    @MaKhachHang   NVARCHAR(MAX),
    @MaGioHang     NVARCHAR(MAX),
    @MaDiaChi      NVARCHAR(MAX),
    @PhuongThucTT  NVARCHAR(MAX),
    @ChuoiMaSuDung NVARCHAR(MAX) = NULL
)
RETURNS @KetQua TABLE
(
    MaLoi           INT           NOT NULL,
    ThongBaoLoi     NVARCHAR(200) NULL,
    MaGiamGia       NVARCHAR(20)  NULL,
    TongTienHang    DECIMAL(19,0) NOT NULL,
    SoTienGiamGia   DECIMAL(19,0) NOT NULL,
    TienMonSauGiam  DECIMAL(19,0) NOT NULL,
    PhiGiaoHang     DECIMAL(19,0) NOT NULL,
    TongTienPhaiTra DECIMAL(19,0) NOT NULL
)
AS
BEGIN
    -- 1. Kiểm tra tham số đầu vào (nhận NVARCHAR(MAX) để phát hiện mã quá dài trước khi bị cắt).
    SET @MaKhachHang = LTRIM(RTRIM(@MaKhachHang));
    IF NULLIF(@MaKhachHang, N'') IS NULL OR DATALENGTH(@MaKhachHang) > 40
    BEGIN
        INSERT INTO @KetQua VALUES (57000, N'LỖI: Mã khách hàng phải có từ 1 đến 20 ký tự.', NULL, 0, 0, 0, 0, 0);
        RETURN;
    END;

    SET @MaGioHang = LTRIM(RTRIM(@MaGioHang));
    IF NULLIF(@MaGioHang, N'') IS NULL OR DATALENGTH(@MaGioHang) > 40
    BEGIN
        INSERT INTO @KetQua VALUES (57000, N'LỖI: Mã giỏ hàng phải có từ 1 đến 20 ký tự.', NULL, 0, 0, 0, 0, 0);
        RETURN;
    END;

    SET @MaDiaChi = LTRIM(RTRIM(@MaDiaChi));
    IF NULLIF(@MaDiaChi, N'') IS NULL OR DATALENGTH(@MaDiaChi) > 40
    BEGIN
        INSERT INTO @KetQua VALUES (57000, N'LỖI: Mã địa chỉ phải có từ 1 đến 20 ký tự.', NULL, 0, 0, 0, 0, 0);
        RETURN;
    END;

    SET @PhuongThucTT = LTRIM(RTRIM(@PhuongThucTT));
    IF @PhuongThucTT IS NULL OR @PhuongThucTT NOT IN (N'COD', N'Trực tuyến')
    BEGIN
        INSERT INTO @KetQua VALUES (57000, N'LỖI: Phương thức thanh toán phải là COD hoặc Trực tuyến.', NULL, 0, 0, 0, 0, 0);
        RETURN;
    END;

    SET @ChuoiMaSuDung = NULLIF(LTRIM(RTRIM(@ChuoiMaSuDung)), N'');
    IF @ChuoiMaSuDung IS NOT NULL AND DATALENGTH(@ChuoiMaSuDung) > 64
    BEGIN
        INSERT INTO @KetQua VALUES (57000, N'LỖI: Mã giảm giá tối đa 32 ký tự.', NULL, 0, 0, 0, 0, 0);
        RETURN;
    END;

    IF NOT EXISTS (SELECT 1 FROM dbo.KHACH_HANG WHERE MaNguoiDung = @MaKhachHang)
    BEGIN
        INSERT INTO @KetQua VALUES (57005, N'LỖI: Khách hàng không tồn tại.', NULL, 0, 0, 0, 0, 0);
        RETURN;
    END;

    -- 2. Kiểm tra giỏ hàng đang hoạt động của đúng khách hàng.
    DECLARE @GioHoatDong NVARCHAR(20);
    SELECT @GioHoatDong = MaGioHang
    FROM dbo.GIO_HANG
    WHERE MaKhachHang = @MaKhachHang
      AND TrangThai = N'Đang hoạt động';

    IF @GioHoatDong IS NULL OR @GioHoatDong <> @MaGioHang
    BEGIN
        INSERT INTO @KetQua VALUES (57006, N'Giỏ hoặc báo giá đã thay đổi. Vui lòng tính lại.', NULL, 0, 0, 0, 0, 0);
        RETURN;
    END;

    -- Tra cứu trước thông tin mã giảm giá (nếu có) để kiểm tra phạm vi sản phẩm ngay trong vòng lặp cursor.
    DECLARE @MaGiamGia NVARCHAR(20) = NULL,
            @TrangThaiMa NVARCHAR(20) = NULL,
            @ThoiDiemBatDau DATETIME2(0) = NULL,
            @ThoiDiemKetThuc DATETIME2(0) = NULL,
            @LoaiGiam NVARCHAR(20) = NULL,
            @GiaTriGiam DECIMAL(19,2) = NULL,
            @MucGiamToiDa DECIMAL(19,0) = NULL,
            @GiaTriDonToiThieu DECIMAL(19,0) = NULL,
            @GioiHanLuotDung INT = NULL;

    IF @ChuoiMaSuDung IS NOT NULL
    BEGIN
        SELECT
            @MaGiamGia = MaDinhDanh,
            @TrangThaiMa = TrangThai,
            @ThoiDiemBatDau = ThoiDiemBatDau,
            @ThoiDiemKetThuc = ThoiDiemKetThuc,
            @LoaiGiam = LoaiGiam,
            @GiaTriGiam = GiaTriGiam,
            @MucGiamToiDa = MucGiamToiDa,
            @GiaTriDonToiThieu = GiaTriDonToiThieu,
            @GioiHanLuotDung = GioiHanLuotDung
        FROM dbo.MA_GIAM_GIA
        WHERE ChuoiMaSuDung = @ChuoiMaSuDung;
    END;

    -- 3. Dùng CURSOR duyệt từng dòng trong giỏ hàng:
    --    kiểm tra tình trạng bán, cộng tổng tiền hàng và kiểm tra phạm vi áp dụng mã giảm giá.
    DECLARE @TongTienHang DECIMAL(38,0) = 0,
            @SoDong INT = 0,
            @HopLePhamVi BIT = 1,
            @SoLuong INT,
            @GiaBanHienTai DECIMAL(19,0),
            @TrangThaiKhaDung NVARCHAR(20),
            @TrangThaiKinhDoanh NVARCHAR(20),
            @MaSanPham NVARCHAR(20);

    DECLARE gio_cursor CURSOR LOCAL FAST_FORWARD FOR
        SELECT
            ct.SoLuong,
            pb.GiaBanHienTai,
            pb.TrangThaiKhaDung,
            sp.TrangThaiKinhDoanh,
            sp.MaSanPham
        FROM dbo.CHI_TIET_GIO_HANG AS ct
        JOIN dbo.PHIEN_BAN_SAN_PHAM AS pb ON pb.MaPhienBan = ct.MaPhienBan
        JOIN dbo.SAN_PHAM AS sp ON sp.MaSanPham = pb.MaSanPham
        WHERE ct.MaGioHang = @MaGioHang
        ORDER BY ct.STTDong;

    OPEN gio_cursor;
    FETCH NEXT FROM gio_cursor INTO @SoLuong, @GiaBanHienTai, @TrangThaiKhaDung, @TrangThaiKinhDoanh, @MaSanPham;

    WHILE @@FETCH_STATUS = 0
    BEGIN
        IF @TrangThaiKhaDung <> N'Đang bán' OR @TrangThaiKinhDoanh <> N'Đang kinh doanh'
        BEGIN
            CLOSE gio_cursor;
            DEALLOCATE gio_cursor;
            INSERT INTO @KetQua VALUES (57006, N'Giỏ hoặc báo giá đã thay đổi. Vui lòng tính lại.', NULL, 0, 0, 0, 0, 0);
            RETURN;
        END;

        SET @SoDong += 1;
        SET @TongTienHang += CONVERT(DECIMAL(38,0), @GiaBanHienTai) * @SoLuong;

        IF @TongTienHang > 9007199254740991
        BEGIN
            CLOSE gio_cursor;
            DEALLOCATE gio_cursor;
            INSERT INTO @KetQua VALUES (57000, N'Tổng tiền vượt giới hạn.', NULL, 0, 0, 0, 0, 0);
            RETURN;
        END;

        IF @MaGiamGia IS NOT NULL AND @HopLePhamVi = 1
        BEGIN
            IF NOT EXISTS (
                SELECT 1
                FROM dbo.AP_DUNG_MA_GIAM_GIA
                WHERE MaDinhDanh = @MaGiamGia
                  AND MaSanPham = @MaSanPham
            )
                SET @HopLePhamVi = 0;
        END;

        FETCH NEXT FROM gio_cursor INTO @SoLuong, @GiaBanHienTai, @TrangThaiKhaDung, @TrangThaiKinhDoanh, @MaSanPham;
    END;

    CLOSE gio_cursor;
    DEALLOCATE gio_cursor;

    IF @SoDong = 0
    BEGIN
        INSERT INTO @KetQua VALUES (57006, N'Giỏ hoặc báo giá đã thay đổi. Vui lòng tính lại.', NULL, 0, 0, 0, 0, 0);
        RETURN;
    END;

    -- 4. Kiểm tra địa chỉ nhận hàng và khu vực giao (TP. Hồ Chí Minh).
    DECLARE @TinhThanhPho NVARCHAR(100);
    SELECT @TinhThanhPho = TinhThanhPho
    FROM dbo.DIA_CHI_NHAN_HANG
    WHERE MaDiaChi = @MaDiaChi
      AND MaKhachHang = @MaKhachHang;

    IF @TinhThanhPho IS NULL
    BEGIN
        INSERT INTO @KetQua VALUES (57005, N'Không tìm thấy dữ liệu.', NULL, 0, 0, 0, 0, 0);
        RETURN;
    END;

    IF LOWER(LTRIM(RTRIM(@TinhThanhPho))) <> N'tp. hồ chí minh'
    BEGIN
        INSERT INTO @KetQua VALUES (57011, N'Demo chỉ giao tại TP. Hồ Chí Minh.', NULL, 0, 0, 0, 0, 0);
        RETURN;
    END;

    -- 5. Kiểm tra điều kiện áp mã giảm giá (SC08–SC10) và tính số tiền giảm.
    DECLARE @SoTienGiamGia DECIMAL(19,0) = 0;

    IF @ChuoiMaSuDung IS NOT NULL
    BEGIN
        DECLARE @HienTai DATETIME2(0) = DATEADD(HOUR, 7, SYSUTCDATETIME());
        DECLARE @LuotDaDung BIGINT = 0;

        IF @MaGiamGia IS NOT NULL
        BEGIN
            SELECT @LuotDaDung = COUNT_BIG(*)
            FROM dbo.DON_HANG
            WHERE MaGiamGia = @MaGiamGia
              AND TrangThaiHienTai <> N'Đã hủy';
        END;

        IF @MaGiamGia IS NULL
           OR @TrangThaiMa <> N'Hoạt động'
           OR @HienTai < @ThoiDiemBatDau
           OR @HienTai >= @ThoiDiemKetThuc
           OR @TongTienHang < @GiaTriDonToiThieu
           OR @LuotDaDung >= @GioiHanLuotDung
           OR @HopLePhamVi = 0
        BEGIN
            INSERT INTO @KetQua VALUES (57001, N'Mã giảm giá không hợp lệ hoặc đã hết lượt.', NULL, 0, 0, 0, 0, 0);
            RETURN;
        END;

        IF @LoaiGiam = N'Số tiền'
        BEGIN
            IF @GiaTriGiam > @TongTienHang
                SET @SoTienGiamGia = CONVERT(DECIMAL(19,0), @TongTienHang);
            ELSE
                SET @SoTienGiamGia = CONVERT(DECIMAL(19,0), @GiaTriGiam);
        END
        ELSE
        BEGIN
            DECLARE @TienPhanTram DECIMAL(38,0) =
                CONVERT(DECIMAL(38,0), ROUND(CONVERT(DECIMAL(19,0), @TongTienHang) * @GiaTriGiam / 100, 0));
            IF @TienPhanTram > @MucGiamToiDa
                SET @SoTienGiamGia = @MucGiamToiDa;
            ELSE
                SET @SoTienGiamGia = CONVERT(DECIMAL(19,0), @TienPhanTram);

            IF @SoTienGiamGia > @TongTienHang
                SET @SoTienGiamGia = CONVERT(DECIMAL(19,0), @TongTienHang);
        END;
    END;

    -- 6. Tính tiền món sau giảm, kiểm tra điều kiện ứng COD và tổng tiền phải trả.
    DECLARE @PhiGiaoHang DECIMAL(19,0) = 15000,
            @TienMonSauGiam DECIMAL(19,0) = CONVERT(DECIMAL(19,0), @TongTienHang) - @SoTienGiamGia;

    IF @TienMonSauGiam = 0 AND @PhuongThucTT = N'COD'
    BEGIN
        INSERT INTO @KetQua VALUES (57012, N'Đơn không có tiền món cần ứng. Vui lòng chọn Trực tuyến.', NULL, 0, 0, 0, 0, 0);
        RETURN;
    END;

    DECLARE @TongTienPhaiTra DECIMAL(38,0) = CONVERT(DECIMAL(38,0), @TienMonSauGiam) + @PhiGiaoHang;
    IF @TongTienPhaiTra > 9007199254740991
    BEGIN
        INSERT INTO @KetQua VALUES (57000, N'Tổng tiền vượt giới hạn.', NULL, 0, 0, 0, 0, 0);
        RETURN;
    END;

    INSERT INTO @KetQua
    VALUES
    (
        0,
        NULL,
        @MaGiamGia,
        CONVERT(DECIMAL(19,0), @TongTienHang),
        @SoTienGiamGia,
        @TienMonSauGiam,
        @PhiGiaoHang,
        CONVERT(DECIMAL(19,0), @TongTienPhaiTra)
    );
    RETURN;
END;
GO
