-- Kiểm thử bổ sung: ca âm và ca tự sửa tổng. Dữ liệu mẫu được giữ nguyên.
SET NOCOUNT ON;
DECLARE @Ca TABLE (ID INT IDENTITY PRIMARY KEY, MoTa NVARCHAR(150), Lenh NVARCHAR(MAX), Loi INT, TenLoi NVARCHAR(150));
INSERT @Ca (MoTa, Lenh, Loi, TenLoi) VALUES
(N'SC04 đồ uống thiếu dung tích', N'UPDATE dbo.PHIEN_BAN_SAN_PHAM SET DungTichMl=NULL WHERE MaPhienBan=N''PB001'';',51601,NULL),
(N'SC04 topping có dung tích', N'UPDATE dbo.PHIEN_BAN_SAN_PHAM SET DungTichMl=20,KhoiLuongG=NULL WHERE MaPhienBan=N''PB014'';',51601,NULL),
(N'SC05 chu trình qua hai danh mục', N'UPDATE dbo.DANH_MUC SET MaDanhMucCha=N''DM002'' WHERE MaDanhMuc=N''DM001'';',51602,NULL),
(N'SC21 số phần không chia hết số ly', N'UPDATE dbo.CHI_TIET_GIO_HANG SET SoLuong=3 WHERE MaGioHang=N''GH0026'' AND STTDong=2;',51603,NULL),
(N'SC21 đổi dòng cha thành topping', N'UPDATE dbo.CHI_TIET_GIO_HANG SET MaPhienBan=N''PB014'' WHERE MaGioHang=N''GH0026'' AND STTDong=1;',51603,NULL),
(N'SC13 xóa bước giữa làm đứt chuỗi', N'DELETE dbo.LICH_SU_TRANG_THAI WHERE MaDonHang=N''DH0001'' AND STTTrongDon=2;',51604,NULL),
(N'SC14 lịch sử trước lúc đặt', N'UPDATE dbo.LICH_SU_TRANG_THAI SET ThoiDiemThayDoi=DATEADD(DAY,-1,ThoiDiemThayDoi) WHERE MaDonHang=N''DH0001'' AND STTTrongDon=1;',51604,NULL),
(N'SC16 sửa lần thu gốc không còn thành công', N'UPDATE dbo.GIAO_DICH_THANH_TOAN SET TrangThai=N''Thất bại'' WHERE MaGiaoDich=N''GD-THU-0002'';',51605,NULL),
(N'SC19 đánh giá trước hoàn tất', N'UPDATE dbo.DANH_GIA SET ThoiDiemTao=''2020-01-01'' WHERE MaDanhGia=N''DG001'';',51606,NULL),
(N'SC15 mã đối tác trùng', N'UPDATE dbo.GIAO_DICH_THANH_TOAN SET MaThamChieuDoiTac=N''DEMO-THU-0002'' WHERE MaGiaoDich=N''GD-THU-0003'';',2601,N'UX_GIAO_DICH_THANH_TOAN_ThamChieu');
DECLARE @i INT=1,@n INT=(SELECT COUNT(*) FROM @Ca),@lenh NVARCHAR(MAX),@loi INT,@ten NVARCHAR(150),@m NVARCHAR(150);
WHILE @i<=@n
BEGIN
    SELECT @lenh=Lenh,@loi=Loi,@ten=TenLoi,@m=MoTa FROM @Ca WHERE ID=@i;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC sys.sp_executesql @lenh;
        ROLLBACK TRANSACTION;
        THROW 51690,N'Ca âm bổ sung không bị chặn.',1;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
        IF ERROR_NUMBER()<>@loi OR (@ten IS NOT NULL AND CHARINDEX(@ten,ERROR_MESSAGE())=0) THROW;
        PRINT CONCAT(N'PASS SEM',@i,N': ',@m);
    END CATCH;
    SET @i+=1;
END;
BEGIN TRY
    BEGIN TRANSACTION;
    -- DH0008 chưa thanh toán; tự nhập tổng sai nhưng vẫn trong miền CHECK.
    UPDATE dbo.DON_HANG SET TongTienHang=999999,TongTienPhaiTra=999999 WHERE MaDonHang=N'DH0008';
    IF EXISTS (SELECT 1 FROM dbo.DON_HANG AS d WHERE d.MaDonHang=N'DH0008' AND
        (d.TongTienHang<>(SELECT SUM(c.ThanhTien) FROM dbo.CHI_TIET_DON_HANG AS c WHERE c.MaDonHang=d.MaDonHang)
        OR d.TongTienPhaiTra<>d.TongTienHang+d.PhiGiaoHang-d.SoTienGiamGia))
        THROW 51691,N'SEM11: Tổng nhập trực tiếp chưa được đồng bộ.',1;
    ROLLBACK TRANSACTION;
    PRINT N'PASS SEM11: Tổng tiền nhập trực tiếp được tính lại.';
END TRY
BEGIN CATCH
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;

DECLARE @Them TABLE (ID INT IDENTITY PRIMARY KEY, MoTa NVARCHAR(150), Lenh NVARCHAR(MAX), Loi INT);
INSERT @Them (MoTa, Lenh, Loi) VALUES
(N'SC08/09 mã hết hiệu lực hoặc sai phạm vi',N'UPDATE dbo.DON_HANG SET MaGiamGia=N''GG003'',SoTienGiamGia=1000 WHERE MaDonHang=N''DH0008'';',51608),
(N'SC10 vượt số lượt',N'UPDATE dbo.MA_GIAM_GIA SET GioiHanLuotDung=1 WHERE MaDinhDanh=N''GG001''; UPDATE dbo.DON_HANG SET MaGiamGia=N''GG001'' WHERE MaDonHang=N''DH0008'';',51607);
DECLARE @k INT=1,@cmd NVARCHAR(MAX),@msg NVARCHAR(150),@err INT;
WHILE @k <= (SELECT COUNT(*) FROM @Them)
BEGIN
    SELECT @cmd=Lenh,@msg=MoTa,@err=Loi FROM @Them WHERE ID=@k;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC sys.sp_executesql @cmd;
        ROLLBACK TRANSACTION;
        THROW 51690,N'Ca âm mã giảm không bị chặn.',1;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
        IF ERROR_NUMBER()<>@err THROW;
        PRINT CONCAT(N'PASS SEM',11+@k,N': ',@msg);
    END CATCH;
    SET @k+=1;
END;
GO
