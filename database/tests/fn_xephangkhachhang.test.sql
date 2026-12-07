-- Chạy trên database thử đã nạp schema, trigger và seed 1A, sau khi cài hàm 2C.
-- Fixture chỉ phục vụ đọc/xếp hạng; không mô phỏng quy trình thanh toán/lịch sử đầy đủ.
SET NOCOUNT ON;
SET ANSI_NULLS ON;
SET ANSI_PADDING ON;
SET ANSI_WARNINGS ON;
SET ARITHABORT ON;
SET CONCAT_NULL_YIELDS_NULL ON;
SET QUOTED_IDENTIFIER ON;
SET NUMERIC_ROUNDABORT OFF;
SET XACT_ABORT ON;
IF @@TRANCOUNT <> 0 THROW 54001, N'Chạy test 2C ngoài transaction đang mở.', 1;
IF OBJECT_ID(N'dbo.fn_XepHangKhachHang', N'FN') IS NULL
    THROW 54002, N'Chưa cài hàm xếp hạng.', 1;
GO
BEGIN TRY
    BEGIN TRANSACTION;
    IF EXISTS (SELECT 1 FROM dbo.NGUOI_DUNG WHERE MaNguoiDung LIKE N'QA2C%')
        THROW 54003, N'Tiền tố QA2C đã được sử dụng; test không ghi đè dữ liệu.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.PHIEN_BAN_SAN_PHAM WHERE MaPhienBan=N'PB001')
       OR NOT EXISTS (SELECT 1 FROM dbo.DON_VI_GIAO_HANG WHERE MaDonVi=N'DV001')
        THROW 54004, N'Test cần seed 1A với PB001 và DV001.', 1;

    DECLARE @Nam INT = YEAR(GETDATE()) - 1;
    DECLARE @Ca TABLE (ID INT PRIMARY KEY, MoTa NVARCHAR(150), SoDon INT,
        TongTien INT, MauThang INT, KetQua NVARCHAR(200));
    -- MauThang: 0 cùng tháng; 1 tháng 1,2,3; 2 tháng 1,3,5;
    -- 3 tháng 1,1,2,3; 4 tháng 1,2,4; 5 sáu tháng; 6 tháng 10,11,12.
    INSERT @Ca VALUES
      (1,N'Không có đơn',0,0,0,N'Chưa có đơn'),
      (2,N'Dưới ngưỡng Bạc',1,999999,0,N'Đồng'),
      (3,N'Đúng ngưỡng Bạc',1,1000000,0,N'Bạc'),
      (4,N'Đủ tiền Vàng nhưng chỉ 9 đơn',9,3000000,0,N'Bạc'),
      (5,N'Đúng cả hai ngưỡng Vàng',10,3000000,0,N'Vàng'),
      (6,N'10 đơn thiếu 1 đồng để đạt Vàng',10,2999999,0,N'Bạc'),
      (7,N'Đồng nâng Bạc sau 3 tháng',3,30000,1,N'Bạc'),
      (8,N'Bạc nâng Vàng sau 3 tháng',3,1000000,1,N'Vàng'),
      (9,N'Tháng bị ngắt',3,30000,2,N'Đồng'),
      (10,N'Tháng trùng không phá chuỗi',4,40000,3,N'Bạc'),
      (11,N'Chỉ 2 tháng liên tiếp',3,30000,4,N'Đồng'),
      (12,N'6 tháng chỉ nâng một hạng',6,60000,5,N'Bạc'),
      (13,N'Vàng vẫn là Vàng',10,3000000,1,N'Vàng'),
      (14,N'Chuỗi cuối năm',3,30000,6,N'Bạc'),
      (15,N'Nhiều đơn cùng tháng không nâng hạng',10,100000,0,N'Đồng');
    INSERT dbo.NGUOI_DUNG(MaNguoiDung,Ho,TenGoi,SoDienThoai)
    SELECT CONCAT(N'QA2C',ID),N'Test',MoTa,N'0900000000' FROM @Ca;
    INSERT dbo.KHACH_HANG(MaNguoiDung,NgayBatDau)
    SELECT CONCAT(N'QA2C',ID),
           CASE WHEN ID = 1 THEN DATEFROMPARTS(@Nam - 1, 1, 1) ELSE DATEFROMPARTS(@Nam, 1, 1) END
    FROM @Ca;
    DECLARE @Don TABLE (Ma NVARCHAR(20) PRIMARY KEY, Khach NVARCHAR(20), Ngay DATE, Tien INT);
    INSERT @Don
    SELECT CONCAT(N'QA2C',c.ID,N'_',n.i), CONCAT(N'QA2C',c.ID),
       DATEFROMPARTS(@Nam, CASE c.MauThang
          WHEN 1 THEN ((n.i-1)%3)+1 WHEN 2 THEN n.i*2-1
          WHEN 3 THEN CASE WHEN n.i<=2 THEN 1 ELSE n.i-1 END
          WHEN 4 THEN CASE WHEN n.i=3 THEN 4 ELSE n.i END
          WHEN 5 THEN n.i WHEN 6 THEN n.i+9 ELSE 1 END, 15),
       c.TongTien/NULLIF(c.SoDon,0) + CASE WHEN n.i=1 THEN c.TongTien%NULLIF(c.SoDon,0) ELSE 0 END
    FROM @Ca c CROSS JOIN (VALUES(1),(2),(3),(4),(5),(6),(7),(8),(9),(10)) n(i)
    WHERE n.i<=c.SoDon;
    -- Khách số 1 chỉ có đơn ngoài năm, đơn hủy và đơn đang xử lý: vẫn chưa có đơn hợp lệ.
    INSERT @Don VALUES
      (N'QA2Cout1',N'QA2C1',DATEFROMPARTS(@Nam-1,12,31),1000000),
      (N'QA2Cout2',N'QA2C1',DATEFROMPARTS(@Nam+1,1,1),1000000),
      (N'QA2Ccancel',N'QA2C1',DATEFROMPARTS(@Nam,6,1),1000000),
      (N'QA2Cpending',N'QA2C1',DATEFROMPARTS(@Nam,7,1),1000000);
    INSERT dbo.GIO_HANG(MaGioHang,ThoiDiemTao,ThoiDiemCapNhat,TrangThai,MaKhachHang)
    SELECT Ma,Ngay,Ngay,N'Đã chuyển thành đơn',Khach FROM @Don;
    INSERT dbo.DON_HANG(MaDonHang,ThoiDiemDat,TrangThaiHienTai,PhuongThucTT,
       TenNguoiNhan,SDTNguoiNhan,SoNhaViTriNhan,DuongNhan,PhuongXaNhan,TinhThanhPhoNhan,
       MaKhachHang,MaGioHang,MaDonVi)
    SELECT Ma,Ngay,N'Chờ xác nhận',N'COD',N'Test',N'0900000000',N'1',N'Test',N'Test',N'Test',
       Khach,Ma,N'DV001' FROM @Don;
    INSERT dbo.CHI_TIET_DON_HANG(MaDonHang,STTDong,SoLuong,DonGiaLucDat,MaPhienBan)
    SELECT Ma,1,1,Tien,N'PB001' FROM @Don;
    UPDATE d SET TrangThaiHienTai=CASE d.MaDonHang WHEN N'QA2Ccancel' THEN N'Đã hủy'
       WHEN N'QA2Cpending' THEN N'Chờ xác nhận' ELSE N'Hoàn tất' END,
       LyDoHuy=CASE WHEN d.MaDonHang=N'QA2Ccancel' THEN N'Test loại trừ đơn hủy' END
    FROM dbo.DON_HANG d JOIN @Don f ON f.Ma=d.MaDonHang;
    IF EXISTS (SELECT 1 FROM @Don f JOIN dbo.DON_HANG d ON d.MaDonHang=f.Ma
               WHERE d.TongTienPhaiTra<>f.Tien)
        THROW 54005,N'Fixture tính tiền không khớp; kiểm tra trigger 1A.',1;

    DECLARE @KQ TABLE (Ca NVARCHAR(150), MongDoi NVARCHAR(200), ThucTe NVARCHAR(200));
    INSERT @KQ SELECT MoTa,KetQua,dbo.fn_XepHangKhachHang(CONCAT(N'QA2C',ID),@Nam) FROM @Ca;
    INSERT @KQ VALUES (N'Bỏ khoảng trắng đầu/cuối',N'Đồng',dbo.fn_XepHangKhachHang(N' QA2C2 ',@Nam));
    SELECT * FROM @KQ;
    IF EXISTS (SELECT 1 FROM @KQ WHERE ThucTe IS NULL OR ThucTe<>MongDoi)
        THROW 54006,N'Sai kết quả xếp hạng hoặc nâng hạng.',1;

    DECLARE @Loi TABLE (Ca NVARCHAR(80), ThucTe NVARCHAR(200));
    INSERT @Loi VALUES
      (N'Mã NULL',dbo.fn_XepHangKhachHang(NULL,@Nam)),
      (N'Mã trống',dbo.fn_XepHangKhachHang(N'   ',@Nam)),
      (N'Mã quá dài',dbo.fn_XepHangKhachHang(REPLICATE(N'X',21),@Nam)),
      (N'Khách không tồn tại',dbo.fn_XepHangKhachHang(N'QA2Cmissing',@Nam)),
      (N'Năm NULL',dbo.fn_XepHangKhachHang(N'QA2C2',NULL)),
      (N'Trước năm bắt đầu',dbo.fn_XepHangKhachHang(N'QA2C2',@Nam-1)),
      (N'Năm tương lai',dbo.fn_XepHangKhachHang(N'QA2C2',YEAR(GETDATE())+1));
    SELECT * FROM @Loi;
    IF EXISTS (SELECT 1 FROM @Loi WHERE ThucTe IS NULL OR ThucTe NOT LIKE N'LỖI:%')
        THROW 54007,N'Tham số sai phải trả chuỗi LỖI:.',1;
    ROLLBACK TRANSACTION;
    IF EXISTS (SELECT 1 FROM dbo.NGUOI_DUNG WHERE MaNguoiDung LIKE N'QA2C%')
        THROW 54008,N'Fixture chưa được rollback.',1;
    PRINT N'PASS 2C: 16 ca kết quả, 7 ca tham số lỗi; fixture đã rollback.';
END TRY
BEGIN CATCH
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO
