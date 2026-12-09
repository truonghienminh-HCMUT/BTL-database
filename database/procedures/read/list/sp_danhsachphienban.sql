SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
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

    -- Ràng buộc 1A ngăn chu trình trong cây danh mục.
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
           CONVERT(BIT, CASE WHEN EXISTS (
               SELECT 1 FROM dbo.CHI_TIET_DON_HANG AS ct WHERE ct.MaPhienBan = pb.MaPhienBan
           ) OR EXISTS (
               SELECT 1 FROM dbo.CHI_TIET_GIO_HANG AS ct WHERE ct.MaPhienBan = pb.MaPhienBan
           ) OR NOT EXISTS (
               SELECT 1 FROM dbo.PHIEN_BAN_SAN_PHAM AS khac
               WHERE khac.MaSanPham = pb.MaSanPham AND khac.MaPhienBan <> pb.MaPhienBan AND khac.DaXoa = 0
           ) THEN 0 ELSE 1 END) AS CoTheXoa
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
