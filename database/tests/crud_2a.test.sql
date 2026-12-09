-- Chạy trên bản seed 1A trong cửa sổ riêng. Mỗi ca rollback dữ liệu thử.
IF @@TRANCOUNT<>0 THROW 52999,N'Mở cửa sổ mới để chạy test.',1;
SET XACT_ABORT OFF;
BEGIN TRY
    BEGIN TRAN;
    EXEC dbo.sp_ThemPhienBan N'QA2A',N'SP001',N'Quy cách QA2A',37000,N'Đang bán',370,NULL;
    EXEC dbo.sp_SuaPhienBan N'QA2A',N'SP001',N'Đổi tên QA2A',40100,N'Đang bán',370,NULL;
    IF NOT EXISTS(SELECT 1 FROM dbo.PHIEN_BAN_SAN_PHAM WHERE MaPhienBan=N'QA2A' AND TenPhienBan=N'Đổi tên QA2A' AND GiaBanHienTai=40100)
        THROW 52999,N'Sai kết quả cập nhật.',1;
    EXEC dbo.sp_XoaPhienBan N'QA2A';
    IF EXISTS(SELECT 1 FROM dbo.PHIEN_BAN_SAN_PHAM WHERE MaPhienBan=N'QA2A') THROW 52999,N'Xóa chưa thành công.',1;
    ROLLBACK;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT>0 ROLLBACK;
    THROW;
END CATCH;
GO
BEGIN TRAN;
BEGIN TRY
    EXEC dbo.sp_ThemPhienBan N'',N'SP001',N'Quy cách QA2A',37000,N'Đang bán',370,NULL;
    THROW 52999,N'Ca 1 phải bị chặn.',1;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT>0 ROLLBACK;
    IF ERROR_NUMBER()<>52001 THROW;
END CATCH;
GO
BEGIN TRAN;
BEGIN TRY
    EXEC dbo.sp_ThemPhienBan N'PB001',N'SP001',N'Quy cách QA2A',37000,N'Đang bán',370,NULL;
    THROW 52999,N'Ca 2 phải bị chặn.',1;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT>0 ROLLBACK;
    IF ERROR_NUMBER()<>52002 THROW;
END CATCH;
GO
BEGIN TRAN;
BEGIN TRY
    EXEC dbo.sp_ThemPhienBan N'QA2A',N'KHONG_CO',N'Quy cách QA2A',37000,N'Đang bán',370,NULL;
    THROW 52999,N'Ca 3 phải bị chặn.',1;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT>0 ROLLBACK;
    IF ERROR_NUMBER()<>52004 THROW;
END CATCH;
GO
BEGIN TRAN;
BEGIN TRY
    EXEC dbo.sp_ThemPhienBan N'QA2A',N'SP008',N'Quy cách QA2A',37000,N'Đang bán',370,NULL;
    THROW 52999,N'Ca 4 phải bị chặn.',1;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT>0 ROLLBACK;
    IF ERROR_NUMBER()<>52005 THROW;
END CATCH;
GO
BEGIN TRAN;
BEGIN TRY
    EXEC dbo.sp_ThemPhienBan N'QA2A',N'SP001',N'',37000,N'Đang bán',370,NULL;
    THROW 52999,N'Ca 5 phải bị chặn.',1;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT>0 ROLLBACK;
    IF ERROR_NUMBER()<>52006 THROW;
END CATCH;
GO
BEGIN TRAN;
BEGIN TRY
    EXEC dbo.sp_ThemPhienBan N'QA2A',N'SP001',N'xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx',37000,N'Đang bán',370,NULL;
    THROW 52999,N'Ca 6 phải bị chặn.',1;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT>0 ROLLBACK;
    IF ERROR_NUMBER()<>52006 THROW;
END CATCH;
GO
BEGIN TRAN;
BEGIN TRY
    EXEC dbo.sp_ThemPhienBan N'QA2A',N'SP001',N'Size M',37000,N'Đang bán',370,NULL;
    THROW 52999,N'Ca 7 phải bị chặn.',1;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT>0 ROLLBACK;
    IF ERROR_NUMBER()<>52007 THROW;
END CATCH;
GO
BEGIN TRAN;
BEGIN TRY
    EXEC dbo.sp_ThemPhienBan N'QA2A',N'SP001',N'Quy cách QA2A',0,N'Đang bán',370,NULL;
    THROW 52999,N'Ca 8 phải bị chặn.',1;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT>0 ROLLBACK;
    IF ERROR_NUMBER()<>52008 THROW;
END CATCH;
GO
BEGIN TRAN;
BEGIN TRY
    EXEC dbo.sp_ThemPhienBan N'QA2A',N'SP001',N'Quy cách QA2A',37000,N'Đang bán',NULL,NULL;
    THROW 52999,N'Ca 9 phải bị chặn.',1;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT>0 ROLLBACK;
    IF ERROR_NUMBER()<>52010 THROW;
END CATCH;
GO
BEGIN TRAN;
BEGIN TRY
    EXEC dbo.sp_ThemPhienBan N'QA2A',N'SP009',N'Quy cách QA2A',37000,N'Đang bán',370,NULL;
    THROW 52999,N'Ca 10 phải bị chặn.',1;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT>0 ROLLBACK;
    IF ERROR_NUMBER()<>52011 THROW;
END CATCH;
GO
BEGIN TRAN;
BEGIN TRY
    EXEC dbo.sp_ThemPhienBan N'QA2A',N'SP001',N'Quy cách QA2A',37000,N'Sai',370,NULL;
    THROW 52999,N'Ca 11 phải bị chặn.',1;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT>0 ROLLBACK;
    IF ERROR_NUMBER()<>52012 THROW;
END CATCH;
GO
BEGIN TRAN;
BEGIN TRY
    EXEC dbo.sp_XoaPhienBan N'PB001';
    THROW 52999,N'Ca 12 phải bị chặn.',1;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT>0 ROLLBACK;
    IF ERROR_NUMBER()<>52013 THROW;
END CATCH;
GO
BEGIN TRAN;
BEGIN TRY
    EXEC dbo.sp_XoaPhienBan N'PB013', @XoaMem=1;
    THROW 52999,N'Ca 13 phải bị chặn.',1;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT>0 ROLLBACK;
    IF ERROR_NUMBER()<>52015 THROW;
END CATCH;
GO
BEGIN TRAN;
BEGIN TRY
    EXEC dbo.sp_XoaPhienBan N'QA2A_MISSING';
    THROW 52999,N'Ca 14 phải bị chặn.',1;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT>0 ROLLBACK;
    IF ERROR_NUMBER()<>52003 THROW;
END CATCH;
GO
BEGIN TRAN;
BEGIN TRY
    EXEC dbo.sp_SuaPhienBan N'PB001',N'SP002',N'Quy cách QA2A',37000,N'Đang bán',370,NULL;
    THROW 52999,N'Ca 15 phải bị chặn.',1;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT>0 ROLLBACK;
    IF ERROR_NUMBER()<>52013 THROW;
END CATCH;
GO
BEGIN TRAN;
BEGIN TRY
    EXEC dbo.sp_ThemPhienBan N'QA2A',N'SP009',N'Quy cách QA2A',5000,N'Đang bán',NULL,NULL;
    INSERT dbo.CHI_TIET_GIO_HANG(MaGioHang,STTDong,MaPhienBan,SoLuong) VALUES(N'GH0026',990,N'QA2A',1);
    EXEC dbo.sp_XoaPhienBan N'QA2A';
    THROW 52999,N'Ca 16 phải bị chặn.',1;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT>0 ROLLBACK;
    IF ERROR_NUMBER()<>52014 THROW;
END CATCH;
GO
BEGIN TRAN;
BEGIN TRY
    DECLARE @DongDon INT = (SELECT COUNT(*) FROM dbo.CHI_TIET_DON_HANG WHERE MaPhienBan=N'PB001');
    DECLARE @DongGioLichSu INT = (SELECT COUNT(*) FROM dbo.CHI_TIET_GIO_HANG c
        JOIN dbo.GIO_HANG g ON g.MaGioHang=c.MaGioHang
        WHERE c.MaPhienBan=N'PB001' AND g.TrangThai<>N'Đang hoạt động');
    INSERT dbo.CHI_TIET_GIO_HANG(MaGioHang,STTDong,MaPhienBan,SoLuong,STTDongMuaKem)
    VALUES (N'GH0026',991,N'PB001',1,NULL), (N'GH0026',992,N'PB014',1,991), (N'GH0026',993,N'PB003',1,NULL);

    EXEC dbo.sp_XoaPhienBan N'PB001', @XoaMem=1;
    EXEC dbo.sp_XoaPhienBan N'PB001', @XoaMem=1;
    IF NOT EXISTS (SELECT 1 FROM dbo.PHIEN_BAN_SAN_PHAM
        WHERE MaPhienBan=N'PB001' AND DaXoa=1 AND TrangThaiKhaDung=N'Không khả dụng')
        THROW 52999, N'Xóa mềm phải ẩn phiên bản và đánh dấu Không khả dụng.', 1;
    IF EXISTS (SELECT 1 FROM dbo.CHI_TIET_GIO_HANG c JOIN dbo.GIO_HANG g ON g.MaGioHang=c.MaGioHang
        WHERE g.TrangThai=N'Đang hoạt động' AND c.MaPhienBan=N'PB001')
        OR EXISTS (SELECT 1 FROM dbo.CHI_TIET_GIO_HANG WHERE MaGioHang=N'GH0026' AND STTDong=992)
        OR NOT EXISTS (SELECT 1 FROM dbo.CHI_TIET_GIO_HANG WHERE MaGioHang=N'GH0026' AND STTDong=993)
        THROW 52999, N'Xóa mềm chỉ gỡ phiên bản và topping đi kèm khỏi giỏ đang hoạt động.', 1;
    IF @DongDon <> (SELECT COUNT(*) FROM dbo.CHI_TIET_DON_HANG WHERE MaPhienBan=N'PB001')
        OR @DongGioLichSu <> (SELECT COUNT(*) FROM dbo.CHI_TIET_GIO_HANG c JOIN dbo.GIO_HANG g ON g.MaGioHang=c.MaGioHang
            WHERE c.MaPhienBan=N'PB001' AND g.TrangThai<>N'Đang hoạt động')
        THROW 52999, N'Xóa mềm phải giữ lịch sử đơn và giỏ.', 1;

    EXEC dbo.sp_ThemPhienBan N'QA2A',N'SP001',N'Quy cách QA2A',37000,N'Đang bán',370,NULL;
    EXEC dbo.sp_XoaPhienBan N'QA2A', @XoaMem=1;
    IF EXISTS (SELECT 1 FROM dbo.PHIEN_BAN_SAN_PHAM WHERE MaPhienBan=N'QA2A')
        THROW 52999, N'Phiên bản chưa được dùng và có phiên bản khác phải được xóa hẳn.', 1;

    EXEC dbo.sp_ThemPhienBan N'QA2A',N'SP009',N'Quy cách QA2A',5000,N'Đang bán',NULL,NULL;
    INSERT dbo.CHI_TIET_GIO_HANG(MaGioHang,STTDong,MaPhienBan,SoLuong) VALUES(N'GH0026',994,N'QA2A',1);
    EXEC dbo.sp_XoaPhienBan N'QA2A', @XoaMem=1;
    IF NOT EXISTS (SELECT 1 FROM dbo.PHIEN_BAN_SAN_PHAM WHERE MaPhienBan=N'QA2A' AND DaXoa=1)
        OR EXISTS (SELECT 1 FROM dbo.CHI_TIET_GIO_HANG WHERE MaGioHang=N'GH0026' AND STTDong=994)
        THROW 52999, N'Phiên bản chỉ được tham chiếu trong giỏ cũng phải được xóa mềm.', 1;
    ROLLBACK;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT>0 ROLLBACK;
    THROW;
END CATCH;
GO
DECLARE @CheDoXoa INT = 0;
WHILE @CheDoXoa<=1
BEGIN
    BEGIN TRAN;
    BEGIN TRY
        EXEC dbo.sp_XoaPhienBan N'PB014', @XoaMem=@CheDoXoa;
        THROW 52999,N'Phiên bản cuối đã được tham chiếu phải bị chặn ở cả hai chế độ xóa.',1;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT>0 ROLLBACK;
        IF ERROR_NUMBER()<>52015 THROW;
    END CATCH;
    SET @CheDoXoa+=1;
END;
GO
PRINT N'PASS CRUD 2A';
GO
