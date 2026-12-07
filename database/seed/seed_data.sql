-- Dữ liệu giả lập cố định cho bản dựng mới. Chạy sau hai trigger tính tiền.
-- Chế độ tích hợp cài thêm trigger SC21 của 2B trước khi chạy file này.
SET NOCOUNT ON;
SET XACT_ABORT ON;

BEGIN TRY
    BEGIN TRANSACTION;

    INSERT dbo.NGUOI_DUNG (MaNguoiDung, Ho, TenGoi, SoDienThoai, Email, NgaySinh, GioiTinh)
    VALUES
        (N'ND001', N'Nguyễn Hoàng', N'An', N'0900000001', N'an@example.invalid', '19960612', N'Nam'),
        (N'ND002', N'Trần Ngọc', N'Mai', N'0900000002', N'mai@example.invalid', '19930915', N'Nữ'),
        (N'ND003', N'Lê Thanh', N'Vy', N'0900000003', N'vy@example.invalid', '20020214', N'Nữ'),
        (N'ND004', N'Phạm Quốc', N'Huy', N'0900000004', N'huy@example.invalid', '19981108', N'Nam'),
        (N'ND005', N'Võ Minh', N'Linh', N'0900000005', N'linh@example.invalid', '20000116', N'Nữ'),
        (N'ND006', N'Bùi Gia', N'Bảo', N'0900000006', N'bao@example.invalid', '20010323', N'Nam'),
        (N'ND007', N'Đỗ Thùy', N'Trang', N'0900000007', N'trang@example.invalid', '19980402', N'Nữ'),
        (N'ND008', N'Hồ Kim', N'Ngân', N'0900000008', N'ngan@example.invalid', '20030512', N'Nữ'),
        (N'ND009', N'Phan Tuấn', N'Khang', N'0900000009', N'khang@example.invalid', '19971125', N'Nam'),
        (N'ND010', N'Ngô Hải', N'Yến', N'0900000010', N'yen@example.invalid', '19940407', N'Nữ'),
        (N'ND011', N'Vũ Thành', N'Nam', N'0900000011', N'nam@example.invalid', '19960921', N'Nam'),
        (N'ND012', N'Lương Thu', N'Hoài', N'0900000012', N'hoai@example.invalid', '19981005', N'Nữ'),
        (N'ND013', N'Đặng Minh', N'Khôi', N'0900000013', N'khoi@example.invalid', '19900209', N'Nam');

    -- Giá trị đánh dấu tài khoản demo, không phải mật khẩu hay hash dùng đăng nhập.
    INSERT dbo.TAI_KHOAN (MaTaiKhoan, TenDangNhap, MatKhauHash, ThoiDiemTao, TrangThai, MaNguoiDung)
    SELECT CONCAT(N'TK', RIGHT(MaNguoiDung, 3)), CONCAT(N'demo_', LOWER(MaNguoiDung)),
           CONCAT(N'DEMO-ONLY-', MaNguoiDung), '2024-06-01T08:00:00',
           CASE WHEN MaNguoiDung = N'ND013' THEN N'Bị khóa' ELSE N'Hoạt động' END,
           MaNguoiDung
    FROM dbo.NGUOI_DUNG;

    INSERT dbo.KHACH_HANG (MaNguoiDung, NgayBatDau)
    VALUES
        (N'ND001', '20240601'), (N'ND002', '20240601'), (N'ND003', '20240601'),
        (N'ND004', '20240602'), (N'ND005', '20240602'), (N'ND006', '20240603'),
        (N'ND007', '20240603'), (N'ND008', '20240604'), (N'ND009', '20240604');

    INSERT dbo.QUAN_TRI_VIEN (MaNguoiDung, MaNhanSu, NgayCapQuyen, TrangThaiQuyen)
    VALUES
        (N'ND009', N'NS001', '20240610', N'Còn hiệu lực'),
        (N'ND010', N'NS002', '20240610', N'Còn hiệu lực'),
        (N'ND011', N'NS003', '20240610', N'Còn hiệu lực'),
        (N'ND012', N'NS004', '20240612', N'Còn hiệu lực'),
        (N'ND013', N'NS005', '20240612', N'Ngừng hiệu lực');

    INSERT dbo.DIA_CHI_NHAN_HANG
        (MaDiaChi, TenNguoiNhan, SDTNhanHang, NhanDiaChi, SoNhaViTri, Duong, PhuongXa, TinhThanhPho, MaKhachHang)
    VALUES
        (N'DC001', N'Nguyễn Hoàng An', N'0900000001', N'Công ty', N'20', N'Nguyễn Huệ', N'Sài Gòn', N'TP. Hồ Chí Minh', N'ND001'),
        (N'DC002', N'Trần Ngọc Mai', N'0900000002', N'Công ty', N'20', N'Nguyễn Huệ', N'Sài Gòn', N'TP. Hồ Chí Minh', N'ND002'),
        (N'DC003', N'Lê Thanh Vy', N'0900000003', N'Nhà', N'31', N'Lý Thường Kiệt', N'Diên Hồng', N'TP. Hồ Chí Minh', N'ND003'),
        (N'DC004', N'Phạm Quốc Huy', N'0900000004', N'Nhà', N'16', N'Điện Biên Phủ', N'Xuân Hòa', N'TP. Hồ Chí Minh', N'ND004'),
        (N'DC005', N'Võ Minh Linh', N'0900000005', N'Văn phòng', N'77', N'Nguyễn Thị Minh Khai', N'Sài Gòn', N'TP. Hồ Chí Minh', N'ND005'),
        (N'DC006', N'Bùi Gia Bảo', N'0900000006', N'Nhà', N'13', N'Nguyễn Văn Cừ', N'Chợ Quán', N'TP. Hồ Chí Minh', N'ND006'),
        (N'DC007', N'Đỗ Thùy Trang', N'0900000007', N'Nhà', N'22', N'Cách Mạng Tháng Tám', N'Hòa Hưng', N'TP. Hồ Chí Minh', N'ND007'),
        (N'DC008', N'Hồ Kim Ngân', N'0900000008', N'Nhà', N'24', N'Pasteur', N'Sài Gòn', N'TP. Hồ Chí Minh', N'ND008'),
        (N'DC009', N'Phan Tuấn Khang', N'0900000009', N'Cơ quan', N'12', N'Hai Bà Trưng', N'Sài Gòn', N'TP. Hồ Chí Minh', N'ND009');

    INSERT dbo.DANH_MUC (MaDanhMuc, TenDanhMuc, MoTa, MaDanhMucCha)
    VALUES
        (N'DM001', N'Cà phê', N'Danh mục cha của các dòng cà phê.', NULL),
        (N'DM004', N'Trà', N'Trà trái cây pha chế.', NULL),
        (N'DM005', N'Cacao', N'Đồ uống từ cacao.', NULL),
        (N'DM006', N'Topping', N'Bán riêng hoặc mua kèm theo phần.', NULL);

    INSERT dbo.DANH_MUC (MaDanhMuc, TenDanhMuc, MoTa, MaDanhMucCha)
    VALUES
        (N'DM002', N'Cà phê pha phin', N'Cà phê Việt Nam pha phin.', N'DM001'),
        (N'DM003', N'Cà phê espresso', N'Cà phê pha máy.', N'DM001');

    INSERT dbo.SAN_PHAM (MaSanPham, TenSanPham, MoTa, TrangThaiKinhDoanh, MaDanhMuc)
    VALUES
        (N'SP001', N'Phin sữa đá', N'Cà phê phin với sữa đặc.', N'Đang kinh doanh', N'DM002'),
        (N'SP002', N'Phin đen đá', N'Cà phê phin đậm vị.', N'Đang kinh doanh', N'DM002'),
        (N'SP003', N'Latte', N'Espresso và sữa.', N'Đang kinh doanh', N'DM003'),
        (N'SP004', N'Bạc xỉu', N'Sữa và cà phê phin.', N'Đang kinh doanh', N'DM002'),
        (N'SP005', N'Trà đào', N'Trà đen với đào.', N'Đang kinh doanh', N'DM004'),
        (N'SP006', N'Trà vải', N'Trà hoa nhài và vải.', N'Đang kinh doanh', N'DM004'),
        (N'SP007', N'Cacao sữa', N'Cacao pha với sữa.', N'Đang kinh doanh', N'DM005'),
        (N'SP008', N'Cold brew cam', N'Món mùa vụ đã dừng bán.', N'Ngừng kinh doanh', N'DM001'),
        (N'SP009', N'Trân châu đen', N'Topping trân châu bán theo phần.', N'Đang kinh doanh', N'DM006'),
        (N'SP010', N'Thạch cà phê', N'Thạch vị cà phê bán theo phần.', N'Đang kinh doanh', N'DM006'),
        (N'SP011', N'Kem sữa', N'Lớp kem sữa thêm theo phần.', N'Đang kinh doanh', N'DM006'),
        (N'SP012', N'Trân châu trắng', N'Trân châu giòn, bán theo phần.', N'Đang kinh doanh', N'DM006'),
        (N'SP013', N'Thạch đào', N'Thạch trái cây bán theo phần.', N'Đang kinh doanh', N'DM006');

    INSERT dbo.HINH_ANH_SAN_PHAM (MaSanPham, URLHinhAnh)
    SELECT MaSanPham, CONCAT(N'https://example.invalid/coffee-demo/', LOWER(MaSanPham), N'.jpg')
    FROM dbo.SAN_PHAM;

    INSERT dbo.DO_UONG_PHA_CHE (MaSanPham, HinhThucPhucVu, ThoiGianChuanBi)
    VALUES
        (N'SP001', N'Lạnh', 5), (N'SP002', N'Lạnh', 5), (N'SP003', N'Nóng hoặc lạnh', 6),
        (N'SP004', N'Lạnh', 5), (N'SP005', N'Lạnh', 4), (N'SP006', N'Lạnh', 4),
        (N'SP007', N'Nóng hoặc lạnh', 6), (N'SP008', N'Lạnh', 3);

    INSERT dbo.TOPPING (MaSanPham)
    VALUES (N'SP009'), (N'SP010'), (N'SP011'), (N'SP012'), (N'SP013');

    INSERT dbo.PHIEN_BAN_SAN_PHAM
        (MaPhienBan, TenPhienBan, GiaBanHienTai, TrangThaiKhaDung, DungTichMl, KhoiLuongG, MaSanPham)
    VALUES
        (N'PB001', N'Size M', 35000, N'Đang bán', 350, NULL, N'SP001'),
        (N'PB002', N'Size L', 45000, N'Đang bán', 500, NULL, N'SP001'),
        (N'PB003', N'Size M', 29000, N'Đang bán', 350, NULL, N'SP002'),
        (N'PB004', N'Size L', 39000, N'Đang bán', 500, NULL, N'SP002'),
        (N'PB005', N'Size M', 49000, N'Đang bán', 350, NULL, N'SP003'),
        (N'PB006', N'Size L', 59000, N'Đang bán', 500, NULL, N'SP003'),
        (N'PB007', N'Size M', 39000, N'Đang bán', 350, NULL, N'SP004'),
        (N'PB008', N'Size L', 49000, N'Đang bán', 500, NULL, N'SP004'),
        (N'PB009', N'Size M', 45000, N'Đang bán', 350, NULL, N'SP005'),
        (N'PB010', N'Size L', 55000, N'Đang bán', 500, NULL, N'SP005'),
        (N'PB011', N'Size M', 44000, N'Đang bán', 350, NULL, N'SP006'),
        (N'PB012', N'Size M', 47000, N'Đang bán', 350, NULL, N'SP007'),
        (N'PB013', N'Size M', 52000, N'Không khả dụng', 350, NULL, N'SP008'),
        (N'PB014', N'Một phần', 5000, N'Đang bán', NULL, 20, N'SP009'),
        (N'PB015', N'Một phần', 7000, N'Đang bán', NULL, 20, N'SP010'),
        (N'PB016', N'Một phần', 9000, N'Đang bán', NULL, 25, N'SP011'),
        (N'PB017', N'Một phần', 6000, N'Tạm hết', NULL, NULL, N'SP012'),
        (N'PB018', N'Một phần', 8000, N'Đang bán', NULL, 20, N'SP013'),
        (N'PB019', N'Size L', 54000, N'Tạm hết', 500, NULL, N'SP006'),
        (N'PB020', N'Size L', 57000, N'Đang bán', 500, NULL, N'SP007');

    INSERT dbo.MA_GIAM_GIA
        (MaDinhDanh, ChuoiMaSuDung, TenChuongTrinh, ThoiDiemBatDau, ThoiDiemKetThuc,
         TrangThai, LoaiGiam, GiaTriGiam, MucGiamToiDa, GiaTriDonToiThieu, GioiHanLuotDung)
    VALUES
        (N'GG001', N'PHIN10', N'Giảm 10% phin sữa và trân châu', '2026-10-01T00:00:00', '2027-01-01T00:00:00',
         N'Hoạt động', N'Phần trăm', 10, 20000, 70000, 30),
        (N'GG002', N'VANPHONG50', N'Giảm 50.000đ cho đơn trà đào văn phòng', '2026-01-01T00:00:00', '2027-01-01T00:00:00',
         N'Hoạt động', N'Số tiền', 50000, NULL, 150000, 20),
        (N'GG003', N'HE2025', N'Ưu đãi hè 2025', '2025-06-01T00:00:00', '2025-09-01T00:00:00',
         N'Ngừng hoạt động', N'Phần trăm', 15, 30000, 85000, 15),
        (N'GG004', N'LATTE15K', N'Giảm theo số tiền cho Latte', '2026-01-01T00:00:00', '2027-01-01T00:00:00',
         N'Hoạt động', N'Số tiền', 15000, NULL, 90000, 10),
        (N'GG005', N'CACAO5', N'Giảm 5% đơn cacao sữa', '2026-09-01T00:00:00', '2027-01-01T00:00:00',
         N'Hoạt động', N'Phần trăm', 5, 15000, 50000, 20);

    INSERT dbo.AP_DUNG_MA_GIAM_GIA (MaDinhDanh, MaSanPham)
    VALUES
        (N'GG001', N'SP001'), (N'GG001', N'SP009'),
        (N'GG002', N'SP005'), (N'GG002', N'SP013'),
        (N'GG003', N'SP006'), (N'GG004', N'SP003'), (N'GG005', N'SP007');

    INSERT dbo.DON_VI_GIAO_HANG (MaDonVi, TenDonVi, Email, TrangThai)
    VALUES
        (N'DV001', N'Giao nhanh Trung tâm', N'trungtam@example.invalid', N'Hoạt động'),
        (N'DV002', N'Giao hàng Bách Khoa', N'bachkhoa@example.invalid', N'Hoạt động'),
        (N'DV003', N'City Bike', N'citybike@example.invalid', N'Hoạt động'),
        (N'DV004', N'Trục giao Văn phòng', N'vanphong@example.invalid', N'Hoạt động'),
        (N'DV005', N'Đội giao Quận Tây', N'quantay@example.invalid', N'Ngừng hoạt động');

    INSERT dbo.SDT_DON_VI_GIAO_HANG (MaDonVi, SoDienThoai)
    VALUES
        (N'DV001', N'0280000101'), (N'DV001', N'0280000102'),
        (N'DV002', N'0280000201'), (N'DV003', N'0280000301'),
        (N'DV004', N'0280000401'), (N'DV005', N'0280000501');

    -- Dùng cùng đầu vào cho đơn, giỏ nguồn và dòng lịch sử. Mã GH/DH dùng cùng số.
    DECLARE @DonMau TABLE (
        MaDonHang NVARCHAR(20) NOT NULL PRIMARY KEY,
        MaDiaChi NVARCHAR(20) NOT NULL,
        ThoiDiemDat DATETIME2(0) NOT NULL,
        TrangThaiHienTai NVARCHAR(20) NOT NULL,
        PhuongThucTT NVARCHAR(20) NOT NULL,
        PhiGiaoHang DECIMAL(19,0) NOT NULL,
        MaGiamGia NVARCHAR(20) NULL,
        SoTienGiamGia DECIMAL(19,0) NOT NULL,
        MaDonVi NVARCHAR(20) NULL,
        LyDoHuy NVARCHAR(250) NULL,
        HuySauKhiGiao BIT NOT NULL
    );

    INSERT @DonMau
        (MaDonHang, MaDiaChi, ThoiDiemDat, TrangThaiHienTai, PhuongThucTT, PhiGiaoHang,
         MaGiamGia, SoTienGiamGia, MaDonVi, LyDoHuy, HuySauKhiGiao)
    VALUES
        (N'DH0001', N'DC003', '2026-11-10T10:00:00', N'Hoàn tất', N'COD', 15000,
         N'GG001', 8000, N'DV001', NULL, 0),
        (N'DH0002', N'DC005', '2026-11-10T11:00:00', N'Đã hủy', N'Trực tuyến', 12000,
         NULL, 0, N'DV001', N'Giao thất bại do khách không nhận hàng.', 1),
        (N'DH0003', N'DC006', '2026-11-11T11:05:00', N'Đã hủy', N'Trực tuyến', 15000,
         NULL, 0, N'DV002', N'Giao thất bại do không liên hệ được người nhận.', 1),
        (N'DH0004', N'DC007', '2026-11-12T09:00:00', N'Đã hủy', N'Trực tuyến', 14000,
         NULL, 0, N'DV003', N'Người nhận vắng mặt khi giao.', 1),
        (N'DH0005', N'DC003', '2026-11-13T08:30:00', N'Đã hủy', N'COD', 10000,
         NULL, 0, N'DV002', N'Khách từ chối nhận hàng khi giao.', 1),
        (N'DH0006', N'DC003', '2025-09-12T09:00:00', N'Hoàn tất', N'Trực tuyến', 12000,
         NULL, 0, N'DV003', NULL, 0),
        (N'DH0007', N'DC006', '2026-11-20T10:00:00', N'Chờ xác nhận', N'Trực tuyến', 10000,
         NULL, 0, NULL, NULL, 0),
        (N'DH0008', N'DC007', '2026-11-20T10:05:00', N'Đã xác nhận', N'COD', 10000,
         NULL, 0, NULL, NULL, 0),
        (N'DH0009', N'DC006', '2026-11-20T10:10:00', N'Đang chuẩn bị', N'COD', 11000,
         NULL, 0, N'DV002', NULL, 0),
        (N'DH0010', N'DC005', '2026-11-20T10:15:00', N'Đang giao', N'Trực tuyến', 13000,
         NULL, 0, N'DV003', NULL, 0),
        (N'DH0011', N'DC007', '2026-11-20T10:20:00', N'Đã hủy', N'COD', 10000,
         NULL, 0, NULL, N'Khách tự hủy trước xác nhận do thay đổi kế hoạch.', 0),
        (N'DH0012', N'DC002', '2026-09-15T14:00:00', N'Hoàn tất', N'Trực tuyến', 30000,
         N'GG002', 50000, N'DV004', NULL, 0),
        -- Mười đơn đặt cho văn phòng của ND001, đủ ngưỡng Vàng đề xuất.
        (N'DH0013', N'DC001', '2026-02-06T09:00:00', N'Hoàn tất', N'Trực tuyến', 18000, NULL, 0, N'DV004', NULL, 0),
        (N'DH0014', N'DC001', '2026-02-20T09:00:00', N'Hoàn tất', N'COD', 18000, NULL, 0, N'DV004', NULL, 0),
        (N'DH0015', N'DC001', '2026-04-08T09:15:00', N'Hoàn tất', N'Trực tuyến', 18000, NULL, 0, N'DV004', NULL, 0),
        (N'DH0016', N'DC001', '2026-04-17T14:00:00', N'Hoàn tất', N'COD', 18000, NULL, 0, N'DV004', NULL, 0),
        (N'DH0017', N'DC001', '2026-06-10T09:00:00', N'Hoàn tất', N'Trực tuyến', 18000, NULL, 0, N'DV004', NULL, 0),
        (N'DH0018', N'DC001', '2026-06-24T14:00:00', N'Hoàn tất', N'COD', 18000, NULL, 0, N'DV004', NULL, 0),
        (N'DH0019', N'DC001', '2026-08-12T09:00:00', N'Hoàn tất', N'Trực tuyến', 18000, NULL, 0, N'DV004', NULL, 0),
        (N'DH0020', N'DC001', '2026-09-04T09:00:00', N'Hoàn tất', N'COD', 18000, NULL, 0, N'DV004', NULL, 0),
        (N'DH0021', N'DC001', '2026-11-04T14:00:00', N'Hoàn tất', N'Trực tuyến', 18000, NULL, 0, N'DV004', NULL, 0),
        (N'DH0022', N'DC001', '2026-11-18T09:00:00', N'Hoàn tất', N'COD', 18000, NULL, 0, N'DV004', NULL, 0),
        -- Chuỗi ba tháng liên tiếp của ND004. Trước khi nâng hạng, khách ở mức Đồng.
        (N'DH0023', N'DC004', '2026-06-06T08:00:00', N'Hoàn tất', N'Trực tuyến', 10000, NULL, 0, N'DV002', NULL, 0),
        (N'DH0024', N'DC004', '2026-07-07T08:00:00', N'Hoàn tất', N'COD', 10000, NULL, 0, N'DV002', NULL, 0),
        (N'DH0025', N'DC004', '2026-08-08T08:00:00', N'Hoàn tất', N'Trực tuyến', 10000, NULL, 0, N'DV002', NULL, 0);

    DECLARE @DongMau TABLE (
        MaDonHang NVARCHAR(20) NOT NULL,
        STTDong INT NOT NULL,
        MaPhienBan NVARCHAR(20) NOT NULL,
        SoLuong INT NOT NULL,
        DonGiaLucDat DECIMAL(19,0) NOT NULL,
        GhiChuTuyChinh NVARCHAR(250) NULL,
        STTDongMuaKem INT NULL,
        PRIMARY KEY (MaDonHang, STTDong)
    );

    INSERT @DongMau (MaDonHang, STTDong, MaPhienBan, SoLuong, DonGiaLucDat, GhiChuTuyChinh, STTDongMuaKem)
    VALUES
        (N'DH0001', 1, N'PB001', 2, 35000, N'Ít đá cho cả hai ly.', NULL),
        (N'DH0001', 2, N'PB014', 2, 5000, NULL, 1),
        (N'DH0002', 1, N'PB009', 3, 45000, NULL, NULL),
        (N'DH0002', 2, N'PB018', 1, 8000, N'Topping mua riêng.', NULL),
        (N'DH0003', 1, N'PB005', 2, 49000, NULL, NULL),
        (N'DH0004', 1, N'PB011', 3, 44000, N'Giảm đường.', NULL),
        (N'DH0004', 2, N'PB015', 2, 7000, N'Topping mua riêng.', NULL),
        (N'DH0005', 1, N'PB003', 2, 29000, NULL, NULL),
        (N'DH0005', 2, N'PB014', 4, 5000, N'Hai phần cho mỗi ly.', 1),
        (N'DH0006', 1, N'PB002', 2, 42000, N'Giá mua năm 2025.', NULL),
        (N'DH0006', 2, N'PB016', 1, 9000, N'Topping mua riêng.', NULL),
        (N'DH0007', 1, N'PB007', 2, 39000, NULL, NULL),
        (N'DH0008', 1, N'PB009', 1, 45000, NULL, NULL),
        (N'DH0008', 2, N'PB014', 1, 5000, N'Topping mua riêng.', NULL),
        (N'DH0009', 1, N'PB003', 2, 29000, N'Không đường.', NULL),
        (N'DH0010', 1, N'PB005', 2, 49000, N'Latte lạnh.', NULL),
        (N'DH0010', 2, N'PB016', 2, 9000, NULL, 1),
        (N'DH0011', 1, N'PB011', 1, 44000, NULL, NULL),
        (N'DH0012', 1, N'PB010', 20, 55000, N'Đặt cho họp nhóm.', NULL),
        (N'DH0012', 2, N'PB018', 20, 8000, NULL, 1),
        (N'DH0013', 1, N'PB002', 8, 45000, NULL, NULL),
        (N'DH0014', 1, N'PB005', 8, 49000, NULL, NULL),
        (N'DH0015', 1, N'PB010', 8, 55000, NULL, NULL),
        (N'DH0016', 1, N'PB008', 8, 49000, NULL, NULL),
        (N'DH0017', 1, N'PB020', 8, 57000, NULL, NULL),
        (N'DH0018', 1, N'PB002', 8, 45000, NULL, NULL),
        (N'DH0019', 1, N'PB005', 8, 49000, NULL, NULL),
        (N'DH0020', 1, N'PB010', 8, 55000, NULL, NULL),
        (N'DH0021', 1, N'PB008', 8, 49000, NULL, NULL),
        (N'DH0022', 1, N'PB020', 8, 57000, NULL, NULL),
        (N'DH0023', 1, N'PB001', 1, 35000, NULL, NULL),
        (N'DH0024', 1, N'PB011', 1, 44000, NULL, NULL),
        (N'DH0025', 1, N'PB012', 2, 47000, NULL, NULL),
        (N'DH0025', 2, N'PB016', 2, 9000, NULL, 1);

    INSERT dbo.GIO_HANG (MaGioHang, ThoiDiemTao, ThoiDiemCapNhat, TrangThai, MaKhachHang)
    SELECT STUFF(d.MaDonHang, 1, 2, N'GH'), DATEADD(MINUTE, -30, d.ThoiDiemDat),
           d.ThoiDiemDat, N'Đã chuyển thành đơn', dc.MaKhachHang
    FROM @DonMau AS d
    JOIN dbo.DIA_CHI_NHAN_HANG AS dc ON dc.MaDiaChi = d.MaDiaChi;

    INSERT dbo.GIO_HANG (MaGioHang, ThoiDiemTao, ThoiDiemCapNhat, TrangThai, MaKhachHang)
    VALUES
        (N'GH0026', '2026-11-21T09:00:00', '2026-11-21T09:10:00', N'Đang hoạt động', N'ND009'),
        (N'GH0027', '2026-11-21T10:00:00', '2026-11-21T10:05:00', N'Đang hoạt động', N'ND008'),
        (N'GH0028', '2026-11-19T09:00:00', '2026-11-19T09:20:00', N'Đã bỏ', N'ND005');

    INSERT dbo.CHI_TIET_GIO_HANG (MaGioHang, STTDong, MaPhienBan, SoLuong, GhiChuTuyChinh, STTDongMuaKem)
    SELECT STUFF(MaDonHang, 1, 2, N'GH'), STTDong, MaPhienBan, SoLuong, GhiChuTuyChinh, STTDongMuaKem
    FROM @DongMau WHERE STTDongMuaKem IS NULL;

    INSERT dbo.CHI_TIET_GIO_HANG (MaGioHang, STTDong, MaPhienBan, SoLuong, GhiChuTuyChinh, STTDongMuaKem)
    SELECT STUFF(MaDonHang, 1, 2, N'GH'), STTDong, MaPhienBan, SoLuong, GhiChuTuyChinh, STTDongMuaKem
    FROM @DongMau WHERE STTDongMuaKem IS NOT NULL;

    INSERT dbo.CHI_TIET_GIO_HANG (MaGioHang, STTDong, MaPhienBan, SoLuong, GhiChuTuyChinh, STTDongMuaKem)
    VALUES
        (N'GH0026', 1, N'PB006', 2, N'Latte lạnh, ít đá.', NULL),
        (N'GH0027', 1, N'PB009', 2, N'Ít đường.', NULL),
        (N'GH0028', 1, N'PB003', 1, NULL, NULL);

    INSERT dbo.CHI_TIET_GIO_HANG (MaGioHang, STTDong, MaPhienBan, SoLuong, GhiChuTuyChinh, STTDongMuaKem)
    VALUES (N'GH0026', 2, N'PB016', 2, NULL, 1);

    -- Chỉ lưu mã trước. Tiền giảm được ghi sau khi trigger tính tổng từ các dòng.
    INSERT dbo.DON_HANG
        (MaDonHang, ThoiDiemDat, TrangThaiHienTai, PhuongThucTT, PhiGiaoHang, LyDoHuy,
         TenNguoiNhan, SDTNguoiNhan, SoNhaViTriNhan, DuongNhan, PhuongXaNhan, TinhThanhPhoNhan,
         MaKhachHang, MaGioHang, MaGiamGia, MaDonVi, MaVanDon)
    SELECT d.MaDonHang, d.ThoiDiemDat, d.TrangThaiHienTai, d.PhuongThucTT, d.PhiGiaoHang, d.LyDoHuy,
           dc.TenNguoiNhan, dc.SDTNhanHang, dc.SoNhaViTri, dc.Duong, dc.PhuongXa, dc.TinhThanhPho,
           dc.MaKhachHang, STUFF(d.MaDonHang, 1, 2, N'GH'), d.MaGiamGia, d.MaDonVi,
           CASE WHEN d.TrangThaiHienTai IN (N'Đang giao', N'Hoàn tất') OR d.HuySauKhiGiao = 1
                THEN CONCAT(N'VD', RIGHT(d.MaDonHang, 4)) END
    FROM @DonMau AS d
    JOIN dbo.DIA_CHI_NHAN_HANG AS dc ON dc.MaDiaChi = d.MaDiaChi;

    INSERT dbo.CHI_TIET_DON_HANG
        (MaDonHang, STTDong, MaPhienBan, SoLuong, DonGiaLucDat, GhiChuTuyChinh, STTDongMuaKem)
    SELECT MaDonHang, STTDong, MaPhienBan, SoLuong, DonGiaLucDat, GhiChuTuyChinh, STTDongMuaKem
    FROM @DongMau WHERE STTDongMuaKem IS NULL;

    INSERT dbo.CHI_TIET_DON_HANG
        (MaDonHang, STTDong, MaPhienBan, SoLuong, DonGiaLucDat, GhiChuTuyChinh, STTDongMuaKem)
    SELECT MaDonHang, STTDong, MaPhienBan, SoLuong, DonGiaLucDat, GhiChuTuyChinh, STTDongMuaKem
    FROM @DongMau WHERE STTDongMuaKem IS NOT NULL;

    UPDATE dh
    SET SoTienGiamGia = d.SoTienGiamGia
    FROM dbo.DON_HANG AS dh
    JOIN @DonMau AS d ON d.MaDonHang = dh.MaDonHang
    WHERE d.SoTienGiamGia > 0;

    -- Dựng chuỗi theo số bước. Đơn hủy trước giao dừng ở bước hai.
    -- Các mốc lần lượt là lúc đặt, +5, +10, +20 và +40 phút.
    INSERT dbo.LICH_SU_TRANG_THAI
        (MaDonHang, STTTrongDon, TrangThaiTruoc, TrangThaiSau, ThoiDiemThayDoi, GhiChu, MaNguoiDung)
    SELECT dh.MaDonHang, buoc.STTTrongDon, buoc.TrangThaiTruoc, buoc.TrangThaiSau,
           DATEADD(MINUTE, buoc.PhutSauKhiDat, dh.ThoiDiemDat),
           CASE
               WHEN buoc.TrangThaiSau = N'Đã hủy' THEN d.LyDoHuy
               WHEN buoc.TrangThaiSau = N'Hoàn tất' AND dh.PhuongThucTT = N'COD'
                   THEN N'Khách đã nhận đơn và trả đủ tiền cho tài xế.'
               WHEN buoc.TrangThaiSau = N'Hoàn tất' THEN N'Đã giao, tài xế không thu thêm tiền.'
           END,
           buoc.MaNguoiDung
    FROM @DonMau AS d
    JOIN dbo.DON_HANG AS dh ON dh.MaDonHang = d.MaDonHang
    CROSS APPLY (VALUES (
        CASE d.TrangThaiHienTai
            WHEN N'Chờ xác nhận' THEN 1
            WHEN N'Đã xác nhận' THEN 2
            WHEN N'Đang chuẩn bị' THEN 3
            WHEN N'Đang giao' THEN 4
            WHEN N'Hoàn tất' THEN 5
            WHEN N'Đã hủy' THEN CASE WHEN d.HuySauKhiGiao = 1 THEN 5 ELSE 2 END
        END
    )) AS moc(SoBuoc)
    CROSS APPLY (VALUES
        (1, NULL, N'Chờ xác nhận', 0, NULL),
        (2, N'Chờ xác nhận',
         CASE WHEN d.TrangThaiHienTai = N'Đã hủy' AND d.HuySauKhiGiao = 0 THEN N'Đã hủy' ELSE N'Đã xác nhận' END,
         5, CASE WHEN d.TrangThaiHienTai = N'Đã hủy' AND d.HuySauKhiGiao = 0 THEN dh.MaKhachHang ELSE N'ND010' END),
        (3, N'Đã xác nhận', N'Đang chuẩn bị', 10, N'ND011'),
        (4, N'Đang chuẩn bị', N'Đang giao', 20, NULL),
        (5, N'Đang giao', d.TrangThaiHienTai, 40, NULL)
    ) AS buoc(STTTrongDon, TrangThaiTruoc, TrangThaiSau, PhutSauKhiDat, MaNguoiDung)
    WHERE buoc.STTTrongDon <= moc.SoBuoc;

    -- Một lần thu thất bại trước khi thử lại thành công ở DH0006.
    INSERT dbo.GIAO_DICH_THANH_TOAN
        (MaGiaoDich, LoaiGiaoDich, PhuongThuc, SoTien, ThoiDiemKhoiTao, ThoiDiemHoanTat,
         TrangThai, MaThamChieuDoiTac, MaDonHang)
    SELECT N'GD-TF-0006', N'Thu tiền', PhuongThucTT, TongTienPhaiTra,
           DATEADD(MINUTE, 1, ThoiDiemDat), DATEADD(MINUTE, 2, ThoiDiemDat),
           N'Thất bại', N'DEMO-TF-0006', MaDonHang
    FROM dbo.DON_HANG WHERE MaDonHang = N'DH0006';

    -- Thu trực tuyến trước khi giao. COD ứng trong giai đoạn chuẩn bị (+12..14), trước bàn giao (+20).
    INSERT dbo.GIAO_DICH_THANH_TOAN
        (MaGiaoDich, LoaiGiaoDich, PhuongThuc, SoTien, ThoiDiemKhoiTao, ThoiDiemHoanTat,
         TrangThai, MaThamChieuDoiTac, MaDonHang)
    SELECT CONCAT(N'GD-THU-', RIGHT(dh.MaDonHang, 4)), N'Thu tiền',
           dh.PhuongThucTT, dh.TongTienPhaiTra,
           DATEADD(MINUTE, CASE WHEN dh.PhuongThucTT = N'COD' THEN 12 WHEN dh.MaDonHang = N'DH0006' THEN 3 ELSE 1 END, dh.ThoiDiemDat),
           DATEADD(MINUTE, CASE WHEN dh.PhuongThucTT = N'COD' THEN 14 WHEN dh.MaDonHang = N'DH0006' THEN 4 ELSE 2 END, dh.ThoiDiemDat),
           N'Thành công',
           CASE WHEN dh.PhuongThucTT = N'Trực tuyến' THEN CONCAT(N'DEMO-THU-', RIGHT(dh.MaDonHang, 4)) END,
           dh.MaDonHang
    FROM dbo.DON_HANG AS dh
    JOIN @DonMau AS d ON d.MaDonHang = dh.MaDonHang
    WHERE dh.TrangThaiHienTai IN (N'Đang giao', N'Hoàn tất') OR d.HuySauKhiGiao = 1;

    INSERT dbo.GIAO_DICH_THANH_TOAN
        (MaGiaoDich, LoaiGiaoDich, PhuongThuc, SoTien, ThoiDiemKhoiTao, TrangThai, MaThamChieuDoiTac, MaDonHang)
    SELECT N'GD-P-0007', N'Thu tiền', PhuongThucTT, TongTienPhaiTra,
           DATEADD(MINUTE, 1, ThoiDiemDat), N'Đang chờ', N'DEMO-P-0007', MaDonHang
    FROM dbo.DON_HANG WHERE MaDonHang = N'DH0007';

    -- Hoàn DH0002 thành công. DH0003 chưa khởi tạo hoàn. DH0004 thử lại sau thất bại.
    -- DH0005 giữ khoản ứng COD, không có giao dịch hoàn.
    INSERT dbo.GIAO_DICH_THANH_TOAN
        (MaGiaoDich, LoaiGiaoDich, PhuongThuc, SoTien, ThoiDiemKhoiTao, ThoiDiemHoanTat,
         TrangThai, MaThamChieuDoiTac, MaDonHang, MaGiaoDichGoc, MaQTV)
    SELECT lan.MaGiaoDich, N'Hoàn tiền', goc.PhuongThuc, goc.SoTien,
           DATEADD(MINUTE, lan.PhutKhoiTao, dh.ThoiDiemDat),
           DATEADD(MINUTE, lan.PhutHoanTat, dh.ThoiDiemDat),
           lan.TrangThai, CONCAT(N'DEMO-', lan.MaGiaoDich), goc.MaDonHang, goc.MaGiaoDich, N'ND012'
    FROM (VALUES
        (N'GD-H-0002', N'GD-THU-0002', 45, 49, N'Thành công'),
        (N'GD-HF-0004', N'GD-THU-0004', 45, 49, N'Thất bại'),
        (N'GD-HP-0004', N'GD-THU-0004', 52, NULL, N'Đang chờ')
    ) AS lan(MaGiaoDich, MaGiaoDichGoc, PhutKhoiTao, PhutHoanTat, TrangThai)
    JOIN dbo.GIAO_DICH_THANH_TOAN AS goc ON goc.MaGiaoDich = lan.MaGiaoDichGoc
    JOIN dbo.DON_HANG AS dh ON dh.MaDonHang = goc.MaDonHang;

    INSERT dbo.DANH_GIA (MaDanhGia, SoSao, NoiDung, ThoiDiemTao, TrangThai, MaKhachHang, MaDonHang, STTDong)
    SELECT mau.MaDanhGia, mau.SoSao, mau.NoiDung, DATEADD(DAY, 1, dh.ThoiDiemDat),
           mau.TrangThai, dh.MaKhachHang, dh.MaDonHang, mau.STTDong
    FROM (VALUES
        (N'DG001', N'DH0001', 1, 5, N'Ly phin sữa vừa vị và giao đúng.', N'Hiển thị'),
        (N'DG002', N'DH0001', 2, 4, N'Trân châu chia đủ hai phần.', N'Hiển thị'),
        (N'DG003', N'DH0006', 1, 4, N'Cà phê còn lạnh khi nhận.', N'Hiển thị'),
        (N'DG004', N'DH0012', 1, 5, N'Giao đủ trà cho cuộc họp.', N'Hiển thị'),
        (N'DG005', N'DH0013', 1, 5, N'Giao một lượt đủ tám ly.', N'Hiển thị'),
        (N'DG006', N'DH0025', 1, 3, N'Đánh giá đã được quản trị viên ẩn.', N'Bị ẩn')
    ) AS mau(MaDanhGia, MaDonHang, STTDong, SoSao, NoiDung, TrangThai)
    JOIN dbo.DON_HANG AS dh ON dh.MaDonHang = mau.MaDonHang;

    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0
        ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO
