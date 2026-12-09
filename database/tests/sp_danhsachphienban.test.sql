-- Kiểm thử trên CSDL vừa nạp seed BTL2. Chỉ đọc dữ liệu nguồn.
SET NOCOUNT ON;

CREATE TABLE #DanhSach3A (
    ViTri INT IDENTITY(1,1) PRIMARY KEY,
    MaPhienBan NVARCHAR(20), MaSanPham NVARCHAR(20), TenSanPham NVARCHAR(120),
    TenPhienBan NVARCHAR(80), MaDanhMuc NVARCHAR(20), TenDanhMuc NVARCHAR(120),
    GiaBanHienTai DECIMAL(19,0), TrangThaiKhaDung NVARCHAR(20),
    DungTichMl DECIMAL(9,2), KhoiLuongG DECIMAL(9,2), LoaiSanPham NVARCHAR(20), CoTheXoa BIT
);

INSERT #DanhSach3A EXEC dbo.sp_DanhSachPhienBan @SapXepTheo = NULL, @Chieu = N' ';
IF (SELECT COUNT(*) FROM #DanhSach3A) <> (SELECT COUNT(*) FROM dbo.PHIEN_BAN_SAN_PHAM)
    THROW 55901, N'DS01: Mặc định phải trả đủ phiên bản.', 1;
IF EXISTS (
    SELECT 1 FROM #DanhSach3A ds
    WHERE ds.CoTheXoa IS NULL OR ds.CoTheXoa <> CASE WHEN EXISTS (
        SELECT 1 FROM dbo.CHI_TIET_DON_HANG ct WHERE ct.MaPhienBan = ds.MaPhienBan
    ) OR EXISTS (
        SELECT 1 FROM dbo.CHI_TIET_GIO_HANG ct WHERE ct.MaPhienBan = ds.MaPhienBan
    ) OR NOT EXISTS (
        SELECT 1 FROM dbo.PHIEN_BAN_SAN_PHAM pb
        WHERE pb.MaSanPham=ds.MaSanPham AND pb.MaPhienBan<>ds.MaPhienBan AND pb.DaXoa=0
    ) THEN 0 ELSE 1 END
)
    THROW 55902, N'DS02: CoTheXoa phải phản ánh tham chiếu đơn, giỏ và phiên bản còn lại.', 1;
IF NOT EXISTS (SELECT 1 FROM #DanhSach3A WHERE MaPhienBan = N'PB001' AND LoaiSanPham = N'Đồ uống')
   OR NOT EXISTS (SELECT 1 FROM #DanhSach3A WHERE MaPhienBan = N'PB014' AND LoaiSanPham = N'Topping')
    THROW 55903, N'DS03: Phân loại sản phẩm sai.', 1;

TRUNCATE TABLE #DanhSach3A;
INSERT #DanhSach3A EXEC dbo.sp_DanhSachPhienBan @MaDanhMuc = N'DM001', @SapXepTheo = N'Gia', @Chieu = N'desc';
IF (SELECT COUNT(*) FROM #DanhSach3A) <> 9
   OR NOT EXISTS (SELECT 1 FROM #DanhSach3A WHERE MaDanhMuc = N'DM001')
   OR NOT EXISTS (SELECT 1 FROM #DanhSach3A WHERE MaDanhMuc = N'DM002')
   OR NOT EXISTS (SELECT 1 FROM #DanhSach3A WHERE MaDanhMuc = N'DM003')
    THROW 55904, N'DS04: Lọc cha phải trả cả danh mục cha và con.', 1;
IF EXISTS (
    SELECT 1
    FROM #DanhSach3A a
    JOIN #DanhSach3A b ON b.ViTri = a.ViTri + 1
    WHERE a.GiaBanHienTai < b.GiaBanHienTai
       OR (a.GiaBanHienTai = b.GiaBanHienTai AND a.MaPhienBan > b.MaPhienBan)
)
    THROW 55905, N'DS05: Sắp xếp theo giá giảm và mã phiên bản tăng khi bằng giá.', 1;

TRUNCATE TABLE #DanhSach3A;
INSERT #DanhSach3A EXEC dbo.sp_DanhSachPhienBan @TuKhoa = N' Latte ';
IF (SELECT COUNT(*) FROM #DanhSach3A WHERE MaSanPham = N'SP003') <> 2
   OR (SELECT COUNT(*) FROM #DanhSach3A) <> 2
    THROW 55906, N'DS06: Tìm theo tên sản phẩm phải trả hai phiên bản Latte.', 1;

TRUNCATE TABLE #DanhSach3A;
INSERT #DanhSach3A EXEC dbo.sp_DanhSachPhienBan
    @TuKhoa = N'Size L', @GiaTu = 54000, @GiaDen = 54000, @TrangThaiKhaDung = N'Tạm hết';
IF (SELECT COUNT(*) FROM #DanhSach3A) <> 1
   OR NOT EXISTS (SELECT 1 FROM #DanhSach3A WHERE MaPhienBan = N'PB019')
    THROW 55907, N'DS07: Tìm tên phiên bản, giá bao gồm hai đầu và trạng thái phải cùng có hiệu lực.', 1;

TRUNCATE TABLE #DanhSach3A;
INSERT #DanhSach3A EXEC dbo.sp_DanhSachPhienBan @TuKhoa = N'%';
IF EXISTS (SELECT 1 FROM #DanhSach3A)
    THROW 55908, N'DS08: Từ khóa đặc biệt phải được tìm theo nghĩa đen.', 1;

DECLARE @ExpectedError INT = 55001;
WHILE @ExpectedError <= 55005
BEGIN
    BEGIN TRY
        IF @ExpectedError = 55001 EXEC dbo.sp_DanhSachPhienBan @GiaTu = 2, @GiaDen = 1;
        IF @ExpectedError = 55002 EXEC dbo.sp_DanhSachPhienBan @SapXepTheo = N'Khac';
        IF @ExpectedError = 55003 EXEC dbo.sp_DanhSachPhienBan @Chieu = N'UP';
        IF @ExpectedError = 55004 EXEC dbo.sp_DanhSachPhienBan @TrangThaiKhaDung = N'Sai';
        IF @ExpectedError = 55005 EXEC dbo.sp_DanhSachPhienBan @MaDanhMuc = N'QA3A-KhongCo';
        THROW 55909, N'DS09: SP không trả lỗi nghiệp vụ mong đợi.', 1;
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER() <> @ExpectedError THROW;
    END CATCH;
    SET @ExpectedError += 1;
END;

BEGIN TRANSACTION;
BEGIN TRY
    EXEC dbo.sp_XoaPhienBan N'PB001', @XoaMem=1;
    TRUNCATE TABLE #DanhSach3A;
    INSERT #DanhSach3A EXEC dbo.sp_DanhSachPhienBan;
    IF EXISTS (SELECT 1 FROM #DanhSach3A WHERE MaPhienBan=N'PB001')
        THROW 55910, N'DS10: Phiên bản xóa mềm không được xuất hiện trong danh sách.', 1;
    ROLLBACK;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT>0 ROLLBACK;
    THROW;
END CATCH;

DROP TABLE #DanhSach3A;
PRINT N'PASS 3A: SP danh sách phiên bản (DS01–DS10).';
GO
