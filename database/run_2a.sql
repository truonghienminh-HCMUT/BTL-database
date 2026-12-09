SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO
CREATE OR ALTER PROCEDURE dbo.sp_ThemPhienBan
    @MaPhienBan nvarchar(max),
    @MaSanPham nvarchar(max),
    @TenPhienBan nvarchar(max),
    @GiaBanHienTai decimal(19,0),
    @TrangThaiKhaDung nvarchar(max),
    @DungTichMl decimal(9,2) = NULL,
    @KhoiLuongG decimal(9,2) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET ANSI_WARNINGS ON;
    SET ANSI_PADDING ON;
    SET ARITHABORT ON;
    SET CONCAT_NULL_YIELDS_NULL ON;
    SET NUMERIC_ROUNDABORT OFF;
    -- Giữ giao dịch ngoài của bên gọi nếu SQL Server còn cho phép rollback về savepoint.
    DECLARE @Ngoai int = @@TRANCOUNT, @SanPhamCu nvarchar(20);
    BEGIN TRY
        IF @Ngoai = 0 BEGIN TRANSACTION;
        ELSE SAVE TRANSACTION CRUD2A;
        SET @MaPhienBan = LTRIM(RTRIM(@MaPhienBan));
        IF NULLIF(@MaPhienBan,N'') IS NULL OR DATALENGTH(@MaPhienBan)>40
            THROW 52001, N'Mã phiên bản phải có từ 1 đến 20 ký tự.', 1;
        SELECT @SanPhamCu = MaSanPham FROM dbo.PHIEN_BAN_SAN_PHAM WITH (UPDLOCK,HOLDLOCK)
        WHERE MaPhienBan = @MaPhienBan;
        IF @SanPhamCu IS NOT NULL
            THROW 52002, N'Mã phiên bản đã tồn tại.', 1;
        DECLARE @KinhDoanh nvarchar(20), @DoUong bit = 0, @Topping bit = 0;
        SET @MaSanPham = LTRIM(RTRIM(@MaSanPham));
        SET @TenPhienBan = LTRIM(RTRIM(@TenPhienBan));
        SELECT @KinhDoanh = TrangThaiKinhDoanh FROM dbo.SAN_PHAM WITH (HOLDLOCK)
        WHERE MaSanPham = @MaSanPham;
        IF @KinhDoanh IS NULL
            THROW 52004, N'Mã sản phẩm không tồn tại.', 1;
        IF @KinhDoanh = N'Ngừng kinh doanh'
            THROW 52005, N'Sản phẩm đã ngừng kinh doanh, không thể thêm phiên bản.', 1;
        IF NULLIF(@TenPhienBan,N'') IS NULL OR DATALENGTH(@TenPhienBan)>160
            THROW 52006, N'Tên phiên bản phải có từ 1 đến 80 ký tự.', 1;
        IF EXISTS (SELECT 1 FROM dbo.PHIEN_BAN_SAN_PHAM WITH (UPDLOCK,HOLDLOCK)
                   WHERE MaSanPham=@MaSanPham AND TenPhienBan=@TenPhienBan AND MaPhienBan<>@MaPhienBan)
            THROW 52007, N'Tên phiên bản đã tồn tại trong sản phẩm này.', 1;
        IF @GiaBanHienTai IS NULL OR @GiaBanHienTai<=0
            THROW 52008, N'Giá bán phải lớn hơn 0 đồng.', 1;
        SELECT @DoUong=1 FROM dbo.DO_UONG_PHA_CHE WITH (HOLDLOCK) WHERE MaSanPham=@MaSanPham;
        SELECT @Topping=1 FROM dbo.TOPPING WITH (HOLDLOCK) WHERE MaSanPham=@MaSanPham;
        IF @DoUong=@Topping
            THROW 52009, N'Sản phẩm phải thuộc đúng một loại đồ uống hoặc topping.', 1;
        IF @DoUong=1 AND (@DungTichMl IS NULL OR @DungTichMl<=0 OR @KhoiLuongG IS NOT NULL)
            THROW 52010, N'Đồ uống cần dung tích dương và phải để trống khối lượng.', 1;
        IF @Topping=1 AND (@DungTichMl IS NOT NULL OR @KhoiLuongG<=0)
            THROW 52011, N'Topping phải để trống dung tích. Khối lượng nếu nhập phải dương.', 1;
        IF @TrangThaiKhaDung IS NULL OR @TrangThaiKhaDung NOT IN (N'Đang bán',N'Tạm hết',N'Không khả dụng') OR DATALENGTH(@TrangThaiKhaDung)>40
            THROW 52012, N'Trạng thái phải là Đang bán, Tạm hết hoặc Không khả dụng.', 1;
        INSERT dbo.PHIEN_BAN_SAN_PHAM (MaPhienBan,MaSanPham,TenPhienBan,GiaBanHienTai,TrangThaiKhaDung,DungTichMl,KhoiLuongG)
        VALUES (@MaPhienBan,@MaSanPham,@TenPhienBan,@GiaBanHienTai,@TrangThaiKhaDung,@DungTichMl,@KhoiLuongG);
        IF @Ngoai=0 COMMIT;
    END TRY
    BEGIN CATCH
        IF @Ngoai=0 AND XACT_STATE()<>0 ROLLBACK;
        ELSE IF @Ngoai>0 AND XACT_STATE()=1 ROLLBACK TRANSACTION CRUD2A;
        THROW;
    END CATCH;
END;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO
CREATE OR ALTER PROCEDURE dbo.sp_SuaPhienBan
    @MaPhienBan nvarchar(max),
    @MaSanPham nvarchar(max),
    @TenPhienBan nvarchar(max),
    @GiaBanHienTai decimal(19,0),
    @TrangThaiKhaDung nvarchar(max),
    @DungTichMl decimal(9,2) = NULL,
    @KhoiLuongG decimal(9,2) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET ANSI_WARNINGS ON;
    SET ANSI_PADDING ON;
    SET ARITHABORT ON;
    SET CONCAT_NULL_YIELDS_NULL ON;
    SET NUMERIC_ROUNDABORT OFF;
    -- Giữ giao dịch ngoài của bên gọi nếu SQL Server còn cho phép rollback về savepoint.
    DECLARE @Ngoai int = @@TRANCOUNT, @SanPhamCu nvarchar(20);
    BEGIN TRY
        IF @Ngoai = 0 BEGIN TRANSACTION;
        ELSE SAVE TRANSACTION CRUD2A;
        SET @MaPhienBan = LTRIM(RTRIM(@MaPhienBan));
        IF NULLIF(@MaPhienBan,N'') IS NULL OR DATALENGTH(@MaPhienBan)>40
            THROW 52001, N'Mã phiên bản phải có từ 1 đến 20 ký tự.', 1;
        SELECT @SanPhamCu = MaSanPham FROM dbo.PHIEN_BAN_SAN_PHAM WITH (UPDLOCK,HOLDLOCK)
        WHERE MaPhienBan = @MaPhienBan AND DaXoa=0;
        IF @SanPhamCu IS NULL
            THROW 52003, N'Không tìm thấy phiên bản.', 1;
        DECLARE @KinhDoanh nvarchar(20), @DoUong bit = 0, @Topping bit = 0;
        SET @MaSanPham = LTRIM(RTRIM(@MaSanPham));
        SET @TenPhienBan = LTRIM(RTRIM(@TenPhienBan));
        SELECT @KinhDoanh = TrangThaiKinhDoanh FROM dbo.SAN_PHAM WITH (HOLDLOCK)
        WHERE MaSanPham = @MaSanPham;
        IF @KinhDoanh IS NULL
            THROW 52004, N'Mã sản phẩm không tồn tại.', 1;
        IF NULLIF(@TenPhienBan,N'') IS NULL OR DATALENGTH(@TenPhienBan)>160
            THROW 52006, N'Tên phiên bản phải có từ 1 đến 80 ký tự.', 1;
        IF EXISTS (SELECT 1 FROM dbo.PHIEN_BAN_SAN_PHAM WITH (UPDLOCK,HOLDLOCK)
                   WHERE MaSanPham=@MaSanPham AND TenPhienBan=@TenPhienBan AND MaPhienBan<>@MaPhienBan)
            THROW 52007, N'Tên phiên bản đã tồn tại trong sản phẩm này.', 1;
        IF @GiaBanHienTai IS NULL OR @GiaBanHienTai<=0
            THROW 52008, N'Giá bán phải lớn hơn 0 đồng.', 1;
        SELECT @DoUong=1 FROM dbo.DO_UONG_PHA_CHE WITH (HOLDLOCK) WHERE MaSanPham=@MaSanPham;
        SELECT @Topping=1 FROM dbo.TOPPING WITH (HOLDLOCK) WHERE MaSanPham=@MaSanPham;
        IF @DoUong=@Topping
            THROW 52009, N'Sản phẩm phải thuộc đúng một loại đồ uống hoặc topping.', 1;
        IF @DoUong=1 AND (@DungTichMl IS NULL OR @DungTichMl<=0 OR @KhoiLuongG IS NOT NULL)
            THROW 52010, N'Đồ uống cần dung tích dương và phải để trống khối lượng.', 1;
        IF @Topping=1 AND (@DungTichMl IS NOT NULL OR @KhoiLuongG<=0)
            THROW 52011, N'Topping phải để trống dung tích. Khối lượng nếu nhập phải dương.', 1;
        IF @TrangThaiKhaDung IS NULL OR @TrangThaiKhaDung NOT IN (N'Đang bán',N'Tạm hết',N'Không khả dụng') OR DATALENGTH(@TrangThaiKhaDung)>40
            THROW 52012, N'Trạng thái phải là Đang bán, Tạm hết hoặc Không khả dụng.', 1;
        IF @MaSanPham<>@SanPhamCu
        BEGIN
            IF EXISTS (SELECT 1 FROM dbo.CHI_TIET_DON_HANG WITH (HOLDLOCK) WHERE MaPhienBan=@MaPhienBan)
                THROW 52013, N'Phiên bản đã có trong đơn hàng. Hãy giữ sản phẩm gốc và chuyển sang Không khả dụng nếu cần ngừng bán.', 1;
            DECLARE @SoGio int, @SoGioHoatDong int;
            SELECT @SoGio=COUNT(DISTINCT c.MaGioHang),
                   @SoGioHoatDong=COUNT(DISTINCT CASE WHEN g.TrangThai=N'Đang hoạt động' THEN c.MaGioHang END)
            FROM dbo.CHI_TIET_GIO_HANG c WITH (HOLDLOCK)
            JOIN dbo.GIO_HANG g ON g.MaGioHang=c.MaGioHang
            WHERE c.MaPhienBan=@MaPhienBan;
            IF @SoGio>0
            BEGIN
                DECLARE @Loi nvarchar(2048)=CONCAT(N'Phiên bản đã nằm trong ',@SoGio,N' giỏ, gồm ',@SoGioHoatDong,N' giỏ đang hoạt động.');
                THROW 52014,@Loi,1;
            END;
            IF NOT EXISTS (SELECT 1 FROM dbo.PHIEN_BAN_SAN_PHAM WITH (UPDLOCK,HOLDLOCK)
                           WHERE MaSanPham=@SanPhamCu AND MaPhienBan<>@MaPhienBan AND DaXoa=0)
                THROW 52015, N'Sản phẩm phải giữ ít nhất một phiên bản.', 1;
        END;
        UPDATE dbo.PHIEN_BAN_SAN_PHAM SET MaSanPham=@MaSanPham, TenPhienBan=@TenPhienBan,
            GiaBanHienTai=@GiaBanHienTai, TrangThaiKhaDung=@TrangThaiKhaDung,
            DungTichMl=@DungTichMl, KhoiLuongG=@KhoiLuongG WHERE MaPhienBan=@MaPhienBan;
        IF @Ngoai=0 COMMIT;
    END TRY
    BEGIN CATCH
        IF @Ngoai=0 AND XACT_STATE()<>0 ROLLBACK;
        ELSE IF @Ngoai>0 AND XACT_STATE()=1 ROLLBACK TRANSACTION CRUD2A;
        THROW;
    END CATCH;
END;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO
CREATE OR ALTER PROCEDURE dbo.sp_XoaPhienBan
    @MaPhienBan nvarchar(max),
    @XoaMem bit = 0
AS
BEGIN
    SET NOCOUNT ON;
    SET ANSI_WARNINGS ON;
    SET ANSI_PADDING ON;
    SET ARITHABORT ON;
    SET CONCAT_NULL_YIELDS_NULL ON;
    SET NUMERIC_ROUNDABORT OFF;
    -- Giữ giao dịch ngoài của bên gọi nếu SQL Server còn cho phép rollback về savepoint.
    DECLARE @Ngoai int = @@TRANCOUNT, @SanPhamCu nvarchar(20), @DaXoa bit;
    BEGIN TRY
        IF @Ngoai = 0 BEGIN TRANSACTION;
        ELSE SAVE TRANSACTION CRUD2A;
        SET @MaPhienBan = LTRIM(RTRIM(@MaPhienBan));
        IF NULLIF(@MaPhienBan,N'') IS NULL OR DATALENGTH(@MaPhienBan)>40
            THROW 52001, N'Mã phiên bản phải có từ 1 đến 20 ký tự.', 1;
        SELECT @SanPhamCu = MaSanPham, @DaXoa = DaXoa FROM dbo.PHIEN_BAN_SAN_PHAM WITH (UPDLOCK,HOLDLOCK)
        WHERE MaPhienBan = @MaPhienBan;
        IF @SanPhamCu IS NULL OR (@DaXoa=1 AND ISNULL(@XoaMem,0)=0)
            THROW 52003, N'Không tìm thấy phiên bản.', 1;
        IF @DaXoa=1
        BEGIN
            IF @Ngoai=0 COMMIT;
            RETURN;
        END;

        DECLARE @CoTrongDon bit = 0;
        IF EXISTS (SELECT 1 FROM dbo.CHI_TIET_DON_HANG WITH (HOLDLOCK) WHERE MaPhienBan=@MaPhienBan)
            SET @CoTrongDon=1;
        DECLARE @SoGio int, @SoGioHoatDong int;
        SELECT @SoGio=COUNT(DISTINCT c.MaGioHang),
               @SoGioHoatDong=COUNT(DISTINCT CASE WHEN g.TrangThai=N'Đang hoạt động' THEN c.MaGioHang END)
        FROM dbo.CHI_TIET_GIO_HANG c WITH (HOLDLOCK)
        JOIN dbo.GIO_HANG g ON g.MaGioHang=c.MaGioHang
        WHERE c.MaPhienBan=@MaPhienBan;

        IF @XoaMem=1 AND (@CoTrongDon=1 OR @SoGio>0)
        BEGIN
            DELETE c
            FROM dbo.CHI_TIET_GIO_HANG c
            JOIN dbo.GIO_HANG g ON g.MaGioHang=c.MaGioHang AND g.TrangThai=N'Đang hoạt động'
            WHERE c.MaPhienBan=@MaPhienBan OR EXISTS (
                SELECT 1 FROM dbo.CHI_TIET_GIO_HANG p
                WHERE p.MaGioHang=c.MaGioHang AND p.STTDong=c.STTDongMuaKem AND p.MaPhienBan=@MaPhienBan
            );
            UPDATE dbo.PHIEN_BAN_SAN_PHAM
            SET DaXoa=1, TrangThaiKhaDung=N'Không khả dụng'
            WHERE MaPhienBan=@MaPhienBan;
            IF @Ngoai=0 COMMIT;
            RETURN;
        END;

        IF @CoTrongDon=1
            THROW 52013, N'Phiên bản đã có trong đơn hàng. Hãy xác nhận xóa mềm để giữ lịch sử đơn.', 1;
        IF @SoGio>0
        BEGIN
            DECLARE @Loi nvarchar(2048)=CONCAT(N'Phiên bản đã nằm trong ',@SoGio,N' giỏ, gồm ',@SoGioHoatDong,N' giỏ đang hoạt động.');
            THROW 52014,@Loi,1;
        END;
        IF NOT EXISTS (SELECT 1 FROM dbo.PHIEN_BAN_SAN_PHAM WITH (UPDLOCK,HOLDLOCK)
                       WHERE MaSanPham=@SanPhamCu AND MaPhienBan<>@MaPhienBan AND DaXoa=0)
            THROW 52015, N'Sản phẩm phải giữ ít nhất một phiên bản.', 1;
        DELETE dbo.PHIEN_BAN_SAN_PHAM WHERE MaPhienBan=@MaPhienBan;
        IF @Ngoai=0 COMMIT;
    END TRY
    BEGIN CATCH
        IF @Ngoai=0 AND XACT_STATE()<>0 ROLLBACK;
        ELSE IF @Ngoai>0 AND XACT_STATE()=1 ROLLBACK TRANSACTION CRUD2A;
        THROW;
    END CATCH;
END;
GO
