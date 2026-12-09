-- GENERATED FILE: rebuild from modular sources with tools/build_sql.py.
-- SSMS: Query > SQLCMD Mode; no ProjectRoot or external SQL includes required.
-- BEGIN database/run_all.sql
-- Bản tích hợp. Chạy sau khi đủ toàn bộ các file của 2A, 2B, 2C, 3A và 3B.
-- SSMS: Query > SQLCMD Mode. Đặt ProjectRoot là đường dẫn tuyệt đối tới thư mục gói.
:setvar DatabaseName "CO2013_BTL2_Coffee_B2C"
:on error exit

-- 1A: CSDL riêng, lược đồ và trigger 2.2.2.
-- BEGIN database/schema/create_database.sql
-- Chạy qua run_1a.sql hoặc run_all.sql. Hai file đó khai báo DatabaseName.
USE master;
GO

SET IMPLICIT_TRANSACTIONS OFF;
IF @@TRANCOUNT <> 0
    THROW 51000, N'Hãy chạy script tạo CSDL trong cửa sổ mới không có giao dịch đang mở.', 1;

IF DB_ID(N'$(DatabaseName)') IS NOT NULL
    THROW 51001, N'Tên CSDL đã tồn tại. Chọn tên mới trong DatabaseName để dựng lại từ đầu.', 1;
GO

CREATE DATABASE [$(DatabaseName)];
GO

USE [$(DatabaseName)];
GO

-- END database/schema/create_database.sql

-- BEGIN database/schema/session_options.sql
-- Các tùy chọn phiên cần thiết khi tạo và cập nhật bảng có filtered index.
SET ANSI_NULLS ON;
SET ANSI_PADDING ON;
SET ANSI_WARNINGS ON;
SET ARITHABORT ON;
SET CONCAT_NULL_YIELDS_NULL ON;
SET QUOTED_IDENTIFIER ON;
SET NUMERIC_ROUNDABORT OFF;
SET NOCOUNT ON;
SET XACT_ABORT ON;
SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
GO

-- END database/schema/session_options.sql

-- BEGIN database/schema/create_tables.sql
-- Lược đồ 22 bảng. Tham chiếu dùng NO ACTION mặc định để bảo toàn lịch sử.
SET XACT_ABORT ON;
BEGIN TRANSACTION;

-- Người dùng và vai trò
CREATE TABLE dbo.NGUOI_DUNG (
    MaNguoiDung NVARCHAR(20) NOT NULL,
    Ho NVARCHAR(60) NOT NULL,
    TenGoi NVARCHAR(60) NOT NULL,
    SoDienThoai NVARCHAR(20) NOT NULL,
    Email NVARCHAR(254) NULL,
    NgaySinh DATE NULL,
    GioiTinh NVARCHAR(30) NULL,
    CONSTRAINT PK_NGUOI_DUNG PRIMARY KEY (MaNguoiDung)
);

CREATE TABLE dbo.TAI_KHOAN (
    MaTaiKhoan NVARCHAR(20) NOT NULL,
    TenDangNhap NVARCHAR(64) NOT NULL,
    MatKhauHash NVARCHAR(255) NOT NULL,
    ThoiDiemTao DATETIME2(0) NOT NULL,
    TrangThai NVARCHAR(20) NOT NULL,
    MaNguoiDung NVARCHAR(20) NOT NULL,
    CONSTRAINT PK_TAI_KHOAN PRIMARY KEY (MaTaiKhoan),
    CONSTRAINT UQ_TAI_KHOAN_TenDangNhap UNIQUE (TenDangNhap),
    CONSTRAINT UQ_TAI_KHOAN_MaNguoiDung UNIQUE (MaNguoiDung),
    CONSTRAINT FK_TAI_KHOAN_NGUOI_DUNG FOREIGN KEY (MaNguoiDung)
        REFERENCES dbo.NGUOI_DUNG (MaNguoiDung),
    CONSTRAINT CK_TAI_KHOAN_TrangThai CHECK (TrangThai IN (N'Hoạt động', N'Bị khóa'))
);

CREATE TABLE dbo.KHACH_HANG (
    MaNguoiDung NVARCHAR(20) NOT NULL,
    NgayBatDau DATE NOT NULL,
    CONSTRAINT PK_KHACH_HANG PRIMARY KEY (MaNguoiDung),
    CONSTRAINT FK_KHACH_HANG_NGUOI_DUNG FOREIGN KEY (MaNguoiDung)
        REFERENCES dbo.NGUOI_DUNG (MaNguoiDung)
);

CREATE TABLE dbo.QUAN_TRI_VIEN (
    MaNguoiDung NVARCHAR(20) NOT NULL,
    MaNhanSu NVARCHAR(20) NOT NULL,
    NgayCapQuyen DATE NOT NULL,
    TrangThaiQuyen NVARCHAR(20) NOT NULL,
    CONSTRAINT PK_QUAN_TRI_VIEN PRIMARY KEY (MaNguoiDung),
    CONSTRAINT UQ_QUAN_TRI_VIEN_MaNhanSu UNIQUE (MaNhanSu),
    CONSTRAINT FK_QUAN_TRI_VIEN_NGUOI_DUNG FOREIGN KEY (MaNguoiDung)
        REFERENCES dbo.NGUOI_DUNG (MaNguoiDung),
    CONSTRAINT CK_QUAN_TRI_VIEN_TrangThaiQuyen
        CHECK (TrangThaiQuyen IN (N'Còn hiệu lực', N'Ngừng hiệu lực'))
);

CREATE TABLE dbo.DIA_CHI_NHAN_HANG (
    MaDiaChi NVARCHAR(20) NOT NULL,
    TenNguoiNhan NVARCHAR(120) NOT NULL,
    SDTNhanHang NVARCHAR(20) NOT NULL,
    NhanDiaChi NVARCHAR(50) NOT NULL,
    SoNhaViTri NVARCHAR(120) NOT NULL,
    Duong NVARCHAR(120) NOT NULL,
    PhuongXa NVARCHAR(100) NOT NULL,
    TinhThanhPho NVARCHAR(100) NOT NULL,
    MaKhachHang NVARCHAR(20) NOT NULL,
    CONSTRAINT PK_DIA_CHI_NHAN_HANG PRIMARY KEY (MaDiaChi),
    CONSTRAINT FK_DIA_CHI_NHAN_HANG_KHACH_HANG FOREIGN KEY (MaKhachHang)
        REFERENCES dbo.KHACH_HANG (MaNguoiDung)
);

-- Danh mục và sản phẩm
CREATE TABLE dbo.DANH_MUC (
    MaDanhMuc NVARCHAR(20) NOT NULL,
    TenDanhMuc NVARCHAR(120) NOT NULL,
    MoTa NVARCHAR(500) NULL,
    MaDanhMucCha NVARCHAR(20) NULL,
    CONSTRAINT PK_DANH_MUC PRIMARY KEY (MaDanhMuc),
    CONSTRAINT FK_DANH_MUC_Cha FOREIGN KEY (MaDanhMucCha)
        REFERENCES dbo.DANH_MUC (MaDanhMuc),
    CONSTRAINT CK_DANH_MUC_KhongTuLamCha
        CHECK (MaDanhMucCha IS NULL OR MaDanhMucCha <> MaDanhMuc)
);

CREATE TABLE dbo.SAN_PHAM (
    MaSanPham NVARCHAR(20) NOT NULL,
    TenSanPham NVARCHAR(120) NOT NULL,
    MoTa NVARCHAR(500) NULL,
    TrangThaiKinhDoanh NVARCHAR(20) NOT NULL,
    MaDanhMuc NVARCHAR(20) NOT NULL,
    CONSTRAINT PK_SAN_PHAM PRIMARY KEY (MaSanPham),
    CONSTRAINT FK_SAN_PHAM_DANH_MUC FOREIGN KEY (MaDanhMuc)
        REFERENCES dbo.DANH_MUC (MaDanhMuc),
    CONSTRAINT CK_SAN_PHAM_TrangThai
        CHECK (TrangThaiKinhDoanh IN (N'Đang kinh doanh', N'Ngừng kinh doanh'))
);

CREATE TABLE dbo.HINH_ANH_SAN_PHAM (
    MaSanPham NVARCHAR(20) NOT NULL,
    URLHinhAnh NVARCHAR(400) NOT NULL,
    CONSTRAINT PK_HINH_ANH_SAN_PHAM PRIMARY KEY (MaSanPham, URLHinhAnh),
    CONSTRAINT FK_HINH_ANH_SAN_PHAM_SAN_PHAM FOREIGN KEY (MaSanPham)
        REFERENCES dbo.SAN_PHAM (MaSanPham)
);

CREATE TABLE dbo.DO_UONG_PHA_CHE (
    MaSanPham NVARCHAR(20) NOT NULL,
    HinhThucPhucVu NVARCHAR(50) NOT NULL,
    ThoiGianChuanBi SMALLINT NOT NULL,
    CONSTRAINT PK_DO_UONG_PHA_CHE PRIMARY KEY (MaSanPham),
    CONSTRAINT FK_DO_UONG_PHA_CHE_SAN_PHAM FOREIGN KEY (MaSanPham)
        REFERENCES dbo.SAN_PHAM (MaSanPham),
    CONSTRAINT CK_DO_UONG_PHA_CHE_ThoiGian CHECK (ThoiGianChuanBi >= 0)
);

CREATE TABLE dbo.TOPPING (
    MaSanPham NVARCHAR(20) NOT NULL,
    CONSTRAINT PK_TOPPING PRIMARY KEY (MaSanPham),
    CONSTRAINT FK_TOPPING_SAN_PHAM FOREIGN KEY (MaSanPham)
        REFERENCES dbo.SAN_PHAM (MaSanPham)
);

CREATE TABLE dbo.PHIEN_BAN_SAN_PHAM (
    MaPhienBan NVARCHAR(20) NOT NULL,
    TenPhienBan NVARCHAR(80) NOT NULL,
    GiaBanHienTai DECIMAL(19,0) NOT NULL,
    TrangThaiKhaDung NVARCHAR(20) NOT NULL,
    DungTichMl DECIMAL(9,2) NULL,
    KhoiLuongG DECIMAL(9,2) NULL,
    MaSanPham NVARCHAR(20) NOT NULL,
    DaXoa BIT NOT NULL CONSTRAINT DF_PHIEN_BAN_SAN_PHAM_DaXoa DEFAULT (0),
    CONSTRAINT PK_PHIEN_BAN_SAN_PHAM PRIMARY KEY (MaPhienBan),
    CONSTRAINT UQ_PHIEN_BAN_SAN_PHAM_SanPham_Ten UNIQUE (MaSanPham, TenPhienBan),
    CONSTRAINT FK_PHIEN_BAN_SAN_PHAM_SAN_PHAM FOREIGN KEY (MaSanPham)
        REFERENCES dbo.SAN_PHAM (MaSanPham),
    CONSTRAINT CK_PHIEN_BAN_SAN_PHAM_MaTen
        CHECK (LEN(LTRIM(RTRIM(MaPhienBan))) > 0 AND LEN(LTRIM(RTRIM(TenPhienBan))) > 0),
    CONSTRAINT CK_PHIEN_BAN_SAN_PHAM_Gia CHECK (GiaBanHienTai > 0),
    CONSTRAINT CK_PHIEN_BAN_SAN_PHAM_TrangThai
        CHECK (TrangThaiKhaDung IN (N'Đang bán', N'Tạm hết', N'Không khả dụng')),
    CONSTRAINT CK_PHIEN_BAN_SAN_PHAM_QuyCach
        CHECK (
            (DungTichMl IS NULL OR DungTichMl > 0)
            AND (KhoiLuongG IS NULL OR KhoiLuongG > 0)
            AND (DungTichMl IS NULL OR KhoiLuongG IS NULL)
        )
);

-- Mã giảm giá và đơn vị giao hàng
CREATE TABLE dbo.MA_GIAM_GIA (
    MaDinhDanh NVARCHAR(20) NOT NULL,
    ChuoiMaSuDung NVARCHAR(32) NOT NULL,
    TenChuongTrinh NVARCHAR(120) NOT NULL,
    ThoiDiemBatDau DATETIME2(0) NOT NULL,
    ThoiDiemKetThuc DATETIME2(0) NOT NULL,
    TrangThai NVARCHAR(20) NOT NULL,
    LoaiGiam NVARCHAR(20) NOT NULL,
    GiaTriGiam DECIMAL(19,2) NOT NULL,
    MucGiamToiDa DECIMAL(19,0) NULL,
    GiaTriDonToiThieu DECIMAL(19,0) NOT NULL,
    GioiHanLuotDung INT NOT NULL,
    CONSTRAINT PK_MA_GIAM_GIA PRIMARY KEY (MaDinhDanh),
    CONSTRAINT UQ_MA_GIAM_GIA_ChuoiMaSuDung UNIQUE (ChuoiMaSuDung),
    CONSTRAINT CK_MA_GIAM_GIA_ThoiHan CHECK (ThoiDiemBatDau < ThoiDiemKetThuc),
    CONSTRAINT CK_MA_GIAM_GIA_TrangThai CHECK (TrangThai IN (N'Hoạt động', N'Ngừng hoạt động')),
    CONSTRAINT CK_MA_GIAM_GIA_GioiHan CHECK (GiaTriDonToiThieu >= 0 AND GioiHanLuotDung > 0),
    CONSTRAINT CK_MA_GIAM_GIA_LoaiVaGiaTri CHECK (
        GiaTriGiam > 0 AND (
            (LoaiGiam = N'Số tiền' AND GiaTriGiam = ROUND(GiaTriGiam, 0) AND MucGiamToiDa IS NULL)
            OR
            (LoaiGiam = N'Phần trăm' AND GiaTriGiam <= 100 AND MucGiamToiDa IS NOT NULL AND MucGiamToiDa > 0)
        )
    )
);

CREATE TABLE dbo.AP_DUNG_MA_GIAM_GIA (
    MaDinhDanh NVARCHAR(20) NOT NULL,
    MaSanPham NVARCHAR(20) NOT NULL,
    CONSTRAINT PK_AP_DUNG_MA_GIAM_GIA PRIMARY KEY (MaDinhDanh, MaSanPham),
    CONSTRAINT FK_AP_DUNG_MA_GIAM_GIA_MA_GIAM_GIA FOREIGN KEY (MaDinhDanh)
        REFERENCES dbo.MA_GIAM_GIA (MaDinhDanh),
    CONSTRAINT FK_AP_DUNG_MA_GIAM_GIA_SAN_PHAM FOREIGN KEY (MaSanPham)
        REFERENCES dbo.SAN_PHAM (MaSanPham)
);

CREATE TABLE dbo.DON_VI_GIAO_HANG (
    MaDonVi NVARCHAR(20) NOT NULL,
    TenDonVi NVARCHAR(120) NOT NULL,
    Email NVARCHAR(254) NULL,
    TrangThai NVARCHAR(20) NOT NULL,
    CONSTRAINT PK_DON_VI_GIAO_HANG PRIMARY KEY (MaDonVi),
    CONSTRAINT CK_DON_VI_GIAO_HANG_TrangThai
        CHECK (TrangThai IN (N'Hoạt động', N'Ngừng hoạt động'))
);

CREATE TABLE dbo.SDT_DON_VI_GIAO_HANG (
    MaDonVi NVARCHAR(20) NOT NULL,
    SoDienThoai NVARCHAR(20) NOT NULL,
    CONSTRAINT PK_SDT_DON_VI_GIAO_HANG PRIMARY KEY (MaDonVi, SoDienThoai),
    CONSTRAINT FK_SDT_DON_VI_GIAO_HANG_DON_VI FOREIGN KEY (MaDonVi)
        REFERENCES dbo.DON_VI_GIAO_HANG (MaDonVi)
);

-- Giỏ và đơn hàng
CREATE TABLE dbo.GIO_HANG (
    MaGioHang NVARCHAR(20) NOT NULL,
    ThoiDiemTao DATETIME2(0) NOT NULL,
    ThoiDiemCapNhat DATETIME2(0) NOT NULL,
    TrangThai NVARCHAR(24) NOT NULL,
    MaKhachHang NVARCHAR(20) NOT NULL,
    CONSTRAINT PK_GIO_HANG PRIMARY KEY (MaGioHang),
    -- Khóa tham chiếu để khóa ngoại từ DON_HANG bảo đảm đúng chủ giỏ.
    CONSTRAINT UQ_GIO_HANG_Gio_Khach UNIQUE (MaGioHang, MaKhachHang),
    CONSTRAINT FK_GIO_HANG_KHACH_HANG FOREIGN KEY (MaKhachHang)
        REFERENCES dbo.KHACH_HANG (MaNguoiDung),
    CONSTRAINT CK_GIO_HANG_ThoiDiem CHECK (ThoiDiemCapNhat >= ThoiDiemTao),
    CONSTRAINT CK_GIO_HANG_TrangThai
        CHECK (TrangThai IN (N'Đang hoạt động', N'Đã chuyển thành đơn', N'Đã bỏ'))
);
CREATE UNIQUE INDEX UX_GIO_HANG_MotGioHoatDong
    ON dbo.GIO_HANG (MaKhachHang) WHERE TrangThai = N'Đang hoạt động';

CREATE TABLE dbo.CHI_TIET_GIO_HANG (
    MaGioHang NVARCHAR(20) NOT NULL,
    STTDong INT NOT NULL,
    SoLuong INT NOT NULL,
    GhiChuTuyChinh NVARCHAR(250) NULL,
    MaPhienBan NVARCHAR(20) NOT NULL,
    STTDongMuaKem INT NULL,
    CONSTRAINT PK_CHI_TIET_GIO_HANG PRIMARY KEY (MaGioHang, STTDong),
    CONSTRAINT FK_CHI_TIET_GIO_HANG_GIO_HANG FOREIGN KEY (MaGioHang)
        REFERENCES dbo.GIO_HANG (MaGioHang),
    CONSTRAINT FK_CHI_TIET_GIO_HANG_PHIEN_BAN FOREIGN KEY (MaPhienBan)
        REFERENCES dbo.PHIEN_BAN_SAN_PHAM (MaPhienBan),
    CONSTRAINT FK_CHI_TIET_GIO_HANG_MuaKem FOREIGN KEY (MaGioHang, STTDongMuaKem)
        REFERENCES dbo.CHI_TIET_GIO_HANG (MaGioHang, STTDong),
    CONSTRAINT CK_CHI_TIET_GIO_HANG_Dong CHECK (STTDong > 0 AND SoLuong > 0),
    CONSTRAINT CK_CHI_TIET_GIO_HANG_KhongTuKem
        CHECK (STTDongMuaKem IS NULL OR STTDongMuaKem <> STTDong)
);

CREATE TABLE dbo.DON_HANG (
    MaDonHang NVARCHAR(20) NOT NULL,
    ThoiDiemDat DATETIME2(0) NOT NULL,
    TrangThaiHienTai NVARCHAR(20) NOT NULL,
    PhuongThucTT NVARCHAR(20) NOT NULL,
    PhiGiaoHang DECIMAL(19,0) NOT NULL CONSTRAINT DF_DON_HANG_PhiGiaoHang DEFAULT (0),
    SoTienGiamGia DECIMAL(19,0) NOT NULL CONSTRAINT DF_DON_HANG_SoTienGiamGia DEFAULT (0),
    LyDoHuy NVARCHAR(250) NULL,
    GhiChuChung NVARCHAR(250) NULL,
    TenNguoiNhan NVARCHAR(120) NOT NULL,
    SDTNguoiNhan NVARCHAR(20) NOT NULL,
    SoNhaViTriNhan NVARCHAR(120) NOT NULL,
    DuongNhan NVARCHAR(120) NOT NULL,
    PhuongXaNhan NVARCHAR(100) NOT NULL,
    TinhThanhPhoNhan NVARCHAR(100) NOT NULL,
    MaKhachHang NVARCHAR(20) NOT NULL,
    MaGioHang NVARCHAR(20) NOT NULL,
    MaGiamGia NVARCHAR(20) NULL,
    MaDonVi NVARCHAR(20) NULL,
    MaVanDon NVARCHAR(40) NULL,
    TongTienHang DECIMAL(19,0) NOT NULL CONSTRAINT DF_DON_HANG_TongTienHang DEFAULT (0),
    TongTienPhaiTra DECIMAL(19,0) NOT NULL CONSTRAINT DF_DON_HANG_TongTienPhaiTra DEFAULT (0),
    SoTienGiaoDichKyVong AS CONVERT(DECIMAL(19,0), CASE WHEN PhuongThucTT = N'COD'
        THEN TongTienHang - SoTienGiamGia ELSE TongTienPhaiTra END) PERSISTED,
    CONSTRAINT PK_DON_HANG PRIMARY KEY CLUSTERED (MaDonHang),
    CONSTRAINT UQ_DON_HANG_MaGioHang UNIQUE (MaGioHang),
    CONSTRAINT UQ_DON_HANG_Don_Khach UNIQUE (MaDonHang, MaKhachHang),
    CONSTRAINT UQ_DON_HANG_Don_ThanhToan UNIQUE (MaDonHang, PhuongThucTT, SoTienGiaoDichKyVong),
    CONSTRAINT FK_DON_HANG_KHACH_HANG FOREIGN KEY (MaKhachHang)
        REFERENCES dbo.KHACH_HANG (MaNguoiDung),
    CONSTRAINT FK_DON_HANG_GIO_CHU FOREIGN KEY (MaGioHang, MaKhachHang)
        REFERENCES dbo.GIO_HANG (MaGioHang, MaKhachHang),
    CONSTRAINT FK_DON_HANG_MA_GIAM_GIA FOREIGN KEY (MaGiamGia)
        REFERENCES dbo.MA_GIAM_GIA (MaDinhDanh),
    CONSTRAINT FK_DON_HANG_DON_VI FOREIGN KEY (MaDonVi)
        REFERENCES dbo.DON_VI_GIAO_HANG (MaDonVi),
    CONSTRAINT CK_DON_HANG_TrangThai CHECK (
        TrangThaiHienTai IN (N'Chờ xác nhận', N'Đã xác nhận', N'Đang chuẩn bị', N'Đang giao', N'Hoàn tất', N'Đã hủy')
    ),
    CONSTRAINT CK_DON_HANG_PhuongThuc CHECK (PhuongThucTT IN (N'COD', N'Trực tuyến')),
    CONSTRAINT CK_DON_HANG_LyDoHuy CHECK (
        TrangThaiHienTai <> N'Đã hủy' OR NULLIF(LTRIM(RTRIM(LyDoHuy)), N'') IS NOT NULL
    ),
    CONSTRAINT CK_DON_HANG_PhanCong CHECK (
        (TrangThaiHienTai NOT IN (N'Đang giao', N'Hoàn tất') AND MaVanDon IS NULL) OR MaDonVi IS NOT NULL
    ),
    CONSTRAINT CK_DON_HANG_Tien CHECK (
        PhiGiaoHang >= 0 AND SoTienGiamGia >= 0 AND SoTienGiamGia <= TongTienHang
        AND TongTienHang >= 0 AND TongTienPhaiTra >= 0
    ),
    CONSTRAINT CK_DON_HANG_GiamGiaCoMa CHECK (SoTienGiamGia = 0 OR MaGiamGia IS NOT NULL),
    -- Đầu đơn chưa có chi tiết được phép có tổng hàng bằng 0 trong bước dựng đơn.
    CONSTRAINT CK_DON_HANG_PhaiTraDuong CHECK (
        TongTienHang = 0 OR TongTienHang + PhiGiaoHang > SoTienGiamGia
    )
);

CREATE TABLE dbo.CHI_TIET_DON_HANG (
    MaDonHang NVARCHAR(20) NOT NULL,
    STTDong INT NOT NULL,
    SoLuong INT NOT NULL,
    DonGiaLucDat DECIMAL(19,0) NOT NULL,
    GhiChuTuyChinh NVARCHAR(250) NULL,
    MaPhienBan NVARCHAR(20) NOT NULL,
    STTDongMuaKem INT NULL,
    ThanhTien DECIMAL(19,0) NOT NULL CONSTRAINT DF_CHI_TIET_DON_HANG_ThanhTien DEFAULT (0),
    CONSTRAINT PK_CHI_TIET_DON_HANG PRIMARY KEY (MaDonHang, STTDong),
    CONSTRAINT FK_CHI_TIET_DON_HANG_DON_HANG FOREIGN KEY (MaDonHang)
        REFERENCES dbo.DON_HANG (MaDonHang),
    CONSTRAINT FK_CHI_TIET_DON_HANG_PHIEN_BAN FOREIGN KEY (MaPhienBan)
        REFERENCES dbo.PHIEN_BAN_SAN_PHAM (MaPhienBan),
    CONSTRAINT FK_CHI_TIET_DON_HANG_MuaKem FOREIGN KEY (MaDonHang, STTDongMuaKem)
        REFERENCES dbo.CHI_TIET_DON_HANG (MaDonHang, STTDong),
    CONSTRAINT CK_CHI_TIET_DON_HANG_Dong CHECK (
        STTDong > 0 AND SoLuong > 0 AND DonGiaLucDat > 0 AND ThanhTien >= 0
    ),
    CONSTRAINT CK_CHI_TIET_DON_HANG_KhongTuKem
        CHECK (STTDongMuaKem IS NULL OR STTDongMuaKem <> STTDong)
);

CREATE TABLE dbo.LICH_SU_TRANG_THAI (
    MaDonHang NVARCHAR(20) NOT NULL,
    STTTrongDon INT NOT NULL,
    TrangThaiTruoc NVARCHAR(20) NULL,
    TrangThaiSau NVARCHAR(20) NOT NULL,
    ThoiDiemThayDoi DATETIME2(0) NOT NULL,
    GhiChu NVARCHAR(250) NULL,
    MaNguoiDung NVARCHAR(20) NULL,
    CONSTRAINT PK_LICH_SU_TRANG_THAI PRIMARY KEY (MaDonHang, STTTrongDon),
    CONSTRAINT FK_LICH_SU_TRANG_THAI_DON_HANG FOREIGN KEY (MaDonHang)
        REFERENCES dbo.DON_HANG (MaDonHang),
    CONSTRAINT FK_LICH_SU_TRANG_THAI_NGUOI_DUNG FOREIGN KEY (MaNguoiDung)
        REFERENCES dbo.NGUOI_DUNG (MaNguoiDung),
    CONSTRAINT CK_LICH_SU_TRANG_THAI_Buoc CHECK (
        (STTTrongDon = 1 AND TrangThaiTruoc IS NULL AND TrangThaiSau = N'Chờ xác nhận')
        OR (
            STTTrongDon > 1 AND TrangThaiTruoc IS NOT NULL AND (
                (TrangThaiTruoc = N'Chờ xác nhận' AND TrangThaiSau IN (N'Đã xác nhận', N'Đã hủy'))
                OR (TrangThaiTruoc = N'Đã xác nhận' AND TrangThaiSau IN (N'Đang chuẩn bị', N'Đã hủy'))
                OR (TrangThaiTruoc = N'Đang chuẩn bị' AND TrangThaiSau = N'Đang giao')
                OR (TrangThaiTruoc = N'Đang giao' AND TrangThaiSau IN (N'Hoàn tất', N'Đã hủy'))
            )
        )
    )
);
CREATE UNIQUE INDEX UX_LICH_SU_TRANG_THAI_MotLanGiao
    ON dbo.LICH_SU_TRANG_THAI (MaDonHang) WHERE TrangThaiSau = N'Đang giao';

CREATE TABLE dbo.GIAO_DICH_THANH_TOAN (
    MaGiaoDich NVARCHAR(20) NOT NULL,
    LoaiGiaoDich NVARCHAR(20) NOT NULL,
    PhuongThuc NVARCHAR(20) NOT NULL,
    SoTien DECIMAL(19,0) NOT NULL,
    ThoiDiemKhoiTao DATETIME2(0) NOT NULL,
    ThoiDiemHoanTat DATETIME2(0) NULL,
    TrangThai NVARCHAR(20) NOT NULL,
    MaThamChieuDoiTac NVARCHAR(80) NULL,
    MaDonHang NVARCHAR(20) NOT NULL,
    MaGiaoDichGoc NVARCHAR(20) NULL,
    MaQTV NVARCHAR(20) NULL,
    CONSTRAINT PK_GIAO_DICH_THANH_TOAN PRIMARY KEY (MaGiaoDich),
    CONSTRAINT UQ_GIAO_DICH_THANH_TOAN_Don_GiaoDich UNIQUE (MaDonHang, MaGiaoDich),
    -- COD ghi tiền món sau giảm. Trực tuyến ghi đủ tổng khách phải trả.
    CONSTRAINT FK_GIAO_DICH_THANH_TOAN_DON_HANG FOREIGN KEY (MaDonHang, PhuongThuc, SoTien)
        REFERENCES dbo.DON_HANG (MaDonHang, PhuongThucTT, SoTienGiaoDichKyVong),
    CONSTRAINT FK_GIAO_DICH_THANH_TOAN_Goc FOREIGN KEY (MaDonHang, MaGiaoDichGoc)
        REFERENCES dbo.GIAO_DICH_THANH_TOAN (MaDonHang, MaGiaoDich),
    CONSTRAINT FK_GIAO_DICH_THANH_TOAN_QTV FOREIGN KEY (MaQTV)
        REFERENCES dbo.QUAN_TRI_VIEN (MaNguoiDung),
    CONSTRAINT CK_GIAO_DICH_THANH_TOAN_SoTien CHECK (SoTien > 0),
    CONSTRAINT CK_GIAO_DICH_THANH_TOAN_TrangThai CHECK (TrangThai IN (N'Đang chờ', N'Thành công', N'Thất bại')),
    CONSTRAINT CK_GIAO_DICH_THANH_TOAN_ThoiDiem CHECK (
        ThoiDiemHoanTat IS NULL OR (TrangThai <> N'Đang chờ' AND ThoiDiemHoanTat >= ThoiDiemKhoiTao)
    ),
    CONSTRAINT CK_GIAO_DICH_THANH_TOAN_LoaiVaGoc CHECK (
        (LoaiGiaoDich = N'Thu tiền' AND MaGiaoDichGoc IS NULL)
        OR (
            LoaiGiaoDich = N'Hoàn tiền' AND PhuongThuc = N'Trực tuyến'
            AND MaGiaoDichGoc IS NOT NULL AND MaGiaoDichGoc <> MaGiaoDich AND MaQTV IS NOT NULL
        )
    )
);
-- Chỉ thử lại sau thất bại. Một lần chờ hoặc thành công giữ cùng một suất.
CREATE UNIQUE INDEX UX_GIAO_DICH_THANH_TOAN_ThuChuaThatBai
    ON dbo.GIAO_DICH_THANH_TOAN (MaDonHang)
    WHERE LoaiGiaoDich = N'Thu tiền' AND TrangThai IN (N'Đang chờ', N'Thành công');
CREATE UNIQUE INDEX UX_GIAO_DICH_THANH_TOAN_HoanChuaThatBai
    ON dbo.GIAO_DICH_THANH_TOAN (MaGiaoDichGoc)
    WHERE LoaiGiaoDich = N'Hoàn tiền' AND TrangThai IN (N'Đang chờ', N'Thành công');

-- Một mã tham chiếu không NULL duy nhất trong mỗi kênh thanh toán.
-- Mô hình hiện không có mã nhà cung cấp; nếu thêm nhiều cổng cần mở rộng namespace.
CREATE UNIQUE INDEX UX_GIAO_DICH_THANH_TOAN_ThamChieu
    ON dbo.GIAO_DICH_THANH_TOAN (PhuongThuc, MaThamChieuDoiTac)
    WHERE MaThamChieuDoiTac IS NOT NULL;

CREATE TABLE dbo.DANH_GIA (
    MaDanhGia NVARCHAR(20) NOT NULL,
    SoSao TINYINT NOT NULL,
    NoiDung NVARCHAR(1000) NULL,
    ThoiDiemTao DATETIME2(0) NOT NULL,
    TrangThai NVARCHAR(20) NOT NULL,
    MaKhachHang NVARCHAR(20) NOT NULL,
    MaDonHang NVARCHAR(20) NOT NULL,
    STTDong INT NOT NULL,
    CONSTRAINT PK_DANH_GIA PRIMARY KEY (MaDanhGia),
    CONSTRAINT UQ_DANH_GIA_Don_Dong UNIQUE (MaDonHang, STTDong),
    CONSTRAINT FK_DANH_GIA_KHACH_HANG FOREIGN KEY (MaKhachHang)
        REFERENCES dbo.KHACH_HANG (MaNguoiDung),
    CONSTRAINT FK_DANH_GIA_DON_CHU FOREIGN KEY (MaDonHang, MaKhachHang)
        REFERENCES dbo.DON_HANG (MaDonHang, MaKhachHang),
    CONSTRAINT FK_DANH_GIA_CHI_TIET FOREIGN KEY (MaDonHang, STTDong)
        REFERENCES dbo.CHI_TIET_DON_HANG (MaDonHang, STTDong),
    CONSTRAINT CK_DANH_GIA_SoSao CHECK (SoSao BETWEEN 1 AND 5),
    CONSTRAINT CK_DANH_GIA_TrangThai CHECK (TrangThai IN (N'Hiển thị', N'Bị ẩn'))
);

COMMIT TRANSACTION;
GO

-- END database/schema/create_tables.sql

-- BEGIN database/triggers/derived/trg_ctdh_tinhtien.sql
CREATE OR ALTER TRIGGER dbo.trg_CTDH_TinhTien
ON dbo.CHI_TIET_DON_HANG
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    -- UPDATE ThanhTien bên dưới có thể gọi lại trigger nếu bật đệ quy trực tiếp.
    IF TRIGGER_NESTLEVEL(OBJECT_ID(N'dbo.trg_CTDH_TinhTien'), 'AFTER', 'DML') > 1
        RETURN;

    DECLARE @DonBiTacDong TABLE (MaDonHang NVARCHAR(20) NOT NULL PRIMARY KEY);
    INSERT INTO @DonBiTacDong (MaDonHang)
    SELECT MaDonHang FROM inserted
    UNION
    SELECT MaDonHang FROM deleted;

    IF NOT EXISTS (SELECT 1 FROM @DonBiTacDong)
        RETURN;

    -- Các giao dịch tính tiền cho cùng đơn phải đi qua cùng khóa đầu đơn.
    -- Dùng khóa cụm để khóa cùng bản ghi với thao tác cập nhật phí hoặc tiền giảm.
    DECLARE @SoDon BIGINT;
    SELECT @SoDon = COUNT_BIG(*)
    FROM @DonBiTacDong AS d
    JOIN dbo.DON_HANG AS dh WITH (UPDLOCK, HOLDLOCK, INDEX(PK_DON_HANG))
      ON dh.MaDonHang = d.MaDonHang;

    IF @SoDon = 0
        RETURN;

    -- 1. Tính thành tiền của mọi dòng mới hoặc sửa trước khi cộng.
    UPDATE ct
    SET ThanhTien = ct.SoLuong * ct.DonGiaLucDat
    FROM dbo.CHI_TIET_DON_HANG AS ct
    JOIN inserted AS i ON i.MaDonHang = ct.MaDonHang AND i.STTDong = ct.STTDong
    WHERE ct.ThanhTien <> ct.SoLuong * ct.DonGiaLucDat;

    -- 2. Cộng theo đơn từ dữ liệu hiện hành. Dùng cả mã cũ lẫn mã mới khi chuyển dòng.
    -- LEFT JOIN giữ đơn vừa mất dòng cuối. Đọc bằng khóa để nhất quán cả khi bật RCSI.
    ;WITH TongTheoDon AS (
        SELECT d.MaDonHang, COALESCE(SUM(ct.ThanhTien), 0) AS TongTienHang
        FROM @DonBiTacDong AS d
        LEFT JOIN dbo.CHI_TIET_DON_HANG AS ct WITH (READCOMMITTEDLOCK)
          ON ct.MaDonHang = d.MaDonHang
        GROUP BY d.MaDonHang
    )
    -- 3. Dùng tổng vừa tính để ghi hai tổng trong cùng UPDATE.
    UPDATE dh
    SET TongTienHang = t.TongTienHang,
        TongTienPhaiTra = t.TongTienHang + dh.PhiGiaoHang - dh.SoTienGiamGia
    FROM dbo.DON_HANG AS dh
    JOIN TongTheoDon AS t ON t.MaDonHang = dh.MaDonHang
    WHERE dh.TongTienHang <> t.TongTienHang
       OR dh.TongTienPhaiTra <> t.TongTienHang + dh.PhiGiaoHang - dh.SoTienGiamGia;
END;
GO

-- END database/triggers/derived/trg_ctdh_tinhtien.sql

-- BEGIN database/triggers/derived/trg_dh_tinhphaitra.sql
CREATE OR ALTER TRIGGER dbo.trg_DH_TinhPhaiTra
ON dbo.DON_HANG
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF TRIGGER_NESTLEVEL(OBJECT_ID(N'dbo.trg_DH_TinhPhaiTra'), 'AFTER', 'DML') > 1
        RETURN;
    IF NOT (UPDATE(PhiGiaoHang) OR UPDATE(SoTienGiamGia)
        OR UPDATE(TongTienHang) OR UPDATE(TongTienPhaiTra))
        RETURN;

    -- Khóa ngoại COD bảo vệ khoản ứng. Bảo vệ thêm phí giao và các khoản đã chốt.
    IF EXISTS (
        SELECT 1
        FROM inserted AS i
        JOIN deleted AS d ON d.MaDonHang = i.MaDonHang
        JOIN dbo.GIAO_DICH_THANH_TOAN AS gd WITH (UPDLOCK, HOLDLOCK) ON gd.MaDonHang = i.MaDonHang
        WHERE d.PhuongThucTT = N'COD'
          AND (i.PhiGiaoHang <> d.PhiGiaoHang OR i.SoTienGiamGia <> d.SoTienGiamGia
               OR i.TongTienHang <> d.TongTienHang OR i.TongTienPhaiTra <> d.TongTienPhaiTra)
    )
        THROW 51609, N'Không thể đổi các khoản tiền của đơn COD đã có giao dịch.', 1;

    -- Không tin giá trị tổng được nhập trực tiếp: luôn đối chiếu chi tiết thực tế.
    -- Trigger CTDH đã cập nhật đúng cả hai tổng; WHERE tránh ghi lặp nếu đã khớp.
    UPDATE dh
    SET TongTienHang = t.TongHang,
        TongTienPhaiTra = t.TongHang + dh.PhiGiaoHang - dh.SoTienGiamGia
    FROM dbo.DON_HANG AS dh
    JOIN inserted AS i ON i.MaDonHang = dh.MaDonHang
    CROSS APPLY (
        SELECT COALESCE(SUM(ct.ThanhTien), 0) AS TongHang
        FROM dbo.CHI_TIET_DON_HANG AS ct WITH (READCOMMITTEDLOCK)
        WHERE ct.MaDonHang = dh.MaDonHang
    ) AS t
    WHERE dh.TongTienHang <> t.TongHang
       OR dh.TongTienPhaiTra <> t.TongHang + dh.PhiGiaoHang - dh.SoTienGiamGia;
END;
GO

-- END database/triggers/derived/trg_dh_tinhphaitra.sql

-- BEGIN database/triggers/business/trg_1a_semantic.sql
-- Ràng buộc liên bảng bổ sung cho 1.1; không thay thế trigger CTDH của 2B.
CREATE OR ALTER TRIGGER dbo.trg_PB_QuyCach
ON dbo.PHIEN_BAN_SAN_PHAM
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (
        SELECT 1 FROM inserted AS i
        LEFT JOIN dbo.DO_UONG_PHA_CHE AS d ON d.MaSanPham = i.MaSanPham
        LEFT JOIN dbo.TOPPING AS t ON t.MaSanPham = i.MaSanPham
        WHERE NOT ((d.MaSanPham IS NOT NULL AND t.MaSanPham IS NULL
                    AND i.DungTichMl IS NOT NULL AND i.KhoiLuongG IS NULL)
                OR (t.MaSanPham IS NOT NULL AND d.MaSanPham IS NULL AND i.DungTichMl IS NULL))
    ) THROW 51601, N'SC04: Phiên bản đồ uống cần dung tích; topping không có dung tích; sản phẩm phải có đúng một loại.', 1;
END;
GO

CREATE OR ALTER TRIGGER dbo.trg_DM_KhongChuTrinh
ON dbo.DANH_MUC
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT UPDATE(MaDanhMucCha) RETURN;
    DECLARE @GioiHan BIGINT;
    SELECT @GioiHan = COUNT_BIG(*) FROM dbo.DANH_MUC WITH (UPDLOCK, HOLDLOCK);
    DECLARE @Nut TABLE (Goc NVARCHAR(20) PRIMARY KEY, HienTai NVARCHAR(20) NOT NULL);
    INSERT @Nut SELECT MaDanhMuc, MaDanhMucCha FROM inserted WHERE MaDanhMucCha IS NOT NULL;
    WHILE EXISTS (SELECT 1 FROM @Nut)
    BEGIN
        IF @GioiHan <= 0 OR EXISTS (SELECT 1 FROM @Nut WHERE Goc = HienTai)
            THROW 51602, N'SC05: Phân cấp danh mục không được có chu trình.', 1;
        DELETE n FROM @Nut AS n JOIN dbo.DANH_MUC AS d ON d.MaDanhMuc = n.HienTai
        WHERE d.MaDanhMucCha IS NULL;
        UPDATE n SET HienTai = d.MaDanhMucCha
        FROM @Nut AS n JOIN dbo.DANH_MUC AS d ON d.MaDanhMuc = n.HienTai;
        SET @GioiHan -= 1;
    END;
END;
GO

CREATE OR ALTER TRIGGER dbo.trg_CTGH_MuaKem
ON dbo.CHI_TIET_GIO_HANG
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (
        SELECT 1 FROM dbo.CHI_TIET_GIO_HANG AS c
        JOIN dbo.CHI_TIET_GIO_HANG AS p ON p.MaGioHang = c.MaGioHang AND p.STTDong = c.STTDongMuaKem
        JOIN dbo.PHIEN_BAN_SAN_PHAM AS vc ON vc.MaPhienBan = c.MaPhienBan
        JOIN dbo.PHIEN_BAN_SAN_PHAM AS vp ON vp.MaPhienBan = p.MaPhienBan
        LEFT JOIN dbo.TOPPING AS t ON t.MaSanPham = vc.MaSanPham
        LEFT JOIN dbo.DO_UONG_PHA_CHE AS d ON d.MaSanPham = vp.MaSanPham
        WHERE c.MaGioHang IN (SELECT MaGioHang FROM inserted UNION SELECT MaGioHang FROM deleted)
          AND (t.MaSanPham IS NULL OR d.MaSanPham IS NULL OR p.STTDongMuaKem IS NOT NULL
               OR c.SoLuong % NULLIF(p.SoLuong,0) <> 0)
    ) THROW 51603, N'SC21: Topping mua kèm phải gắn vào đồ uống cùng giỏ và số phần chia hết cho số ly.', 1;
END;
GO

CREATE OR ALTER TRIGGER dbo.trg_LSTT_Chuoi
ON dbo.LICH_SU_TRANG_THAI
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    -- Chỉ kiểm tra chuỗi hiện có; đầu đơn và bản ghi lịch sử được đồng bộ trong giao dịch nghiệp vụ.
    IF EXISTS (
        SELECT 1 FROM dbo.LICH_SU_TRANG_THAI AS h
        JOIN dbo.DON_HANG AS dh ON dh.MaDonHang = h.MaDonHang
        LEFT JOIN dbo.LICH_SU_TRANG_THAI AS p ON p.MaDonHang = h.MaDonHang AND p.STTTrongDon = h.STTTrongDon - 1
        WHERE h.MaDonHang IN (SELECT MaDonHang FROM inserted UNION SELECT MaDonHang FROM deleted)
          AND (h.ThoiDiemThayDoi < dh.ThoiDiemDat OR (h.STTTrongDon > 1 AND
             (p.STTTrongDon IS NULL OR h.TrangThaiTruoc <> p.TrangThaiSau OR h.ThoiDiemThayDoi < p.ThoiDiemThayDoi)))
    ) THROW 51604, N'SC13/SC14: Lịch sử phải liên tiếp, nối đúng trạng thái và không lùi thời gian.', 1;
END;
GO

CREATE OR ALTER TRIGGER dbo.trg_GD_HoanGoc
ON dbo.GIAO_DICH_THANH_TOAN
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (
        SELECT 1 FROM dbo.GIAO_DICH_THANH_TOAN AS h
        JOIN dbo.GIAO_DICH_THANH_TOAN AS g ON g.MaGiaoDich = h.MaGiaoDichGoc
        JOIN dbo.DON_HANG AS d ON d.MaDonHang = h.MaDonHang
        WHERE h.LoaiGiaoDich = N'Hoàn tiền'
          AND h.MaDonHang IN (SELECT MaDonHang FROM inserted UNION SELECT MaDonHang FROM deleted)
          AND (g.LoaiGiaoDich <> N'Thu tiền' OR g.TrangThai <> N'Thành công' OR g.PhuongThuc <> N'Trực tuyến'
               OR d.TrangThaiHienTai <> N'Đã hủy' OR g.ThoiDiemHoanTat IS NULL
               OR h.ThoiDiemKhoiTao < g.ThoiDiemHoanTat
               OR NOT EXISTS (SELECT 1 FROM dbo.LICH_SU_TRANG_THAI AS ls WHERE ls.MaDonHang=d.MaDonHang
                   AND ls.TrangThaiSau=N'Đã hủy' AND ls.ThoiDiemThayDoi<=h.ThoiDiemKhoiTao))
    ) THROW 51605, N'SC16: Hoàn tiền chỉ cho đơn đã hủy, tham chiếu lần thu trực tuyến thành công trước đó.', 1;
END;
GO

CREATE OR ALTER TRIGGER dbo.trg_DG_SauMua
ON dbo.DANH_GIA
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (
        SELECT 1 FROM inserted AS i
        JOIN dbo.DON_HANG AS d ON d.MaDonHang = i.MaDonHang
        WHERE d.TrangThaiHienTai <> N'Hoàn tất' OR NOT EXISTS (
            SELECT 1 FROM dbo.LICH_SU_TRANG_THAI AS h
            WHERE h.MaDonHang = i.MaDonHang AND h.TrangThaiSau = N'Hoàn tất'
                AND h.ThoiDiemThayDoi <= i.ThoiDiemTao)
    ) THROW 51606, N'SC19: Chỉ đánh giá đơn hoàn tất và sau thời điểm hoàn tất.', 1;
END;
GO

-- Kiểm tra khi ghi khoản giảm đã tính. Khoản 0 ở bước dựng đơn vẫn được phép;
-- không áp hồi tố điều kiện cấu hình mới lên đơn cũ khi chỉ đọc hoặc đổi trạng thái.
CREATE OR ALTER TRIGGER dbo.trg_DH_MaGiamGia
ON dbo.DON_HANG
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT (UPDATE(SoTienGiamGia) OR UPDATE(MaGiamGia) OR UPDATE(ThoiDiemDat)
         OR UPDATE(TrangThaiHienTai)) RETURN;
    DECLARE @Ma TABLE (MaDinhDanh NVARCHAR(20) PRIMARY KEY);
    INSERT @Ma SELECT MaGiamGia FROM inserted WHERE MaGiamGia IS NOT NULL
        UNION SELECT MaGiamGia FROM deleted WHERE MaGiamGia IS NOT NULL;
    DECLARE @So BIGINT;
    SELECT @So = COUNT_BIG(*) FROM dbo.MA_GIAM_GIA AS m WITH (UPDLOCK,HOLDLOCK)
        JOIN @Ma AS a ON a.MaDinhDanh = m.MaDinhDanh;
    IF EXISTS (
        SELECT 1 FROM @Ma AS a JOIN dbo.MA_GIAM_GIA AS m ON m.MaDinhDanh=a.MaDinhDanh
        WHERE (SELECT COUNT_BIG(*) FROM dbo.DON_HANG AS d WITH (READCOMMITTEDLOCK)
               WHERE d.MaGiamGia=a.MaDinhDanh AND d.TrangThaiHienTai<>N'Đã hủy') > m.GioiHanLuotDung
    ) THROW 51607, N'SC10: Vượt giới hạn lượt sử dụng mã giảm giá.', 1;

    IF NOT (UPDATE(SoTienGiamGia) OR UPDATE(MaGiamGia) OR UPDATE(ThoiDiemDat)) RETURN;
    IF EXISTS (
        SELECT 1 FROM inserted AS i
        JOIN dbo.MA_GIAM_GIA AS m ON m.MaDinhDanh=i.MaGiamGia
        LEFT JOIN deleted AS o ON o.MaDonHang=i.MaDonHang
        CROSS APPLY (VALUES (ROUND(i.TongTienHang * m.GiaTriGiam / 100, 0))) AS v(TienPhanTram)
        WHERE i.SoTienGiamGia > 0
          AND (o.MaDonHang IS NULL OR o.SoTienGiamGia<>i.SoTienGiamGia
               OR ISNULL(o.MaGiamGia,N'')<>ISNULL(i.MaGiamGia,N'') OR o.ThoiDiemDat<>i.ThoiDiemDat)
          AND (m.TrangThai<>N'Hoạt động' OR i.ThoiDiemDat<m.ThoiDiemBatDau OR i.ThoiDiemDat>=m.ThoiDiemKetThuc
               OR i.TongTienHang<m.GiaTriDonToiThieu
               OR i.SoTienGiamGia<>CASE WHEN m.LoaiGiam=N'Số tiền' THEN
                      CASE WHEN m.GiaTriGiam>i.TongTienHang THEN i.TongTienHang ELSE m.GiaTriGiam END
                    WHEN v.TienPhanTram>m.MucGiamToiDa THEN m.MucGiamToiDa ELSE v.TienPhanTram END
               OR EXISTS (SELECT 1 FROM dbo.CHI_TIET_DON_HANG AS c
                      JOIN dbo.PHIEN_BAN_SAN_PHAM AS p ON p.MaPhienBan=c.MaPhienBan
                      WHERE c.MaDonHang=i.MaDonHang AND NOT EXISTS
                          (SELECT 1 FROM dbo.AP_DUNG_MA_GIAM_GIA AS a WHERE a.MaDinhDanh=i.MaGiamGia AND a.MaSanPham=p.MaSanPham)))
    ) THROW 51608, N'SC08/SC09: Mã giảm không hợp lệ về thời gian, phạm vi, giá trị tối thiểu hoặc số tiền giảm.', 1;
END;
GO

CREATE OR ALTER TRIGGER dbo.trg_MGG_GioiHan
ON dbo.MA_GIAM_GIA
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT UPDATE(GioiHanLuotDung) RETURN;
    IF EXISTS (SELECT 1 FROM inserted AS i
       WHERE (SELECT COUNT_BIG(*) FROM dbo.DON_HANG AS d WITH (READCOMMITTEDLOCK)
              WHERE d.MaGiamGia=i.MaDinhDanh AND d.TrangThaiHienTai<>N'Đã hủy') > i.GioiHanLuotDung)
       THROW 51607, N'SC10: Không thể hạ giới hạn thấp hơn số lượt đã dùng.', 1;
END;
GO

-- END database/triggers/business/trg_1a_semantic.sql


-- 2B: Trigger SC21 phải có trước khi nạp seed.
-- BEGIN database/triggers/business/trg_ctdh_muakem.sql
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

CREATE OR ALTER VIEW dbo.vw_ViPhamMuaKem
AS
SELECT
    con.MaDonHang,
    con.STTDong AS STTDongTopping,
    cha.STTDong AS STTDongDoUong,
    con.MaPhienBan AS MaPhienBanTopping,
    cha.MaPhienBan AS MaPhienBanDoUong,
    con.SoLuong AS SoPhan,
    cha.SoLuong AS SoLy,
    loi.MaLoi,
    CASE loi.MaLoi
        WHEN 53001 THEN CONCAT(N'Đơn ', con.MaDonHang, N', dòng ', con.STTDong, N': ''',
                               spCon.TenSanPham, N''' không phải topping nên không thể mua kèm dòng ',
                               cha.STTDong, N'.')
        WHEN 53002 THEN CONCAT(N'Đơn ', con.MaDonHang, N', dòng ', con.STTDong,
                               N': topping chỉ được mua kèm đồ uống pha chế, nhưng dòng ',
                               cha.STTDong, N' là ''', spCha.TenSanPham, N'''.')
        ELSE CONCAT(N'Đơn ', con.MaDonHang, N', dòng ', con.STTDong, N': ', con.SoLuong, N' phần ''',
                    spCon.TenSanPham, N''' không chia hết cho ', cha.SoLuong, N' ly của dòng ',
                    cha.STTDong, N'.')
    END AS ThongBao
FROM dbo.CHI_TIET_DON_HANG AS con
JOIN dbo.CHI_TIET_DON_HANG AS cha
    ON cha.MaDonHang = con.MaDonHang AND cha.STTDong = con.STTDongMuaKem
JOIN dbo.PHIEN_BAN_SAN_PHAM AS pbCon ON pbCon.MaPhienBan = con.MaPhienBan
JOIN dbo.PHIEN_BAN_SAN_PHAM AS pbCha ON pbCha.MaPhienBan = cha.MaPhienBan
JOIN dbo.SAN_PHAM AS spCon ON spCon.MaSanPham = pbCon.MaSanPham
JOIN dbo.SAN_PHAM AS spCha ON spCha.MaSanPham = pbCha.MaSanPham
LEFT JOIN dbo.TOPPING AS tp ON tp.MaSanPham = pbCon.MaSanPham
LEFT JOIN dbo.DO_UONG_PHA_CHE AS du ON du.MaSanPham = pbCha.MaSanPham
CROSS APPLY (VALUES (
    CASE
        WHEN tp.MaSanPham IS NULL THEN 53001
        WHEN du.MaSanPham IS NULL THEN 53002
        WHEN con.SoLuong % cha.SoLuong <> 0 THEN 53003
    END
)) AS loi(MaLoi)
WHERE loi.MaLoi IS NOT NULL;
GO

CREATE OR ALTER TRIGGER dbo.trg_CTDH_MuaKem
ON dbo.CHI_TIET_DON_HANG
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM inserted)
        RETURN;

    IF EXISTS (SELECT 1 FROM deleted)
       AND NOT (UPDATE(MaDonHang) OR UPDATE(STTDong) OR UPDATE(MaPhienBan)
                OR UPDATE(SoLuong) OR UPDATE(STTDongMuaKem))
        RETURN;

    DECLARE @MaLoi INT, @ThongBao NVARCHAR(2048);

    SELECT TOP (1) @MaLoi = v.MaLoi, @ThongBao = v.ThongBao
    FROM dbo.vw_ViPhamMuaKem AS v
    WHERE EXISTS (
        SELECT 1 FROM inserted AS i
        WHERE i.MaDonHang = v.MaDonHang
          AND (i.STTDong = v.STTDongTopping OR i.STTDong = v.STTDongDoUong)
    )
    ORDER BY v.MaDonHang, v.STTDongTopping, v.MaLoi;

    IF @MaLoi IS NOT NULL
        THROW @MaLoi, @ThongBao, 1;
END;
GO

EXEC sys.sp_settriggerorder @triggername = N'dbo.trg_CTDH_MuaKem', @order = N'First', @stmttype = N'INSERT';
EXEC sys.sp_settriggerorder @triggername = N'dbo.trg_CTDH_MuaKem', @order = N'First', @stmttype = N'UPDATE';
GO

CREATE OR ALTER TRIGGER dbo.trg_PB_MuaKem
ON dbo.PHIEN_BAN_SAN_PHAM
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT UPDATE(MaSanPham)
        RETURN;

    DECLARE @MaPhienBan NVARCHAR(20), @ThongBao NVARCHAR(2048);

    SELECT TOP (1) @MaPhienBan = cu.MaPhienBan, @ThongBao = v.ThongBao
    FROM inserted AS moi
    JOIN deleted AS cu ON cu.MaPhienBan = moi.MaPhienBan
    JOIN dbo.vw_ViPhamMuaKem AS v
        ON v.MaPhienBanTopping = cu.MaPhienBan OR v.MaPhienBanDoUong = cu.MaPhienBan
    WHERE moi.MaSanPham <> cu.MaSanPham
    ORDER BY v.MaDonHang, v.STTDongTopping, v.MaLoi;

    IF @MaPhienBan IS NOT NULL
    BEGIN
        SET @ThongBao = CONCAT(N'Không thể chuyển phiên bản ', @MaPhienBan,
                               N' sang sản phẩm khác vì sẽ làm sai dòng mua kèm. ', @ThongBao);
        THROW 53004, @ThongBao, 1;
    END;
END;
GO

-- END database/triggers/business/trg_ctdh_muakem.sql

GO
-- BEGIN database/seed/seed_data.sql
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
        (N'DV001', N'GrabFood', N'grabfood@example.invalid', N'Hoạt động'),
        (N'DV002', N'beFood', N'befood@example.invalid', N'Hoạt động'),
        (N'DV003', N'ShopeeFood', N'shopeefood@example.invalid', N'Hoạt động'),
        (N'DV004', N'Green SM Food', N'greensmfood@example.invalid', N'Hoạt động'),
        (N'DV005', N'Ahamove', N'ahamove@example.invalid', N'Ngừng hoạt động');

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
           dh.PhuongThucTT, dh.SoTienGiaoDichKyVong,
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

-- END database/seed/seed_data.sql


-- Hàm của 2C và 3B, procedure của 2A, 3A và 2B.
-- BEGIN database/functions/fn1/fn_tinhtruocdonhang.sql
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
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

-- END database/functions/fn1/fn_tinhtruocdonhang.sql

GO
-- BEGIN database/functions/fn2/fn_sotienconphaihoan.sql
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

CREATE OR ALTER FUNCTION dbo.fn_SoTienConPhaiHoan
(
    @MaDonHang NVARCHAR(MAX)
)
RETURNS DECIMAL(19,0)
AS
BEGIN
    SET @MaDonHang = LTRIM(RTRIM(@MaDonHang));
    IF NULLIF(@MaDonHang, N'') IS NULL OR DATALENGTH(@MaDonHang) > 40
        RETURN -1;

    DECLARE @TrangThaiHienTai NVARCHAR(20);
    SELECT @TrangThaiHienTai = TrangThaiHienTai
    FROM dbo.DON_HANG
    WHERE MaDonHang = @MaDonHang;

    IF @TrangThaiHienTai IS NULL
        RETURN -1;

    IF @TrangThaiHienTai <> N'Đã hủy'
        RETURN -2;

    DECLARE @DaThu DECIMAL(19,0) = 0;
    DECLARE @DaHoan DECIMAL(19,0) = 0;
    DECLARE @LoaiGiaoDich NVARCHAR(20);
    DECLARE @PhuongThuc NVARCHAR(20);
    DECLARE @TrangThai NVARCHAR(20);
    DECLARE @SoTien DECIMAL(19,0);

    DECLARE gd_cursor CURSOR LOCAL FAST_FORWARD FOR
        SELECT LoaiGiaoDich, PhuongThuc, TrangThai, SoTien
        FROM dbo.GIAO_DICH_THANH_TOAN
        WHERE MaDonHang = @MaDonHang
        ORDER BY ThoiDiemKhoiTao ASC, MaGiaoDich ASC;

    OPEN gd_cursor;
    FETCH NEXT FROM gd_cursor INTO @LoaiGiaoDich, @PhuongThuc, @TrangThai, @SoTien;

    WHILE @@FETCH_STATUS = 0
    BEGIN
        IF @TrangThai = N'Đang chờ'
        BEGIN
            CLOSE gd_cursor;
            DEALLOCATE gd_cursor;
            RETURN -3;
        END;

        IF @TrangThai = N'Thành công'
        BEGIN
            IF @LoaiGiaoDich = N'Thu tiền' AND @PhuongThuc <> N'COD'
                SET @DaThu = @SoTien;
            ELSE IF @LoaiGiaoDich = N'Hoàn tiền'
                SET @DaHoan = @DaHoan + @SoTien;
        END;

        FETCH NEXT FROM gd_cursor INTO @LoaiGiaoDich, @PhuongThuc, @TrangThai, @SoTien;
    END;

    CLOSE gd_cursor;
    DEALLOCATE gd_cursor;

    RETURN @DaThu - @DaHoan;
END;
GO

-- END database/functions/fn2/fn_sotienconphaihoan.sql

GO
-- BEGIN database/procedures/crud/sp_themphienban.sql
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

-- END database/procedures/crud/sp_themphienban.sql

GO
-- BEGIN database/procedures/crud/sp_suaphienban.sql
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

-- END database/procedures/crud/sp_suaphienban.sql

GO
-- BEGIN database/procedures/crud/sp_xoaphienban.sql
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
        IF NOT EXISTS (SELECT 1 FROM dbo.PHIEN_BAN_SAN_PHAM WITH (UPDLOCK,HOLDLOCK)
                       WHERE MaSanPham=@SanPhamCu AND MaPhienBan<>@MaPhienBan AND DaXoa=0)
            THROW 52015, N'Sản phẩm phải giữ ít nhất một phiên bản.', 1;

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

-- END database/procedures/crud/sp_xoaphienban.sql

GO
-- BEGIN database/procedures/read/list/sp_danhsachphienban.sql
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

-- END database/procedures/read/list/sp_danhsachphienban.sql

GO
-- BEGIN database/procedures/read/aggregate/sp_thongkebanchay.sql
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

CREATE OR ALTER PROCEDURE dbo.sp_ThongKeBanChay
    @TuNgay DATE = NULL,
    @DenNgay DATE = NULL,
    @MaDanhMuc NVARCHAR(20) = NULL,
    @SoLuongToiThieu INT = 1
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @ThongBao NVARCHAR(2048);
    SET @MaDanhMuc = NULLIF(LTRIM(RTRIM(@MaDanhMuc)), N'');
    SET @SoLuongToiThieu = ISNULL(@SoLuongToiThieu, 0);

    IF @TuNgay IS NOT NULL AND @DenNgay IS NOT NULL AND @TuNgay > @DenNgay
    BEGIN
        SET @ThongBao = CONCAT(N'Ngày bắt đầu ', CONVERT(NVARCHAR(10), @TuNgay, 103),
                               N' đang sau ngày kết thúc ', CONVERT(NVARCHAR(10), @DenNgay, 103), N'.');
        THROW 53011, @ThongBao, 1;
    END;

    IF @DenNgay = '9999-12-31'
        THROW 53011, N'Ngày kết thúc phải trước ngày 31/12/9999.', 1;

    IF @SoLuongToiThieu < 0
    BEGIN
        SET @ThongBao = CONCAT(N'Số lượng tối thiểu phải không âm, nhưng đang là ', @SoLuongToiThieu, N'.');
        THROW 53012, @ThongBao, 1;
    END;

    IF @MaDanhMuc IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.DANH_MUC WHERE MaDanhMuc = @MaDanhMuc)
    BEGIN
        SET @ThongBao = CONCAT(N'Danh mục ''', @MaDanhMuc, N''' không tồn tại.');
        THROW 53013, @ThongBao, 1;
    END;

    WITH DanhMucLoc AS (
        SELECT dm.MaDanhMuc
        FROM dbo.DANH_MUC AS dm
        WHERE dm.MaDanhMuc = @MaDanhMuc
        UNION ALL
        SELECT con.MaDanhMuc
        FROM dbo.DANH_MUC AS con
        JOIN DanhMucLoc AS cha ON con.MaDanhMucCha = cha.MaDanhMuc
    )
    SELECT
        RANK() OVER (ORDER BY SUM(ct.ThanhTien) DESC) AS XepHang,
        sp.MaSanPham,
        sp.TenSanPham,
        dm.TenDanhMuc,
        CASE WHEN tp.MaSanPham IS NULL THEN N'Đồ uống' ELSE N'Topping' END AS LoaiSanPham,
        COUNT(DISTINCT dh.MaDonHang) AS SoDon,
        SUM(ct.SoLuong) AS TongSoLuong,
        SUM(ct.ThanhTien) AS DoanhThu,
        CAST(ROUND(SUM(ct.ThanhTien) * 1.0 / SUM(ct.SoLuong), 0) AS DECIMAL(19,0)) AS DonGiaBinhQuan
    FROM dbo.DON_HANG AS dh
    JOIN dbo.CHI_TIET_DON_HANG AS ct ON ct.MaDonHang = dh.MaDonHang
    JOIN dbo.PHIEN_BAN_SAN_PHAM AS pb ON pb.MaPhienBan = ct.MaPhienBan
    JOIN dbo.SAN_PHAM AS sp ON sp.MaSanPham = pb.MaSanPham
    JOIN dbo.DANH_MUC AS dm ON dm.MaDanhMuc = sp.MaDanhMuc
    LEFT JOIN dbo.TOPPING AS tp ON tp.MaSanPham = sp.MaSanPham
    WHERE dh.TrangThaiHienTai = N'Hoàn tất'
      AND (@TuNgay IS NULL OR dh.ThoiDiemDat >= @TuNgay)
      AND (@DenNgay IS NULL OR dh.ThoiDiemDat < DATEADD(DAY, 1, @DenNgay))
      AND (@MaDanhMuc IS NULL OR sp.MaDanhMuc IN (SELECT MaDanhMuc FROM DanhMucLoc))
    GROUP BY sp.MaSanPham, sp.TenSanPham, dm.TenDanhMuc, tp.MaSanPham
    HAVING SUM(ct.SoLuong) >= @SoLuongToiThieu
    ORDER BY DoanhThu DESC, TongSoLuong DESC, sp.MaSanPham
    OPTION (RECOMPILE);
END;
GO

-- END database/procedures/read/aggregate/sp_thongkebanchay.sql

GO

-- 2C điều phối test chung. File này include run_1a_tests.sql đúng một lần (xem README).
-- BEGIN database/tests/run_all_tests.sql
-- Dành cho gói đã ghép đủ source; kế thừa ProjectRoot và database từ run_all.sql.
-- Thiếu file test sẽ dừng bằng SQLCMD, không báo PASS cho phần chưa kiểm thử.
:on error exit
-- BEGIN database/tests/run_1a_tests.sql
-- Include từ run_1a.sql hoặc runner test chung của 2C. Kế thừa ProjectRoot và CSDL đang dùng.
:on error exit
-- BEGIN database/schema/session_options.sql
-- Các tùy chọn phiên cần thiết khi tạo và cập nhật bảng có filtered index.
SET ANSI_NULLS ON;
SET ANSI_PADDING ON;
SET ANSI_WARNINGS ON;
SET ARITHABORT ON;
SET CONCAT_NULL_YIELDS_NULL ON;
SET QUOTED_IDENTIFIER ON;
SET NUMERIC_ROUNDABORT OFF;
SET NOCOUNT ON;
SET XACT_ABORT ON;
SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
GO

-- END database/schema/session_options.sql

-- BEGIN database/tests/schema.test.sql
-- Mỗi ca âm chạy trong giao dịch riêng, kiểm tra đúng lỗi rồi rollback.
SET NOCOUNT ON;
IF @@TRANCOUNT <> 0
    THROW 51100, N'Bộ test 1A cần một phiên không có giao dịch đang mở.', 1;

DECLARE @Bang TABLE (TenBang SYSNAME NOT NULL PRIMARY KEY);
INSERT @Bang (TenBang)
VALUES
    (N'NGUOI_DUNG'), (N'TAI_KHOAN'), (N'KHACH_HANG'), (N'QUAN_TRI_VIEN'),
    (N'DIA_CHI_NHAN_HANG'), (N'DANH_MUC'), (N'SAN_PHAM'), (N'HINH_ANH_SAN_PHAM'),
    (N'DO_UONG_PHA_CHE'), (N'TOPPING'), (N'PHIEN_BAN_SAN_PHAM'), (N'MA_GIAM_GIA'),
    (N'AP_DUNG_MA_GIAM_GIA'), (N'DON_VI_GIAO_HANG'), (N'SDT_DON_VI_GIAO_HANG'),
    (N'GIO_HANG'), (N'CHI_TIET_GIO_HANG'), (N'DON_HANG'), (N'CHI_TIET_DON_HANG'),
    (N'LICH_SU_TRANG_THAI'), (N'GIAO_DICH_THANH_TOAN'), (N'DANH_GIA');

IF (SELECT COUNT(*) FROM sys.tables WHERE schema_id = SCHEMA_ID(N'dbo')) <> 22
    OR EXISTS (
        SELECT 1 FROM @Bang AS b
        LEFT JOIN sys.tables AS t ON t.name = b.TenBang AND t.schema_id = SCHEMA_ID(N'dbo')
        LEFT JOIN sys.key_constraints AS pk ON pk.parent_object_id = t.object_id AND pk.type = 'PK'
        WHERE pk.object_id IS NULL
    )
    THROW 51101, N'DDL: cần đúng 22 bảng dbo và mỗi bảng phải có khóa chính.', 1;

IF EXISTS (
    SELECT 1 FROM sys.foreign_keys
    WHERE is_disabled = 1 OR is_not_trusted = 1 OR delete_referential_action <> 0
)
    OR EXISTS (SELECT 1 FROM sys.check_constraints WHERE is_disabled = 1 OR is_not_trusted = 1)
    THROW 51102, N'DDL: FK/CHECK phải hoạt động và FK dùng NO ACTION khi xóa.', 1;

DECLARE @LichSuId INT = OBJECT_ID(N'dbo.LICH_SU_TRANG_THAI', N'U');
IF COL_LENGTH(N'dbo.LICH_SU_TRANG_THAI', N'MaLichSu') IS NOT NULL
    OR NOT EXISTS (
        SELECT 1
        FROM sys.indexes AS idx
        JOIN sys.index_columns AS k1 ON k1.object_id = idx.object_id AND k1.index_id = idx.index_id AND k1.key_ordinal = 1
        JOIN sys.index_columns AS k2 ON k2.object_id = idx.object_id AND k2.index_id = idx.index_id AND k2.key_ordinal = 2
        JOIN sys.columns AS c1 ON c1.object_id = k1.object_id AND c1.column_id = k1.column_id
        JOIN sys.columns AS c2 ON c2.object_id = k2.object_id AND c2.column_id = k2.column_id
        WHERE idx.object_id = @LichSuId AND idx.is_primary_key = 1
          AND c1.name = N'MaDonHang' AND c2.name = N'STTTrongDon'
          AND NOT EXISTS (
              SELECT 1 FROM sys.index_columns AS k3
              WHERE k3.object_id = idx.object_id AND k3.index_id = idx.index_id AND k3.key_ordinal > 2
          )
    )
    THROW 51103, N'DDL: khóa lịch sử phải là (MaDonHang, STTTrongDon).', 1;

IF NOT EXISTS (
    SELECT 1 FROM sys.triggers
    WHERE name = N'trg_CTDH_TinhTien' AND parent_id = OBJECT_ID(N'dbo.CHI_TIET_DON_HANG') AND is_disabled = 0
)
    OR NOT EXISTS (
        SELECT 1 FROM sys.triggers
        WHERE name = N'trg_DH_TinhPhaiTra' AND parent_id = OBJECT_ID(N'dbo.DON_HANG') AND is_disabled = 0
    )
    THROW 51104, N'DDL: cần hai trigger tính tiền đã bật.', 1;

PRINT N'PASS DDL00: 22 bảng, PK, FK/CHECK, khóa ghép lịch sử và trigger.';

DECLARE @CaThu TABLE (
    STT INT NOT NULL IDENTITY(1,1) PRIMARY KEY,
    MoTa NVARCHAR(150) NOT NULL,
    CauLenh NVARCHAR(MAX) NOT NULL,
    MaLoi INT NOT NULL,
    DinhDanhLoi NVARCHAR(128) NULL
);

INSERT @CaThu (MoTa, CauLenh, MaLoi, DinhDanhLoi)
VALUES
    (N'Cột họ bắt buộc', N'UPDATE dbo.NGUOI_DUNG SET Ho = NULL WHERE MaNguoiDung = N''ND001'';',
        515, N'Ho'),
    (N'Trùng tên đăng nhập', N'UPDATE dbo.TAI_KHOAN SET TenDangNhap = N''demo_nd001'' WHERE MaTaiKhoan = N''TK002'';',
        2627, N'UQ_TAI_KHOAN_TenDangNhap'),
    (N'Một tài khoản cho một người dùng', N'UPDATE dbo.TAI_KHOAN SET MaNguoiDung = N''ND001'' WHERE MaTaiKhoan = N''TK002'';',
        2627, N'UQ_TAI_KHOAN_MaNguoiDung'),
    (N'Trùng mã nhân sự', N'UPDATE dbo.QUAN_TRI_VIEN SET MaNhanSu = N''NS001'' WHERE MaNguoiDung = N''ND010'';',
        2627, N'UQ_QUAN_TRI_VIEN_MaNhanSu'),
    (N'SC02 hai giỏ hoạt động', N'UPDATE dbo.GIO_HANG SET TrangThai = N''Đang hoạt động'', MaKhachHang = N''ND009'' WHERE MaGioHang = N''GH0028'';',
        2601, N'UX_GIO_HANG_MotGioHoatDong'),
    (N'SC03 đơn sai chủ giỏ', N'UPDATE dbo.DON_HANG SET MaKhachHang = N''ND004'' WHERE MaDonHang = N''DH0007'';',
        547, N'FK_DON_HANG_GIO_CHU'),
    (N'SC03 giỏ đã được dùng cho đơn khác', N'UPDATE dbo.DON_HANG SET MaGioHang = N''GH0007'' WHERE MaDonHang = N''DH0009'';',
        2627, N'UQ_DON_HANG_MaGioHang'),
    (N'SC04 có cả dung tích và khối lượng', N'UPDATE dbo.PHIEN_BAN_SAN_PHAM SET DungTichMl = 20 WHERE MaPhienBan = N''PB014'';',
        547, N'CK_PHIEN_BAN_SAN_PHAM_QuyCach'),
    (N'Tên phiên bản trùng trong một sản phẩm', N'UPDATE dbo.PHIEN_BAN_SAN_PHAM SET TenPhienBan = N''Size M'' WHERE MaPhienBan = N''PB002'';',
        2627, N'UQ_PHIEN_BAN_SAN_PHAM_SanPham_Ten'),
    (N'SC05 tự làm danh mục cha', N'UPDATE dbo.DANH_MUC SET MaDanhMucCha = MaDanhMuc WHERE MaDanhMuc = N''DM001'';',
        547, N'CK_DANH_MUC_KhongTuLamCha'),
    (N'SC07 giá phiên bản bằng 0', N'UPDATE dbo.PHIEN_BAN_SAN_PHAM SET GiaBanHienTai = 0 WHERE MaPhienBan = N''PB001'';',
        547, N'CK_PHIEN_BAN_SAN_PHAM_Gia'),
    (N'SC07 chi tiết có số lượng bằng 0', N'UPDATE dbo.CHI_TIET_DON_HANG SET SoLuong = 0 WHERE MaDonHang = N''DH0008'' AND STTDong = 1;',
        547, N'CK_CHI_TIET_DON_HANG_Dong'),
    (N'SC07 tiền giảm vượt tổng hàng', N'UPDATE dbo.DON_HANG SET SoTienGiamGia = TongTienHang + 1 WHERE MaDonHang = N''DH0001'';',
        547, N'CK_DON_HANG_Tien'),
    (N'SC07 đơn có chi tiết nhưng tổng phải trả bằng 0',
        N'UPDATE dbo.DON_HANG SET PhiGiaoHang = 0, SoTienGiamGia = TongTienHang WHERE MaDonHang = N''DH0001'';',
        547, N'CK_DON_HANG_PhaiTraDuong'),
    (N'SC08 mã có thời gian kết thúc bằng bắt đầu',
        N'UPDATE dbo.MA_GIAM_GIA SET ThoiDiemKetThuc = ThoiDiemBatDau WHERE MaDinhDanh = N''GG001'';',
        547, N'CK_MA_GIAM_GIA_ThoiHan'),
    (N'SC09 tỷ lệ giảm quá 100%', N'UPDATE dbo.MA_GIAM_GIA SET GiaTriGiam = 101 WHERE MaDinhDanh = N''GG001'';',
        547, N'CK_MA_GIAM_GIA_LoaiVaGiaTri'),
    (N'SC12 hủy thiếu lý do', N'UPDATE dbo.DON_HANG SET LyDoHuy = NULL WHERE MaDonHang = N''DH0002'';',
        547, N'CK_DON_HANG_LyDoHuy'),
    (N'SC13 bước đầu có trạng thái trước',
        N'UPDATE dbo.LICH_SU_TRANG_THAI SET TrangThaiTruoc = N''Chờ xác nhận'' WHERE MaDonHang = N''DH0001'' AND STTTrongDon = 1;',
        547, N'CK_LICH_SU_TRANG_THAI_Buoc'),
    (N'SC13 trùng STT trong một đơn',
        N'INSERT dbo.LICH_SU_TRANG_THAI (MaDonHang, STTTrongDon, TrangThaiSau, ThoiDiemThayDoi)
          SELECT MaDonHang, STTTrongDon, TrangThaiSau, ThoiDiemThayDoi FROM dbo.LICH_SU_TRANG_THAI
          WHERE MaDonHang = N''DH0001'' AND STTTrongDon = 1;',
        2627, N'PK_LICH_SU_TRANG_THAI'),
    (N'SC13 một bản ghi lịch sử phải có đơn chủ',
        N'INSERT dbo.LICH_SU_TRANG_THAI (MaDonHang, STTTrongDon, TrangThaiSau, ThoiDiemThayDoi)
          VALUES (N''DH-TEST-NOT-FOUND'', 1, N''Chờ xác nhận'', ''2026-11-10T10:00:00'');',
        547, N'FK_LICH_SU_TRANG_THAI_DON_HANG'),
    (N'SC14 hoàn tất giao dịch trước khởi tạo',
        N'UPDATE dbo.GIAO_DICH_THANH_TOAN SET ThoiDiemHoanTat = DATEADD(MINUTE, -1, ThoiDiemKhoiTao) WHERE MaGiaoDich = N''GD-THU-0003'';',
        547, N'CK_GIAO_DICH_THANH_TOAN_ThoiDiem'),
    (N'SC15 thu sai tổng tiền', N'UPDATE dbo.GIAO_DICH_THANH_TOAN SET SoTien = SoTien + 1 WHERE MaGiaoDich = N''GD-THU-0003'';',
        547, N'FK_GIAO_DICH_THANH_TOAN_DON_HANG'),
    (N'SC15 COD ứng cả phí giao', N'UPDATE dbo.GIAO_DICH_THANH_TOAN SET SoTien = 87000 WHERE MaGiaoDich = N''GD-THU-0001'';',
        547, N'FK_GIAO_DICH_THANH_TOAN_DON_HANG'),
    (N'SC15 đổi phí giao sau khi COD đã ứng', N'UPDATE dbo.DON_HANG SET PhiGiaoHang = PhiGiaoHang + 1 WHERE MaDonHang = N''DH0001'';',
        51609, NULL),
    (N'SC15 thử thu chờ sau khi đã thu thành công',
        N'INSERT dbo.GIAO_DICH_THANH_TOAN (MaGiaoDich, LoaiGiaoDich, PhuongThuc, SoTien, ThoiDiemKhoiTao, TrangThai, MaDonHang)
          SELECT N''GD-TEST-THU'', LoaiGiaoDich, PhuongThuc, SoTien, ThoiDiemHoanTat, N''Đang chờ'', MaDonHang
          FROM dbo.GIAO_DICH_THANH_TOAN WHERE MaGiaoDich = N''GD-THU-0003'';',
        2601, N'UX_GIAO_DICH_THANH_TOAN_ThuChuaThatBai'),
    (N'SC16 hoàn tham chiếu thu của đơn khác',
        N'UPDATE dbo.GIAO_DICH_THANH_TOAN SET MaGiaoDichGoc = N''GD-THU-0003'' WHERE MaGiaoDich = N''GD-H-0002'';',
        547, N'FK_GIAO_DICH_THANH_TOAN_Goc'),
    (N'SC16 mở lần hoàn mới khi đã có lần chờ',
        N'INSERT dbo.GIAO_DICH_THANH_TOAN (MaGiaoDich, LoaiGiaoDich, PhuongThuc, SoTien, ThoiDiemKhoiTao, TrangThai, MaDonHang, MaGiaoDichGoc, MaQTV)
          SELECT N''GD-TEST-HOAN'', LoaiGiaoDich, PhuongThuc, SoTien, ThoiDiemKhoiTao, TrangThai, MaDonHang, MaGiaoDichGoc, MaQTV
          FROM dbo.GIAO_DICH_THANH_TOAN WHERE MaGiaoDich = N''GD-HP-0004'';',
        2601, N'UX_GIAO_DICH_THANH_TOAN_HoanChuaThatBai'),
    (N'SC16 ứng COD không hoàn',
        N'INSERT dbo.GIAO_DICH_THANH_TOAN (MaGiaoDich, LoaiGiaoDich, PhuongThuc, SoTien, ThoiDiemKhoiTao, TrangThai, MaDonHang, MaGiaoDichGoc, MaQTV)
          SELECT N''GD-TEST-COD'', N''Hoàn tiền'', PhuongThuc, SoTien, ThoiDiemHoanTat, N''Đang chờ'', MaDonHang, MaGiaoDich, N''ND012''
          FROM dbo.GIAO_DICH_THANH_TOAN WHERE MaGiaoDich = N''GD-THU-0005'';',
        547, N'CK_GIAO_DICH_THANH_TOAN_LoaiVaGoc'),
    (N'SC17 đơn đang giao thiếu đơn vị',
        N'UPDATE dbo.DON_HANG SET MaDonVi = NULL, MaVanDon = NULL WHERE MaDonHang = N''DH0010'';',
        547, N'CK_DON_HANG_PhanCong'),
    (N'SC18 giao lần hai',
        N'INSERT dbo.LICH_SU_TRANG_THAI (MaDonHang, STTTrongDon, TrangThaiTruoc, TrangThaiSau, ThoiDiemThayDoi)
          SELECT MaDonHang, 6, TrangThaiTruoc, TrangThaiSau, DATEADD(HOUR, 1, ThoiDiemThayDoi)
          FROM dbo.LICH_SU_TRANG_THAI WHERE MaDonHang = N''DH0001'' AND TrangThaiSau = N''Đang giao'';',
        2601, N'UX_LICH_SU_TRANG_THAI_MotLanGiao'),
    (N'SC19 đánh giá không phải của chủ đơn',
        N'UPDATE dbo.DANH_GIA SET MaKhachHang = N''ND001'' WHERE MaDanhGia = N''DG001'';',
        547, N'FK_DANH_GIA_DON_CHU'),
    (N'SC19 trùng đánh giá một chi tiết',
        N'INSERT dbo.DANH_GIA (MaDanhGia, SoSao, ThoiDiemTao, TrangThai, MaKhachHang, MaDonHang, STTDong)
          SELECT N''DG-TEST-TRUNG'', SoSao, ThoiDiemTao, TrangThai, MaKhachHang, MaDonHang, STTDong
          FROM dbo.DANH_GIA WHERE MaDanhGia = N''DG001'';',
        2627, N'UQ_DANH_GIA_Don_Dong'),
    (N'SC19 số sao ngoài khoảng 1..5', N'UPDATE dbo.DANH_GIA SET SoSao = 6 WHERE MaDanhGia = N''DG001'';',
        547, N'CK_DANH_GIA_SoSao'),
    (N'SC20 không xóa cứng phiên bản đã dùng', N'DELETE dbo.PHIEN_BAN_SAN_PHAM WHERE MaPhienBan = N''PB002'';',
        547, NULL),
    (N'SC21 trỏ topping sang STT của giỏ khác',
        N'UPDATE dbo.CHI_TIET_GIO_HANG SET STTDongMuaKem = 2 WHERE MaGioHang = N''GH0009'' AND STTDong = 1;',
        547, N'FK_CHI_TIET_GIO_HANG_MuaKem'),
    (N'SC21 chi tiết đơn không tự gắn chính nó',
        N'UPDATE dbo.CHI_TIET_DON_HANG SET STTDongMuaKem = STTDong WHERE MaDonHang = N''DH0009'' AND STTDong = 1;',
        547, N'CK_CHI_TIET_DON_HANG_KhongTuKem');

DECLARE @STT INT = 1, @SoCa INT = (SELECT COUNT(*) FROM @CaThu);
DECLARE @MoTa NVARCHAR(150), @CauLenh NVARCHAR(MAX), @MaLoi INT, @DinhDanhLoi NVARCHAR(128);
DECLARE @ThongBao NVARCHAR(2048);

WHILE @STT <= @SoCa
BEGIN
    SELECT @MoTa = MoTa, @CauLenh = CauLenh, @MaLoi = MaLoi, @DinhDanhLoi = DinhDanhLoi
    FROM @CaThu WHERE STT = @STT;

    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC sys.sp_executesql @CauLenh;
        ROLLBACK TRANSACTION;
        SET @ThongBao = CONCAT(N'DDL', @STT, N' không bị chặn: ', @MoTa);
        THROW 51105, @ThongBao, 1;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0
            ROLLBACK TRANSACTION;

        IF ERROR_NUMBER() <> @MaLoi OR (@DinhDanhLoi IS NOT NULL AND CHARINDEX(@DinhDanhLoi, ERROR_MESSAGE()) = 0)
            THROW;

        PRINT CONCAT(N'PASS DDL', @STT, N': ', @MoTa);
    END CATCH;

    SET @STT += 1;
END;
GO

-- END database/tests/schema.test.sql

-- BEGIN database/tests/seed_data.test.sql
-- Kiểm tra trạng thái cuối của dữ liệu mẫu bằng các truy vấn chỉ đọc.
SET NOCOUNT ON;

DECLARE @SoDong TABLE (TenBang SYSNAME NOT NULL PRIMARY KEY, SoDong INT NOT NULL);
INSERT @SoDong (TenBang, SoDong)
SELECT N'NGUOI_DUNG', COUNT(*) FROM dbo.NGUOI_DUNG
UNION ALL SELECT N'TAI_KHOAN', COUNT(*) FROM dbo.TAI_KHOAN
UNION ALL SELECT N'KHACH_HANG', COUNT(*) FROM dbo.KHACH_HANG
UNION ALL SELECT N'QUAN_TRI_VIEN', COUNT(*) FROM dbo.QUAN_TRI_VIEN
UNION ALL SELECT N'DIA_CHI_NHAN_HANG', COUNT(*) FROM dbo.DIA_CHI_NHAN_HANG
UNION ALL SELECT N'DANH_MUC', COUNT(*) FROM dbo.DANH_MUC
UNION ALL SELECT N'SAN_PHAM', COUNT(*) FROM dbo.SAN_PHAM
UNION ALL SELECT N'HINH_ANH_SAN_PHAM', COUNT(*) FROM dbo.HINH_ANH_SAN_PHAM
UNION ALL SELECT N'DO_UONG_PHA_CHE', COUNT(*) FROM dbo.DO_UONG_PHA_CHE
UNION ALL SELECT N'TOPPING', COUNT(*) FROM dbo.TOPPING
UNION ALL SELECT N'PHIEN_BAN_SAN_PHAM', COUNT(*) FROM dbo.PHIEN_BAN_SAN_PHAM
UNION ALL SELECT N'MA_GIAM_GIA', COUNT(*) FROM dbo.MA_GIAM_GIA
UNION ALL SELECT N'AP_DUNG_MA_GIAM_GIA', COUNT(*) FROM dbo.AP_DUNG_MA_GIAM_GIA
UNION ALL SELECT N'DON_VI_GIAO_HANG', COUNT(*) FROM dbo.DON_VI_GIAO_HANG
UNION ALL SELECT N'SDT_DON_VI_GIAO_HANG', COUNT(*) FROM dbo.SDT_DON_VI_GIAO_HANG
UNION ALL SELECT N'GIO_HANG', COUNT(*) FROM dbo.GIO_HANG
UNION ALL SELECT N'CHI_TIET_GIO_HANG', COUNT(*) FROM dbo.CHI_TIET_GIO_HANG
UNION ALL SELECT N'DON_HANG', COUNT(*) FROM dbo.DON_HANG
UNION ALL SELECT N'CHI_TIET_DON_HANG', COUNT(*) FROM dbo.CHI_TIET_DON_HANG
UNION ALL SELECT N'LICH_SU_TRANG_THAI', COUNT(*) FROM dbo.LICH_SU_TRANG_THAI
UNION ALL SELECT N'GIAO_DICH_THANH_TOAN', COUNT(*) FROM dbo.GIAO_DICH_THANH_TOAN
UNION ALL SELECT N'DANH_GIA', COUNT(*) FROM dbo.DANH_GIA;

SELECT TenBang, SoDong FROM @SoDong ORDER BY TenBang;
IF EXISTS (SELECT 1 FROM @SoDong WHERE SoDong < 5)
    THROW 51201, N'SEED01: mỗi bảng phải có tối thiểu 5 dòng.', 1;

IF EXISTS (
    SELECT 1 FROM dbo.NGUOI_DUNG AS nd
    LEFT JOIN dbo.TAI_KHOAN AS tk ON tk.MaNguoiDung = nd.MaNguoiDung
    LEFT JOIN dbo.KHACH_HANG AS kh ON kh.MaNguoiDung = nd.MaNguoiDung
    LEFT JOIN dbo.QUAN_TRI_VIEN AS qtv ON qtv.MaNguoiDung = nd.MaNguoiDung
    WHERE tk.MaTaiKhoan IS NULL OR (kh.MaNguoiDung IS NULL AND qtv.MaNguoiDung IS NULL)
)
    OR NOT EXISTS (SELECT 1 FROM dbo.KHACH_HANG AS k JOIN dbo.QUAN_TRI_VIEN AS q ON q.MaNguoiDung = k.MaNguoiDung)
    OR EXISTS (
        SELECT 1 FROM dbo.SAN_PHAM AS sp
        LEFT JOIN dbo.DO_UONG_PHA_CHE AS du ON du.MaSanPham = sp.MaSanPham
        LEFT JOIN dbo.TOPPING AS tp ON tp.MaSanPham = sp.MaSanPham
        WHERE (du.MaSanPham IS NULL AND tp.MaSanPham IS NULL)
           OR (du.MaSanPham IS NOT NULL AND tp.MaSanPham IS NOT NULL)
           OR NOT EXISTS (SELECT 1 FROM dbo.PHIEN_BAN_SAN_PHAM AS pb WHERE pb.MaSanPham = sp.MaSanPham)
    )
    OR EXISTS (
        SELECT 1 FROM dbo.PHIEN_BAN_SAN_PHAM AS pb
        JOIN dbo.DO_UONG_PHA_CHE AS du ON du.MaSanPham = pb.MaSanPham
        WHERE pb.DungTichMl IS NULL OR pb.KhoiLuongG IS NOT NULL
    )
    OR EXISTS (
        SELECT 1 FROM dbo.PHIEN_BAN_SAN_PHAM AS pb
        JOIN dbo.TOPPING AS tp ON tp.MaSanPham = pb.MaSanPham
        WHERE pb.DungTichMl IS NOT NULL
    )
    THROW 51202, N'SEED02: tài khoản, vai trò, chuyên biệt hóa sản phẩm hoặc quy cách phiên bản sai.', 1;

DECLARE @DanhMucTuGoc INT;
;WITH DanhMucTuGoc AS (
    SELECT MaDanhMuc FROM dbo.DANH_MUC WHERE MaDanhMucCha IS NULL
    UNION ALL
    SELECT con.MaDanhMuc
    FROM dbo.DANH_MUC AS con
    JOIN DanhMucTuGoc AS cha ON cha.MaDanhMuc = con.MaDanhMucCha
)
SELECT @DanhMucTuGoc = COUNT(*) FROM DanhMucTuGoc OPTION (MAXRECURSION 0);

IF @DanhMucTuGoc <> (SELECT COUNT(*) FROM dbo.DANH_MUC)
    OR NOT EXISTS (SELECT 1 FROM dbo.DANH_MUC WHERE MaDanhMucCha = N'DM001')
    THROW 51203, N'SEED03: danh mục phải có phân cấp và không có chu trình.', 1;

IF EXISTS (
    SELECT 1
    FROM dbo.DON_HANG AS dh
    JOIN dbo.GIO_HANG AS gh ON gh.MaGioHang = dh.MaGioHang
    WHERE gh.TrangThai <> N'Đã chuyển thành đơn' OR gh.ThoiDiemCapNhat <> dh.ThoiDiemDat
)
    OR EXISTS (
        SELECT dh.MaDonHang, g.STTDong, g.MaPhienBan, g.SoLuong, g.GhiChuTuyChinh, g.STTDongMuaKem
        FROM dbo.DON_HANG AS dh
        JOIN dbo.CHI_TIET_GIO_HANG AS g ON g.MaGioHang = dh.MaGioHang
        EXCEPT
        SELECT MaDonHang, STTDong, MaPhienBan, SoLuong, GhiChuTuyChinh, STTDongMuaKem
        FROM dbo.CHI_TIET_DON_HANG
    )
    OR EXISTS (
        SELECT MaDonHang, STTDong, MaPhienBan, SoLuong, GhiChuTuyChinh, STTDongMuaKem
        FROM dbo.CHI_TIET_DON_HANG
        EXCEPT
        SELECT dh.MaDonHang, g.STTDong, g.MaPhienBan, g.SoLuong, g.GhiChuTuyChinh, g.STTDongMuaKem
        FROM dbo.DON_HANG AS dh
        JOIN dbo.CHI_TIET_GIO_HANG AS g ON g.MaGioHang = dh.MaGioHang
    )
    THROW 51204, N'SEED04: trạng thái giỏ hoặc bản chụp chi tiết đơn lệch giỏ nguồn.', 1;

IF EXISTS (
    SELECT 1
    FROM (
        SELECT con.MaPhienBan AS MaPhienBanCon, cha.MaPhienBan AS MaPhienBanCha,
               con.SoLuong AS SoPhan, cha.SoLuong AS SoLy
        FROM dbo.CHI_TIET_DON_HANG AS con
        JOIN dbo.CHI_TIET_DON_HANG AS cha ON cha.MaDonHang = con.MaDonHang AND cha.STTDong = con.STTDongMuaKem
        UNION ALL
        SELECT con.MaPhienBan, cha.MaPhienBan, con.SoLuong, cha.SoLuong
        FROM dbo.CHI_TIET_GIO_HANG AS con
        JOIN dbo.CHI_TIET_GIO_HANG AS cha ON cha.MaGioHang = con.MaGioHang AND cha.STTDong = con.STTDongMuaKem
    ) AS cap
    JOIN dbo.PHIEN_BAN_SAN_PHAM AS con ON con.MaPhienBan = cap.MaPhienBanCon
    JOIN dbo.PHIEN_BAN_SAN_PHAM AS cha ON cha.MaPhienBan = cap.MaPhienBanCha
    WHERE cap.SoPhan % NULLIF(cap.SoLy, 0) <> 0
       OR NOT EXISTS (SELECT 1 FROM dbo.TOPPING AS tp WHERE tp.MaSanPham = con.MaSanPham)
       OR NOT EXISTS (SELECT 1 FROM dbo.DO_UONG_PHA_CHE AS du WHERE du.MaSanPham = cha.MaSanPham)
)
    OR NOT EXISTS (
        SELECT 1 FROM dbo.CHI_TIET_DON_HANG AS ct
        JOIN dbo.PHIEN_BAN_SAN_PHAM AS pb ON pb.MaPhienBan = ct.MaPhienBan
        JOIN dbo.TOPPING AS tp ON tp.MaSanPham = pb.MaSanPham
        WHERE ct.STTDongMuaKem IS NULL
    )
    THROW 51205, N'SEED05: sai kiểu/bội số topping mua kèm hoặc thiếu topping mua riêng.', 1;

IF EXISTS (SELECT 1 FROM dbo.CHI_TIET_DON_HANG WHERE ThanhTien <> SoLuong * DonGiaLucDat)
    OR EXISTS (
        SELECT 1
        FROM dbo.DON_HANG AS dh
        CROSS APPLY (
            SELECT SUM(ct.SoLuong * ct.DonGiaLucDat) AS TienHang
            FROM dbo.CHI_TIET_DON_HANG AS ct WHERE ct.MaDonHang = dh.MaDonHang
        ) AS t
        WHERE t.TienHang IS NULL OR dh.TongTienHang <> t.TienHang
           OR dh.TongTienPhaiTra <> t.TienHang + dh.PhiGiaoHang - dh.SoTienGiamGia
           OR dh.TongTienPhaiTra <= 0
    )
    OR NOT EXISTS (SELECT 1 FROM dbo.DON_HANG WHERE MaDonHang = N'DH0001' AND TongTienHang = 80000 AND TongTienPhaiTra = 87000)
    THROW 51206, N'SEED06: tiền dòng/đơn sai hoặc ví dụ 87.000 đồng lệch.', 1;

IF EXISTS (
    SELECT 1 FROM dbo.DON_HANG AS dh
    JOIN dbo.MA_GIAM_GIA AS gg ON gg.MaDinhDanh = dh.MaGiamGia
    CROSS APPLY (VALUES (ROUND(dh.TongTienHang * gg.GiaTriGiam / 100, 0))) AS pct(TienChuaGioiHan)
    WHERE gg.TrangThai <> N'Hoạt động'
       OR dh.ThoiDiemDat < gg.ThoiDiemBatDau OR dh.ThoiDiemDat >= gg.ThoiDiemKetThuc
       OR dh.TongTienHang < gg.GiaTriDonToiThieu
       OR dh.SoTienGiamGia <>
          CASE
              WHEN gg.LoaiGiam = N'Số tiền' THEN gg.GiaTriGiam
              WHEN pct.TienChuaGioiHan > gg.MucGiamToiDa THEN gg.MucGiamToiDa
              ELSE pct.TienChuaGioiHan
          END
       OR EXISTS (
           SELECT 1 FROM dbo.CHI_TIET_DON_HANG AS ct
           JOIN dbo.PHIEN_BAN_SAN_PHAM AS pb ON pb.MaPhienBan = ct.MaPhienBan
           WHERE ct.MaDonHang = dh.MaDonHang AND NOT EXISTS (
               SELECT 1 FROM dbo.AP_DUNG_MA_GIAM_GIA AS ap
               WHERE ap.MaDinhDanh = dh.MaGiamGia AND ap.MaSanPham = pb.MaSanPham
           )
       )
)
    OR EXISTS (
        SELECT 1 FROM dbo.MA_GIAM_GIA AS gg
        CROSS APPLY (
            SELECT COUNT(*) AS SoLuot FROM dbo.DON_HANG AS dh
            WHERE dh.MaGiamGia = gg.MaDinhDanh AND dh.TrangThaiHienTai <> N'Đã hủy'
        ) AS luot
        WHERE luot.SoLuot > gg.GioiHanLuotDung
           OR NOT EXISTS (SELECT 1 FROM dbo.AP_DUNG_MA_GIAM_GIA AS ap WHERE ap.MaDinhDanh = gg.MaDinhDanh)
    )
    OR (SELECT COUNT(*) FROM dbo.DON_HANG WHERE MaGiamGia IS NOT NULL) <> 2
    THROW 51207, N'SEED07: mã giảm giá thiếu phạm vi hoặc sai số tiền, hiệu lực hay lượt.', 1;

IF EXISTS (
    SELECT 1 FROM dbo.LICH_SU_TRANG_THAI AS ls
    JOIN dbo.DON_HANG AS dh ON dh.MaDonHang = ls.MaDonHang
    LEFT JOIN dbo.LICH_SU_TRANG_THAI AS truoc ON truoc.MaDonHang = ls.MaDonHang AND truoc.STTTrongDon = ls.STTTrongDon - 1
    WHERE ls.ThoiDiemThayDoi < dh.ThoiDiemDat
       OR (
           ls.STTTrongDon > 1
           AND (truoc.STTTrongDon IS NULL OR ls.TrangThaiTruoc <> truoc.TrangThaiSau
                OR ls.ThoiDiemThayDoi < truoc.ThoiDiemThayDoi)
       )
)
    OR EXISTS (
        SELECT 1 FROM dbo.DON_HANG AS dh
        OUTER APPLY (
            SELECT TOP (1) ls.TrangThaiSau FROM dbo.LICH_SU_TRANG_THAI AS ls
            WHERE ls.MaDonHang = dh.MaDonHang ORDER BY ls.STTTrongDon DESC
        ) AS cuoi
        WHERE cuoi.TrangThaiSau IS NULL OR dh.TrangThaiHienTai <> cuoi.TrangThaiSau
    )
    OR (SELECT COUNT(DISTINCT TrangThaiHienTai) FROM dbo.DON_HANG) <> 6
    THROW 51208, N'SEED08: lịch sử bị đứt, sai thứ tự, lệch trạng thái hoặc thiếu trạng thái mẫu.', 1;

IF EXISTS (
    SELECT 1
    FROM dbo.LICH_SU_TRANG_THAI AS ls
    JOIN dbo.DON_HANG AS dh ON dh.MaDonHang = ls.MaDonHang
    LEFT JOIN dbo.DON_VI_GIAO_HANG AS dv ON dv.MaDonVi = dh.MaDonVi
    JOIN dbo.LICH_SU_TRANG_THAI AS chuanBi
      ON chuanBi.MaDonHang = dh.MaDonHang AND chuanBi.STTTrongDon = ls.STTTrongDon - 1
    WHERE ls.TrangThaiSau = N'Đang giao'
      AND (
          dv.MaDonVi IS NULL OR dv.TrangThai <> N'Hoạt động' OR NOT EXISTS (
              SELECT 1
              FROM dbo.GIAO_DICH_THANH_TOAN AS gd
              WHERE gd.MaDonHang = dh.MaDonHang AND gd.LoaiGiaoDich = N'Thu tiền' AND gd.TrangThai = N'Thành công'
                AND gd.ThoiDiemHoanTat < ls.ThoiDiemThayDoi
                AND (dh.PhuongThucTT <> N'COD' OR gd.ThoiDiemKhoiTao >= chuanBi.ThoiDiemThayDoi)
          )
      )
)
    OR EXISTS (
        SELECT 1 FROM dbo.GIAO_DICH_THANH_TOAN AS hoan
        JOIN dbo.GIAO_DICH_THANH_TOAN AS thu
          ON thu.MaDonHang = hoan.MaDonHang AND thu.MaGiaoDich = hoan.MaGiaoDichGoc
        JOIN dbo.DON_HANG AS dh ON dh.MaDonHang = hoan.MaDonHang
        LEFT JOIN dbo.LICH_SU_TRANG_THAI AS huy ON huy.MaDonHang = dh.MaDonHang AND huy.TrangThaiSau = N'Đã hủy'
        WHERE hoan.LoaiGiaoDich = N'Hoàn tiền'
          AND (thu.LoaiGiaoDich <> N'Thu tiền' OR thu.TrangThai <> N'Thành công'
               OR dh.TrangThaiHienTai <> N'Đã hủy' OR huy.STTTrongDon IS NULL
               OR hoan.ThoiDiemKhoiTao < huy.ThoiDiemThayDoi)
    )
    OR EXISTS (
        SELECT 1 FROM dbo.GIAO_DICH_THANH_TOAN AS gd
        JOIN dbo.DON_HANG AS dh ON dh.MaDonHang = gd.MaDonHang
        WHERE gd.ThoiDiemKhoiTao < dh.ThoiDiemDat
           OR (dh.TrangThaiHienTai = N'Đã hủy' AND gd.LoaiGiaoDich = N'Thu tiền' AND gd.TrangThai = N'Đang chờ')
    )
    THROW 51209, N'SEED09: sai trình tự giao, khoản ứng COD hoặc giao dịch thu/hoàn.', 1;

IF EXISTS (
    SELECT 1 FROM dbo.DANH_GIA AS dg
    JOIN dbo.DON_HANG AS dh ON dh.MaDonHang = dg.MaDonHang
    LEFT JOIN dbo.LICH_SU_TRANG_THAI AS ls ON ls.MaDonHang = dg.MaDonHang AND ls.TrangThaiSau = N'Hoàn tất'
    WHERE dh.TrangThaiHienTai <> N'Hoàn tất' OR ls.STTTrongDon IS NULL OR dg.ThoiDiemTao < ls.ThoiDiemThayDoi
)
    THROW 51210, N'SEED10: đánh giá trước khi hoàn tất đơn.', 1;

IF NOT EXISTS (SELECT 1 FROM dbo.CHI_TIET_DON_HANG WHERE MaPhienBan = N'PB002')
    OR NOT EXISTS (
        SELECT 1 FROM dbo.CHI_TIET_GIO_HANG AS ct
        JOIN dbo.GIO_HANG AS gh ON gh.MaGioHang = ct.MaGioHang
        WHERE ct.MaPhienBan = N'PB006' AND gh.TrangThai = N'Đang hoạt động'
    )
    OR EXISTS (SELECT 1 FROM dbo.CHI_TIET_DON_HANG WHERE MaPhienBan IN (N'PB004', N'PB006', N'PB017'))
    OR EXISTS (SELECT 1 FROM dbo.CHI_TIET_GIO_HANG WHERE MaPhienBan IN (N'PB004', N'PB017'))
    OR (SELECT COUNT(*) FROM dbo.PHIEN_BAN_SAN_PHAM WHERE MaSanPham = N'SP012') <> 1
    OR (SELECT COUNT(*) FROM dbo.PHIEN_BAN_SAN_PHAM WHERE MaSanPham = N'SP002') < 2
    THROW 51211, N'SEED11: thiếu ca phiên bản đã bán, chỉ trong giỏ, xóa được hoặc phiên bản cuối.', 1;

-- Ca hoàn tiền/ứng COD theo Blueprint. Đối chiếu dữ liệu chứ không gọi hàm của 3B.
IF EXISTS (
    SELECT 1
    FROM (VALUES
        (N'DH0001', 72000, 0, 0),
        (N'DH0002', 155000, 155000, 0),
        (N'DH0003', 113000, 0, 0),
        (N'DH0004', 160000, 0, 1),
        (N'DH0005', 78000, 0, 0)
    ) AS mau(MaDonHang, TienThu, TienHoan, SoLanHoanCho)
    CROSS APPLY (
        SELECT
            COALESCE(SUM(CASE WHEN LoaiGiaoDich = N'Thu tiền' AND TrangThai = N'Thành công' THEN SoTien END), 0) AS TienThu,
            COALESCE(SUM(CASE WHEN LoaiGiaoDich = N'Hoàn tiền' AND TrangThai = N'Thành công' THEN SoTien END), 0) AS TienHoan,
            COUNT(CASE WHEN LoaiGiaoDich = N'Hoàn tiền' AND TrangThai = N'Đang chờ' THEN 1 END) AS SoLanHoanCho
        FROM dbo.GIAO_DICH_THANH_TOAN AS gd WHERE gd.MaDonHang = mau.MaDonHang
    ) AS thucTe
    WHERE thucTe.TienThu <> mau.TienThu OR thucTe.TienHoan <> mau.TienHoan OR thucTe.SoLanHoanCho <> mau.SoLanHoanCho
)
    OR NOT EXISTS (
        SELECT 1 FROM dbo.GIAO_DICH_THANH_TOAN AS loi
        JOIN dbo.GIAO_DICH_THANH_TOAN AS thu ON thu.MaDonHang = loi.MaDonHang
        WHERE loi.MaGiaoDich = N'GD-TF-0006' AND loi.TrangThai = N'Thất bại'
          AND thu.LoaiGiaoDich = N'Thu tiền' AND thu.TrangThai = N'Thành công'
          AND thu.ThoiDiemKhoiTao >= loi.ThoiDiemHoanTat
    )
    THROW 51212, N'SEED12: thiếu một ca hoàn tiền/ứng COD hoặc thử thu lại.', 1;

-- Đơn Hoàn tất của năm 2026 đủ ngưỡng đề xuất. Hàm xếp hạng thuộc 2C.
IF EXISTS (
    SELECT 1
    FROM (VALUES (N'ND001', 10, 4260000), (N'ND002', 1, 1240000), (N'ND003', 1, 87000), (N'ND004', 3, 221000))
        AS mau(MaKhachHang, SoDon, TongChiTieu)
    CROSS APPLY (
        SELECT COUNT(*) AS SoDon, COALESCE(SUM(dh.TongTienPhaiTra), 0) AS TongChiTieu
        FROM dbo.DON_HANG AS dh
        WHERE dh.MaKhachHang = mau.MaKhachHang AND dh.TrangThaiHienTai = N'Hoàn tất'
          AND dh.ThoiDiemDat >= '20260101' AND dh.ThoiDiemDat < '20270101'
    ) AS thucTe
    WHERE thucTe.SoDon <> mau.SoDon OR thucTe.TongChiTieu <> mau.TongChiTieu
)
    OR EXISTS (SELECT 1 FROM dbo.DON_HANG WHERE MaKhachHang = N'ND008')
    OR (SELECT COUNT(DISTINCT MONTH(ThoiDiemDat)) FROM dbo.DON_HANG
        WHERE MaKhachHang = N'ND004' AND TrangThaiHienTai = N'Hoàn tất'
          AND ThoiDiemDat >= '20260601' AND ThoiDiemDat < '20260901') <> 3
    THROW 51213, N'SEED13: thiếu dữ liệu cho các ngưỡng hạng hoặc chuỗi ba tháng.', 1;

PRINT N'PASS SEED01-13: dữ liệu mẫu, công thức tiền, lịch sử và ca nghiệp vụ.';
GO

-- END database/tests/seed_data.test.sql

-- BEGIN database/tests/trg_ctdh_tinhtien.test.sql
-- Kiểm tra trigger chi tiết bằng hai đơn thử trong một giao dịch, rồi rollback.
SET NOCOUNT ON;

DECLARE @DonA NVARCHAR(20) = N'DH-T1A-01', @DonB NVARCHAR(20) = N'DH-T1A-02';

BEGIN TRY
    BEGIN TRANSACTION;

    INSERT dbo.GIO_HANG (MaGioHang, ThoiDiemTao, ThoiDiemCapNhat, TrangThai, MaKhachHang)
    VALUES
        (N'GH-T1A-01', '2026-11-10T08:30:00', '2026-11-10T09:00:00', N'Đã chuyển thành đơn', N'ND003'),
        (N'GH-T1A-02', '2026-11-10T08:30:00', '2026-11-10T09:00:00', N'Đã chuyển thành đơn', N'ND003');

    INSERT dbo.DON_HANG
        (MaDonHang, ThoiDiemDat, TrangThaiHienTai, PhuongThucTT, PhiGiaoHang, TenNguoiNhan,
         SDTNguoiNhan, SoNhaViTriNhan, DuongNhan, PhuongXaNhan, TinhThanhPhoNhan, MaKhachHang, MaGioHang)
    SELECT d.MaDonHang, '2026-11-10T09:00:00', N'Chờ xác nhận', N'COD', d.PhiGiaoHang,
           dc.TenNguoiNhan, dc.SDTNhanHang, dc.SoNhaViTri, dc.Duong, dc.PhuongXa, dc.TinhThanhPho,
           dc.MaKhachHang, d.MaGioHang
    FROM (VALUES (@DonA, N'GH-T1A-01', 15000), (@DonB, N'GH-T1A-02', 5000))
        AS d(MaDonHang, MaGioHang, PhiGiaoHang)
    CROSS JOIN dbo.DIA_CHI_NHAN_HANG AS dc
    WHERE dc.MaDiaChi = N'DC003';

    IF (SELECT COUNT(*) FROM dbo.DON_HANG WHERE MaDonHang IN (@DonA, @DonB)
          AND TongTienHang = 0 AND TongTienPhaiTra = PhiGiaoHang) <> 2
        THROW 51301, N'CT01: đầu đơn chưa có chi tiết phải phản ánh đúng phí giao hàng.', 1;

    -- Một INSERT, ba dòng, hai đầu đơn. Đơn A có hai dòng cần cộng chung.
    INSERT dbo.CHI_TIET_DON_HANG
        (MaDonHang, STTDong, SoLuong, DonGiaLucDat, MaPhienBan)
    VALUES (@DonA, 1, 2, 35000, N'PB001'), (@DonA, 3, 1, 35000, N'PB001'), (@DonB, 1, 1, 29000, N'PB003');

    IF NOT EXISTS (SELECT 1 FROM dbo.DON_HANG WHERE MaDonHang = @DonA AND TongTienHang = 105000 AND TongTienPhaiTra = 120000)
        OR NOT EXISTS (SELECT 1 FROM dbo.DON_HANG WHERE MaDonHang = @DonB AND TongTienHang = 29000 AND TongTienPhaiTra = 34000)
        OR (SELECT COUNT(*) FROM dbo.CHI_TIET_DON_HANG WHERE MaDonHang IN (@DonA, @DonB) AND ThanhTien = SoLuong * DonGiaLucDat) <> 3
        THROW 51302, N'CT02: INSERT nhiều dòng không cho đúng hai tổng và thành tiền.', 1;

    INSERT dbo.CHI_TIET_DON_HANG
        (MaDonHang, STTDong, SoLuong, DonGiaLucDat, MaPhienBan, STTDongMuaKem)
    VALUES (@DonA, 2, 2, 5000, N'PB014', 1);

    IF NOT EXISTS (SELECT 1 FROM dbo.DON_HANG WHERE MaDonHang = @DonA AND TongTienHang = 115000 AND TongTienPhaiTra = 130000)
        OR NOT EXISTS (SELECT 1 FROM dbo.CHI_TIET_DON_HANG WHERE MaDonHang = @DonA AND STTDong = 2 AND ThanhTien = 10000)
        THROW 51303, N'CT03: tiền topping mua kèm phải được cộng đúng một lần.', 1;

    -- Sửa số ly và số phần cùng lúc. Đồng thời sửa đơn giá lưu trong đơn thử B.
    UPDATE dbo.CHI_TIET_DON_HANG
    SET SoLuong = CASE WHEN MaDonHang = @DonA THEN 3 ELSE 2 END,
        DonGiaLucDat = CASE WHEN MaDonHang = @DonB THEN 30000 ELSE DonGiaLucDat END
    WHERE (MaDonHang = @DonA AND STTDong IN (1, 2)) OR MaDonHang = @DonB;

    IF NOT EXISTS (SELECT 1 FROM dbo.DON_HANG WHERE MaDonHang = @DonA AND TongTienHang = 155000 AND TongTienPhaiTra = 170000)
        OR NOT EXISTS (SELECT 1 FROM dbo.DON_HANG WHERE MaDonHang = @DonB AND TongTienHang = 60000 AND TongTienPhaiTra = 65000)
        OR (SELECT COUNT(*) FROM dbo.CHI_TIET_DON_HANG WHERE MaDonHang IN (@DonA, @DonB) AND ThanhTien = SoLuong * DonGiaLucDat) <> 4
        THROW 51304, N'CT04: UPDATE nhiều dòng không cập nhật đúng số lượng và đơn giá.', 1;

    -- Dòng 3 không gắn topping. Đơn A chỉ xuất hiện ở deleted, đơn B ở inserted.
    UPDATE dbo.CHI_TIET_DON_HANG
    SET MaDonHang = @DonB
    WHERE MaDonHang = @DonA AND STTDong = 3;

    IF NOT EXISTS (SELECT 1 FROM dbo.DON_HANG WHERE MaDonHang = @DonA AND TongTienHang = 120000 AND TongTienPhaiTra = 135000)
        OR NOT EXISTS (SELECT 1 FROM dbo.DON_HANG WHERE MaDonHang = @DonB AND TongTienHang = 95000 AND TongTienPhaiTra = 100000)
        THROW 51305, N'CT05: chuyển dòng phải cập nhật cả đơn nguồn và đích.', 1;

    -- Một DELETE bỏ topping ở A và xóa hết hai dòng ở B.
    DELETE dbo.CHI_TIET_DON_HANG
    WHERE (MaDonHang = @DonA AND STTDong = 2) OR MaDonHang = @DonB;

    IF NOT EXISTS (SELECT 1 FROM dbo.DON_HANG WHERE MaDonHang = @DonA AND TongTienHang = 105000 AND TongTienPhaiTra = 120000)
        OR NOT EXISTS (SELECT 1 FROM dbo.DON_HANG WHERE MaDonHang = @DonB AND TongTienHang = 0 AND TongTienPhaiTra = 5000)
        OR (SELECT COUNT(*) FROM dbo.CHI_TIET_DON_HANG WHERE MaDonHang IN (@DonA, @DonB)) <> 1
        THROW 51306, N'CT06: DELETE nhiều dòng hoặc xử lý đơn mất dòng cuối sai.', 1;

    UPDATE dbo.CHI_TIET_DON_HANG SET SoLuong = 1 WHERE MaDonHang = @DonB;
    IF NOT EXISTS (SELECT 1 FROM dbo.DON_HANG WHERE MaDonHang = @DonB AND TongTienHang = 0 AND TongTienPhaiTra = 5000)
        THROW 51307, N'CT07: UPDATE không trúng dòng đã làm sai tổng.', 1;

    -- Chỉ chỉnh dữ liệu hiện tại. Hai bản chụp ở đơn cũ phải giữ nguyên.
    UPDATE dbo.PHIEN_BAN_SAN_PHAM SET GiaBanHienTai = 48000 WHERE MaPhienBan = N'PB002';
    UPDATE dbo.DIA_CHI_NHAN_HANG SET SoNhaViTri = N'99' WHERE MaDiaChi = N'DC003';

    IF NOT EXISTS (
        SELECT 1 FROM dbo.CHI_TIET_DON_HANG
        WHERE MaDonHang = N'DH0006' AND MaPhienBan = N'PB002' AND DonGiaLucDat = 42000 AND ThanhTien = 84000
    )
        OR NOT EXISTS (SELECT 1 FROM dbo.DON_HANG WHERE MaDonHang = N'DH0006' AND TongTienPhaiTra = 105000)
        OR NOT EXISTS (
            SELECT 1 FROM dbo.DON_HANG WHERE MaDonHang = N'DH0001' AND SoNhaViTriNhan = N'31' AND TongTienPhaiTra = 87000
        )
        THROW 51308, N'CT08: thay đổi giá hiện tại hoặc hồ sơ địa chỉ đã làm lệch bản chụp.', 1;

    ROLLBACK TRANSACTION;
    PRINT N'PASS CT01-08: INSERT/UPDATE/DELETE nhiều dòng, chuyển đơn và giữ bản chụp.';
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0
        ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO

-- END database/tests/trg_ctdh_tinhtien.test.sql

-- BEGIN database/tests/trg_dh_tinhphaitra.test.sql
-- Kiểm tra điều chỉnh tổng phải trả cho hai đơn thử, trước khi có giao dịch thu.
SET NOCOUNT ON;

DECLARE @DonA NVARCHAR(20) = N'DH-T1A-03', @DonB NVARCHAR(20) = N'DH-T1A-04';
DECLARE @ThuXoaDongSauGiam BIT = 0;

BEGIN TRY
    BEGIN TRANSACTION;

    INSERT dbo.GIO_HANG (MaGioHang, ThoiDiemTao, ThoiDiemCapNhat, TrangThai, MaKhachHang)
    VALUES
        (N'GH-T1A-03', '2026-11-10T08:30:00', '2026-11-10T09:00:00', N'Đã chuyển thành đơn', N'ND003'),
        (N'GH-T1A-04', '2026-11-10T08:30:00', '2026-11-10T09:00:00', N'Đã chuyển thành đơn', N'ND003');

    INSERT dbo.DON_HANG
        (MaDonHang, ThoiDiemDat, TrangThaiHienTai, PhuongThucTT, PhiGiaoHang, TenNguoiNhan,
         SDTNguoiNhan, SoNhaViTriNhan, DuongNhan, PhuongXaNhan, TinhThanhPhoNhan, MaKhachHang, MaGioHang, MaGiamGia)
    SELECT d.MaDonHang, '2026-11-10T09:00:00', N'Chờ xác nhận', N'COD', 5000,
           dc.TenNguoiNhan, dc.SDTNhanHang, dc.SoNhaViTri, dc.Duong, dc.PhuongXa, dc.TinhThanhPho,
           dc.MaKhachHang, d.MaGioHang, d.MaGiamGia
    FROM (VALUES (@DonA, N'GH-T1A-03', N'GG001'), (@DonB, N'GH-T1A-04', NULL))
        AS d(MaDonHang, MaGioHang, MaGiamGia)
    CROSS JOIN dbo.DIA_CHI_NHAN_HANG AS dc
    WHERE dc.MaDiaChi = N'DC003';

    INSERT dbo.CHI_TIET_DON_HANG (MaDonHang, STTDong, SoLuong, DonGiaLucDat, MaPhienBan)
    VALUES (@DonA, 1, 2, 35000, N'PB001'), (@DonB, 1, 1, 29000, N'PB003');

    INSERT dbo.CHI_TIET_DON_HANG (MaDonHang, STTDong, SoLuong, DonGiaLucDat, MaPhienBan, STTDongMuaKem)
    VALUES (@DonA, 2, 2, 5000, N'PB014', 1);

    -- Sửa đồng thời hai đầu đơn. Tiền hàng không đổi.
    UPDATE dbo.DON_HANG
    SET PhiGiaoHang = CASE WHEN MaDonHang = @DonA THEN 15000 ELSE 7000 END,
        SoTienGiamGia = CASE WHEN MaDonHang = @DonA THEN 8000 ELSE 0 END
    WHERE MaDonHang IN (@DonA, @DonB);

    IF NOT EXISTS (SELECT 1 FROM dbo.DON_HANG WHERE MaDonHang = @DonA AND TongTienHang = 80000 AND TongTienPhaiTra = 87000)
        OR NOT EXISTS (SELECT 1 FROM dbo.DON_HANG WHERE MaDonHang = @DonB AND TongTienHang = 29000 AND TongTienPhaiTra = 36000)
        OR NOT EXISTS (SELECT 1 FROM dbo.CHI_TIET_DON_HANG WHERE MaDonHang = @DonA AND STTDong = 1 AND ThanhTien = 70000)
        OR NOT EXISTS (SELECT 1 FROM dbo.CHI_TIET_DON_HANG WHERE MaDonHang = @DonA AND STTDong = 2 AND ThanhTien = 10000)
        THROW 51401, N'DH01: sửa phí và tiền giảm hàng loạt phải chỉ đổi tổng phải trả.', 1;

    UPDATE dbo.DON_HANG SET PhiGiaoHang = 0 WHERE MaDonHang = @DonB;
    IF NOT EXISTS (SELECT 1 FROM dbo.DON_HANG WHERE MaDonHang = @DonB AND TongTienHang = 29000 AND TongTienPhaiTra = 29000)
        THROW 51402, N'DH02: chỉ sửa phí cũng phải tính lại tổng phải trả.', 1;

    UPDATE dbo.DON_HANG SET SoTienGiamGia = 0 WHERE MaDonHang = @DonA;
    IF NOT EXISTS (SELECT 1 FROM dbo.DON_HANG WHERE MaDonHang = @DonA AND TongTienHang = 80000 AND TongTienPhaiTra = 95000)
        THROW 51403, N'DH03: chỉ sửa tiền giảm cũng phải tính lại tổng phải trả.', 1;

    UPDATE dbo.DON_HANG SET SoTienGiamGia = 8000 WHERE MaDonHang = @DonA;
    DELETE dbo.CHI_TIET_DON_HANG WHERE MaDonHang = @DonA AND STTDong = 2;

    -- Khi mất dòng cuối, CHECK của đầu đơn phải chặn tiền giảm vượt tổng mới.
    SET @ThuXoaDongSauGiam = 1;
    DELETE dbo.CHI_TIET_DON_HANG WHERE MaDonHang = @DonA AND STTDong = 1;
    THROW 51404, N'DH04: xóa dòng cuối khi còn tiền giảm phải bị chặn.', 1;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0
        ROLLBACK TRANSACTION;

    IF @ThuXoaDongSauGiam = 0 OR ERROR_NUMBER() <> 547 OR CHARINDEX(N'CK_DON_HANG_Tien', ERROR_MESSAGE()) = 0
        THROW;
END CATCH;

IF EXISTS (SELECT 1 FROM dbo.DON_HANG WHERE MaDonHang IN (@DonA, @DonB))
    THROW 51405, N'DH05: dữ liệu đơn thử phải được rollback hết.', 1;

PRINT N'PASS DH01-05: sửa phí/giảm giá, CHECK khi xóa dòng cuối và rollback.';
GO

-- END database/tests/trg_dh_tinhphaitra.test.sql


-- BEGIN database/tests/semantic_1a.test.sql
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

-- END database/tests/semantic_1a.test.sql


PRINT N'PASS 1A: lược đồ, ràng buộc, dữ liệu mẫu, hai trigger tính tiền và kiểm tra SEM bổ sung.';
GO

-- END database/tests/run_1a_tests.sql

GO
-- BEGIN database/tests/crud_2a.test.sql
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

-- END database/tests/crud_2a.test.sql

GO
-- BEGIN database/tests/run_2b_tests.sql
:on error exit
-- BEGIN database/tests/trg_ctdh_muakem.test.sql
SET ANSI_NULLS ON;
SET ANSI_PADDING ON;
SET ANSI_WARNINGS ON;
SET ARITHABORT ON;
SET CONCAT_NULL_YIELDS_NULL ON;
SET QUOTED_IDENTIFIER ON;
SET NUMERIC_ROUNDABORT OFF;
SET NOCOUNT ON;
SET XACT_ABORT ON;
GO

IF @@TRANCOUNT <> 0
    THROW 53999, N'Mở cửa sổ mới, không có giao dịch đang mở, rồi chạy lại test 2B.', 1;

IF OBJECT_ID(N'dbo.vw_ViPhamMuaKem', N'V') IS NULL
   OR NOT EXISTS (SELECT 1 FROM sys.triggers WHERE name = N'trg_CTDH_MuaKem'
                  AND parent_id = OBJECT_ID(N'dbo.CHI_TIET_DON_HANG') AND is_disabled = 0)
   OR NOT EXISTS (SELECT 1 FROM sys.triggers WHERE name = N'trg_PB_MuaKem'
                  AND parent_id = OBJECT_ID(N'dbo.PHIEN_BAN_SAN_PHAM') AND is_disabled = 0)
    THROW 53999, N'TRG00: thiếu view hoặc trigger SC21 của 2B.', 1;

IF (SELECT COUNT(*) FROM sys.trigger_events AS e
    JOIN sys.triggers AS t ON t.object_id = e.object_id
    WHERE t.name = N'trg_CTDH_MuaKem' AND e.is_first = 1 AND e.type_desc IN (N'INSERT', N'UPDATE')) <> 2
    THROW 53999, N'TRG00: trg_CTDH_MuaKem phải chạy đầu tiên cho INSERT và UPDATE.', 1;

IF EXISTS (SELECT 1 FROM dbo.vw_ViPhamMuaKem)
    THROW 53999, N'TRG00: dữ liệu mẫu đang có dòng mua kèm vi phạm SC21.', 1;

PRINT N'PASS TRG00: view, hai trigger, thứ tự First và dữ liệu mẫu hợp lệ.';
GO

DECLARE @DungDon NVARCHAR(MAX) = N'
INSERT dbo.GIO_HANG (MaGioHang, ThoiDiemTao, ThoiDiemCapNhat, TrangThai, MaKhachHang)
VALUES (N''GH-T2B'', ''2026-12-01T09:00:00'', ''2026-12-01T09:10:00'', N''Đã chuyển thành đơn'', N''ND003'');
INSERT dbo.DON_HANG
    (MaDonHang, ThoiDiemDat, TrangThaiHienTai, PhuongThucTT, PhiGiaoHang,
     TenNguoiNhan, SDTNguoiNhan, SoNhaViTriNhan, DuongNhan, PhuongXaNhan, TinhThanhPhoNhan,
     MaKhachHang, MaGioHang)
SELECT N''DH-T2B'', ''2026-12-01T09:10:00'', N''Chờ xác nhận'', N''COD'', 15000,
       TenNguoiNhan, SDTNhanHang, SoNhaViTri, Duong, PhuongXa, TinhThanhPho, MaKhachHang, N''GH-T2B''
FROM dbo.DIA_CHI_NHAN_HANG WHERE MaDiaChi = N''DC003'';
INSERT dbo.CHI_TIET_DON_HANG (MaDonHang, STTDong, SoLuong, DonGiaLucDat, MaPhienBan)
VALUES (N''DH-T2B'', 1, 2, 35000, N''PB001'');
INSERT dbo.CHI_TIET_DON_HANG (MaDonHang, STTDong, SoLuong, DonGiaLucDat, MaPhienBan, STTDongMuaKem)
VALUES (N''DH-T2B'', 2, 2, 5000, N''PB014'', 1);
IF NOT EXISTS (SELECT 1 FROM dbo.DON_HANG WHERE MaDonHang = N''DH-T2B'' AND TongTienHang = 80000 AND TongTienPhaiTra = 95000)
    THROW 53998, N''Dựng đơn thử: gắn 2 phần topping vào 2 ly phải hợp lệ và tiền hàng 80.000đ.'', 1;
';

DECLARE @Ca TABLE (
    ID INT IDENTITY PRIMARY KEY,
    Ma NVARCHAR(10) NOT NULL,
    MoTa NVARCHAR(200) NOT NULL,
    Lenh NVARCHAR(MAX) NOT NULL,
    LoiMongDoi INT NULL,
    PhaiChua NVARCHAR(200) NULL
);

INSERT @Ca (Ma, MoTa, Lenh, LoiMongDoi, PhaiChua) VALUES
(N'TRG01', N'INSERT: gắn đồ uống vào đồ uống',
 N'INSERT dbo.CHI_TIET_DON_HANG (MaDonHang, STTDong, SoLuong, DonGiaLucDat, MaPhienBan, STTDongMuaKem) VALUES (N''DH-T2B'', 3, 1, 29000, N''PB003'', 1);',
 53001, N'Đơn DH-T2B, dòng 3: ''Phin đen đá'' không phải topping'),
(N'TRG02', N'INSERT: gắn topping vào topping',
 N'INSERT dbo.CHI_TIET_DON_HANG (MaDonHang, STTDong, SoLuong, DonGiaLucDat, MaPhienBan, STTDongMuaKem) VALUES (N''DH-T2B'', 3, 2, 7000, N''PB015'', 2);',
 53002, N'dòng 2 là ''Trân châu đen'''),
(N'TRG03', N'INSERT: 3 phần topping cho 2 ly',
 N'INSERT dbo.CHI_TIET_DON_HANG (MaDonHang, STTDong, SoLuong, DonGiaLucDat, MaPhienBan, STTDongMuaKem) VALUES (N''DH-T2B'', 3, 3, 7000, N''PB015'', 1);',
 53003, N'Đơn DH-T2B, dòng 3: 3 phần ''Thạch cà phê'' không chia hết cho 2 ly của dòng 1.'),
(N'TRG04', N'UPDATE vai dòng đồ uống: 2 ly thành 3 ly, topping vẫn 2 phần',
 N'UPDATE dbo.CHI_TIET_DON_HANG SET SoLuong = 3 WHERE MaDonHang = N''DH-T2B'' AND STTDong = 1;',
 53003, N'Đơn DH-T2B, dòng 2: 2 phần ''Trân châu đen'' không chia hết cho 3 ly của dòng 1.'),
(N'TRG05', N'UPDATE vai dòng topping: đổi phiên bản topping thành đồ uống',
 N'UPDATE dbo.CHI_TIET_DON_HANG SET MaPhienBan = N''PB003'' WHERE MaDonHang = N''DH-T2B'' AND STTDong = 2;',
 53001, N'Đơn DH-T2B, dòng 2'),
(N'TRG06', N'UPDATE vai dòng đồ uống: đổi phiên bản đồ uống thành topping',
 N'UPDATE dbo.CHI_TIET_DON_HANG SET MaPhienBan = N''PB015'' WHERE MaDonHang = N''DH-T2B'' AND STTDong = 1;',
 53002, N'dòng 1 là ''Thạch cà phê'''),
(N'TRG07', N'UPDATE: chuyển topping sang mua kèm một dòng topping',
 N'INSERT dbo.CHI_TIET_DON_HANG (MaDonHang, STTDong, SoLuong, DonGiaLucDat, MaPhienBan) VALUES (N''DH-T2B'', 3, 1, 7000, N''PB015'');
   UPDATE dbo.CHI_TIET_DON_HANG SET STTDongMuaKem = 3 WHERE MaDonHang = N''DH-T2B'' AND STTDong = 2;',
 53002, N'dòng 3 là ''Thạch cà phê'''),
(N'TRG08', N'Một câu INSERT 3 dòng, dòng giữa sai: hủy cả câu',
 N'INSERT dbo.CHI_TIET_DON_HANG (MaDonHang, STTDong, SoLuong, DonGiaLucDat, MaPhienBan, STTDongMuaKem)
   VALUES (N''DH-T2B'', 3, 2, 7000, N''PB015'', 1), (N''DH-T2B'', 4, 3, 9000, N''PB016'', 1), (N''DH-T2B'', 5, 2, 8000, N''PB018'', 1);',
 53003, N'dòng 4'),
(N'TRG09', N'UPDATE một câu sửa cả số ly và số phần: hợp lệ',
 N'UPDATE dbo.CHI_TIET_DON_HANG SET SoLuong = 3 WHERE MaDonHang = N''DH-T2B'';
   IF NOT EXISTS (SELECT 1 FROM dbo.DON_HANG WHERE MaDonHang = N''DH-T2B'' AND TongTienHang = 120000)
      OR NOT EXISTS (SELECT 1 FROM dbo.CHI_TIET_DON_HANG WHERE MaDonHang = N''DH-T2B'' AND STTDong = 2 AND ThanhTien = 15000)
       THROW 53998, N''Sai tiền sau khi sửa 3 ly và 3 phần.'', 1;',
 NULL, NULL),
(N'TRG10', N'INSERT nhiều dòng hợp lệ: 4 phần cho 2 ly và một topping mua riêng',
 N'INSERT dbo.CHI_TIET_DON_HANG (MaDonHang, STTDong, SoLuong, DonGiaLucDat, MaPhienBan, STTDongMuaKem)
   VALUES (N''DH-T2B'', 3, 4, 9000, N''PB016'', 1), (N''DH-T2B'', 4, 1, 8000, N''PB018'', NULL);
   IF NOT EXISTS (SELECT 1 FROM dbo.DON_HANG WHERE MaDonHang = N''DH-T2B'' AND TongTienHang = 124000)
       THROW 53998, N''Sai tiền hàng sau khi thêm 2 dòng hợp lệ.'', 1;',
 NULL, NULL),
(N'TRG11', N'UPDATE cột không liên quan (ghi chú, đơn giá): không bị chặn',
 N'UPDATE dbo.CHI_TIET_DON_HANG SET GhiChuTuyChinh = N''Ít đá'', DonGiaLucDat = 6000 WHERE MaDonHang = N''DH-T2B'' AND STTDong = 2;
   IF NOT EXISTS (SELECT 1 FROM dbo.DON_HANG WHERE MaDonHang = N''DH-T2B'' AND TongTienHang = 82000)
       THROW 53998, N''Trigger tính tiền 1A phải vẫn chạy khi sửa đơn giá.'', 1;',
 NULL, NULL),
(N'TRG12', N'PHIEN_BAN: chuyển topping đã bán (PB014) sang sản phẩm đồ uống',
 N'UPDATE dbo.PHIEN_BAN_SAN_PHAM SET MaSanPham = N''SP001'', TenPhienBan = N''Size QA'', DungTichMl = 350, KhoiLuongG = NULL WHERE MaPhienBan = N''PB014'';',
 53004, N'Không thể chuyển phiên bản PB014'),
(N'TRG13', N'PHIEN_BAN: chuyển đồ uống đã bán (PB001) sang sản phẩm topping',
 N'UPDATE dbo.PHIEN_BAN_SAN_PHAM SET MaSanPham = N''SP009'', TenPhienBan = N''Phần QA'', DungTichMl = NULL, KhoiLuongG = 20 WHERE MaPhienBan = N''PB001'';',
 53004, N'Không thể chuyển phiên bản PB001'),
(N'TRG14', N'PHIEN_BAN: đổi topping sang topping khác, đổi giá: không bị chặn',
 N'UPDATE dbo.PHIEN_BAN_SAN_PHAM SET MaSanPham = N''SP013'', TenPhienBan = N''Phần QA'' WHERE MaPhienBan = N''PB017'';
   UPDATE dbo.PHIEN_BAN_SAN_PHAM SET GiaBanHienTai = GiaBanHienTai + 1000 WHERE MaPhienBan = N''PB014'';',
 NULL, NULL);

DECLARE @i INT = 1, @n INT = (SELECT COUNT(*) FROM @Ca),
        @Ma NVARCHAR(10), @MoTa NVARCHAR(200), @Lenh NVARCHAR(MAX), @Loi INT, @PhaiChua NVARCHAR(200),
        @ToanBo NVARCHAR(MAX), @LoiBat INT, @NoiDung NVARCHAR(2048);

WHILE @i <= @n
BEGIN
    SELECT @Ma = Ma, @MoTa = MoTa, @Lenh = Lenh, @Loi = LoiMongDoi, @PhaiChua = PhaiChua
    FROM @Ca WHERE ID = @i;
    SET @ToanBo = CONCAT(@DungDon, @Lenh);
    SET @LoiBat = NULL;

    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC sys.sp_executesql @ToanBo;
        ROLLBACK TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        SELECT @LoiBat = ERROR_NUMBER(), @NoiDung = ERROR_MESSAGE();
    END CATCH;

    IF @Loi IS NULL AND @LoiBat IS NOT NULL
    BEGIN
        SET @NoiDung = CONCAT(@Ma, N' FAIL (lẽ ra hợp lệ): ', @LoiBat, N' - ', @NoiDung);
        THROW 53999, @NoiDung, 1;
    END;
    IF @Loi IS NOT NULL AND @LoiBat IS NULL
    BEGIN
        SET @NoiDung = CONCAT(@Ma, N' FAIL: thao tác vi phạm SC21 không bị chặn.');
        THROW 53999, @NoiDung, 1;
    END;
    IF @Loi IS NOT NULL AND (@LoiBat <> @Loi OR CHARINDEX(@PhaiChua, @NoiDung) = 0)
    BEGIN
        SET @NoiDung = CONCAT(@Ma, N' FAIL: mong đợi lỗi ', @Loi, N' chứa "', @PhaiChua, N'", nhận ', @LoiBat, N' - ', @NoiDung);
        THROW 53999, @NoiDung, 1;
    END;

    PRINT CONCAT(N'PASS ', @Ma, N': ', @MoTa, CASE WHEN @Loi IS NOT NULL THEN CONCAT(N' -> ', @LoiBat, N' ', @NoiDung) END);
    SET @i += 1;
END;

IF EXISTS (SELECT 1 FROM dbo.DON_HANG WHERE MaDonHang = N'DH-T2B')
   OR EXISTS (SELECT 1 FROM dbo.GIO_HANG WHERE MaGioHang = N'GH-T2B')
   OR EXISTS (SELECT 1 FROM dbo.PHIEN_BAN_SAN_PHAM WHERE MaPhienBan IN (N'PB014', N'PB017') AND MaSanPham NOT IN (N'SP009', N'SP012'))
    THROW 53999, N'TRG99: dữ liệu thử chưa được hoàn tác.', 1;

PRINT N'PASS TRG: trigger SC21 của 2B (14 ca, dữ liệu thử đã hoàn tác).';
GO

-- END database/tests/trg_ctdh_muakem.test.sql

-- BEGIN database/tests/sp_thongkebanchay.test.sql
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
SET NOCOUNT ON;
SET XACT_ABORT OFF;
GO

IF OBJECT_ID(N'dbo.sp_ThongKeBanChay', N'P') IS NULL
    THROW 53999, N'TK00: chưa cài dbo.sp_ThongKeBanChay.', 1;
GO

DROP TABLE IF EXISTS #KyVong;
DROP TABLE IF EXISTS #KetQua;

CREATE TABLE #KyVong (
    Ca NVARCHAR(10) NOT NULL,
    XepHang BIGINT NOT NULL,
    MaSanPham NVARCHAR(20) NOT NULL,
    SoDon INT NOT NULL,
    TongSoLuong INT NOT NULL,
    DoanhThu DECIMAL(38,0) NOT NULL,
    DonGiaBinhQuan DECIMAL(19,0) NOT NULL
);

CREATE TABLE #KetQua (
    XepHang BIGINT NULL,
    MaSanPham NVARCHAR(20) NULL,
    TenSanPham NVARCHAR(120) NULL,
    TenDanhMuc NVARCHAR(120) NULL,
    LoaiSanPham NVARCHAR(10) NULL,
    SoDon INT NULL,
    TongSoLuong INT NULL,
    DoanhThu DECIMAL(38,0) NULL,
    DonGiaBinhQuan DECIMAL(19,0) NULL
);

INSERT #KyVong (Ca, XepHang, MaSanPham, SoDon, TongSoLuong, DoanhThu, DonGiaBinhQuan) VALUES
(N'TK01', 1, N'SP005', 3, 36, 1980000, 55000), (N'TK01', 2, N'SP007', 3, 18, 1006000, 55889),
(N'TK01', 3, N'SP001', 4, 19, 825000, 43421), (N'TK01', 4, N'SP003', 2, 16, 784000, 49000),
(N'TK01', 4, N'SP004', 2, 16, 784000, 49000), (N'TK01', 6, N'SP013', 1, 20, 160000, 8000),
(N'TK01', 7, N'SP006', 1, 1, 44000, 44000), (N'TK01', 8, N'SP011', 1, 2, 18000, 9000),
(N'TK01', 9, N'SP009', 1, 2, 10000, 5000),
(N'TK02', 1, N'SP005', 3, 36, 1980000, 55000), (N'TK02', 2, N'SP007', 3, 18, 1006000, 55889),
(N'TK02', 3, N'SP001', 4, 19, 825000, 43421), (N'TK02', 4, N'SP003', 2, 16, 784000, 49000),
(N'TK02', 4, N'SP004', 2, 16, 784000, 49000), (N'TK02', 6, N'SP013', 1, 20, 160000, 8000),
(N'TK03', 1, N'SP005', 3, 36, 1980000, 55000), (N'TK03', 2, N'SP007', 3, 18, 1006000, 55889),
(N'TK03', 3, N'SP001', 4, 19, 825000, 43421), (N'TK03', 4, N'SP013', 1, 20, 160000, 8000),
(N'TK04', 1, N'SP001', 4, 19, 825000, 43421), (N'TK04', 2, N'SP003', 2, 16, 784000, 49000),
(N'TK04', 2, N'SP004', 2, 16, 784000, 49000),
(N'TK05', 1, N'SP005', 3, 36, 1980000, 55000), (N'TK05', 2, N'SP007', 3, 18, 1006000, 55889),
(N'TK05', 3, N'SP001', 5, 21, 909000, 43286), (N'TK05', 4, N'SP003', 2, 16, 784000, 49000),
(N'TK05', 4, N'SP004', 2, 16, 784000, 49000), (N'TK05', 6, N'SP013', 1, 20, 160000, 8000),
(N'TK05', 7, N'SP006', 1, 1, 44000, 44000), (N'TK05', 8, N'SP011', 2, 3, 27000, 9000),
(N'TK05', 9, N'SP009', 1, 2, 10000, 5000),
(N'TK06', 1, N'SP007', 1, 8, 456000, 57000), (N'TK06', 2, N'SP004', 1, 8, 392000, 49000),
(N'TK06', 3, N'SP001', 1, 2, 70000, 35000), (N'TK06', 4, N'SP009', 1, 2, 10000, 5000);

INSERT #KyVong (Ca, XepHang, MaSanPham, SoDon, TongSoLuong, DoanhThu, DonGiaBinhQuan)
SELECT N'TK07', XepHang, MaSanPham, SoDon, TongSoLuong, DoanhThu, DonGiaBinhQuan
FROM #KyVong WHERE Ca = N'TK01';

DECLARE @Ca TABLE (
    ID INT IDENTITY PRIMARY KEY,
    Ca NVARCHAR(10) NOT NULL,
    MoTa NVARCHAR(200) NOT NULL,
    Lenh NVARCHAR(MAX) NOT NULL,
    LoiMongDoi INT NULL
);

INSERT @Ca (Ca, MoTa, Lenh, LoiMongDoi) VALUES
(N'TK01', N'Năm 2026, ngưỡng 1: 9 sản phẩm, SP003 và SP004 đồng hạng 4',
 N'EXEC dbo.sp_ThongKeBanChay @TuNgay = ''2026-01-01'', @DenNgay = ''2026-12-31'', @MaDanhMuc = NULL, @SoLuongToiThieu = 1;', NULL),
(N'TK02', N'HAVING ngưỡng 16: còn 6 sản phẩm',
 N'EXEC dbo.sp_ThongKeBanChay ''2026-01-01'', ''2026-12-31'', NULL, 16;', NULL),
(N'TK03', N'HAVING ngưỡng 17: còn 4 sản phẩm',
 N'EXEC dbo.sp_ThongKeBanChay ''2026-01-01'', ''2026-12-31'', NULL, 17;', NULL),
(N'TK04', N'Danh mục cha DM001 lấy cả DM002 và DM003',
 N'EXEC dbo.sp_ThongKeBanChay ''2026-01-01'', ''2026-12-31'', N''DM001'', 1;', NULL),
(N'TK05', N'Không giới hạn ngày: SP001 có thêm đơn 2025',
 N'EXEC dbo.sp_ThongKeBanChay NULL, NULL, NULL, 1;', NULL),
(N'TK06', N'Tháng 11/2026, ngày kết thúc tính trọn ngày',
 N'EXEC dbo.sp_ThongKeBanChay ''2026-11-01'', ''2026-11-30'', NULL, 1;', NULL),
(N'TK07', N'Mã danh mục chỉ có khoảng trắng được coi là không lọc',
 N'EXEC dbo.sp_ThongKeBanChay ''2026-01-01'', ''2026-12-31'', N''   '', 1;', NULL),
(N'TK08', N'Khoảng ngày không có đơn: 0 dòng',
 N'EXEC dbo.sp_ThongKeBanChay ''2027-01-01'', ''2027-12-31'', NULL, 1;', NULL),
(N'TK09', N'Ngày bắt đầu sau ngày kết thúc',
 N'EXEC dbo.sp_ThongKeBanChay ''2026-12-31'', ''2026-01-01'', NULL, 1;', 53011),
(N'TK10', N'Ngưỡng số lượng âm',
 N'EXEC dbo.sp_ThongKeBanChay ''2026-01-01'', ''2026-12-31'', NULL, -1;', 53012),
(N'TK11', N'Danh mục không tồn tại',
 N'EXEC dbo.sp_ThongKeBanChay ''2026-01-01'', ''2026-12-31'', N''DM999'', 1;', 53013);

DECLARE @i INT = 1, @n INT = (SELECT COUNT(*) FROM @Ca),
        @Ma NVARCHAR(10), @MoTa NVARCHAR(200), @Lenh NVARCHAR(MAX), @Loi INT,
        @LoiBat INT, @NoiDung NVARCHAR(2048), @SoDong INT;

WHILE @i <= @n
BEGIN
    SELECT @Ma = Ca, @MoTa = MoTa, @Lenh = Lenh, @Loi = LoiMongDoi FROM @Ca WHERE ID = @i;
    TRUNCATE TABLE #KetQua;
    SELECT @LoiBat = NULL, @NoiDung = NULL;

    BEGIN TRY
        INSERT #KetQua EXEC sys.sp_executesql @Lenh;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        SELECT @LoiBat = ERROR_NUMBER(), @NoiDung = ERROR_MESSAGE();
    END CATCH;

    IF @Loi IS NOT NULL
    BEGIN
        IF @LoiBat IS NULL OR @LoiBat <> @Loi
        BEGIN
            SET @NoiDung = CONCAT(@Ma, N' FAIL: mong đợi lỗi ', @Loi, N', nhận ', ISNULL(CONVERT(NVARCHAR(12), @LoiBat), N'không lỗi'), N' ', @NoiDung);
            THROW 53999, @NoiDung, 1;
        END;
        PRINT CONCAT(N'PASS ', @Ma, N': ', @MoTa, N' -> ', @LoiBat, N' ', @NoiDung);
    END
    ELSE
    BEGIN
        IF @LoiBat IS NOT NULL
        BEGIN
            SET @NoiDung = CONCAT(@Ma, N' FAIL (lẽ ra chạy được): ', @LoiBat, N' - ', @NoiDung);
            THROW 53999, @NoiDung, 1;
        END;
        IF EXISTS (
            SELECT XepHang, MaSanPham, SoDon, TongSoLuong, DoanhThu, DonGiaBinhQuan FROM #KetQua
            EXCEPT
            SELECT XepHang, MaSanPham, SoDon, TongSoLuong, DoanhThu, DonGiaBinhQuan FROM #KyVong WHERE Ca = @Ma
        ) OR EXISTS (
            SELECT XepHang, MaSanPham, SoDon, TongSoLuong, DoanhThu, DonGiaBinhQuan FROM #KyVong WHERE Ca = @Ma
            EXCEPT
            SELECT XepHang, MaSanPham, SoDon, TongSoLuong, DoanhThu, DonGiaBinhQuan FROM #KetQua
        )
        BEGIN
            SET @NoiDung = CONCAT(@Ma, N' FAIL: kết quả khác kỳ vọng. Xem bảng #KetQua và #KyVong.');
            SELECT N'Thực tế' AS Nguon, * FROM #KetQua;
            SELECT N'Kỳ vọng' AS Nguon, * FROM #KyVong WHERE Ca = @Ma;
            THROW 53999, @NoiDung, 1;
        END;
        SELECT @SoDong = COUNT(*) FROM #KetQua;
        PRINT CONCAT(N'PASS ', @Ma, N': ', @MoTa, N' (', @SoDong, N' dòng).');
    END;
    SET @i += 1;
END;

TRUNCATE TABLE #KetQua;
INSERT #KetQua EXEC dbo.sp_ThongKeBanChay '2026-01-01', '2026-12-31', NULL, 1;
IF NOT EXISTS (SELECT 1 FROM #KetQua WHERE MaSanPham = N'SP013' AND LoaiSanPham = N'Topping' AND TenDanhMuc = N'Topping')
   OR NOT EXISTS (SELECT 1 FROM #KetQua WHERE MaSanPham = N'SP001' AND LoaiSanPham = N'Đồ uống' AND TenDanhMuc = N'Cà phê pha phin')
    THROW 53999, N'TK12 FAIL: sai cột loại sản phẩm hoặc tên danh mục.', 1;
PRINT N'PASS TK12: cột loại sản phẩm và tên danh mục đúng.';

DROP TABLE #KyVong;
DROP TABLE #KetQua;
PRINT N'PASS TK: SP thống kê bán chạy của 2B (12 ca).';
GO

-- END database/tests/sp_thongkebanchay.test.sql

PRINT N'PASS 2B: trigger SC21 và SP thống kê bán chạy.';
GO

-- END database/tests/run_2b_tests.sql

GO
-- BEGIN database/tests/fn_tinhtruocdonhang.test.sql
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

-- END database/tests/fn_tinhtruocdonhang.test.sql

GO
-- Tên file dưới đây là giao diện bàn giao đề xuất cho 3A và 3B.
-- BEGIN database/tests/sp_danhsachphienban.test.sql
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

-- END database/tests/sp_danhsachphienban.test.sql

GO
-- BEGIN database/tests/fn_sotienconphaihoan.test.sql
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
    THROW 56001, N'Chạy test 3B ngoài transaction đang mở.', 1;
IF OBJECT_ID(N'dbo.fn_SoTienConPhaiHoan', N'FN') IS NULL
    THROW 56002, N'Chưa cài hàm dbo.fn_SoTienConPhaiHoan.', 1;
GO

BEGIN TRY
    BEGIN TRANSACTION;

    IF EXISTS (SELECT 1 FROM dbo.NGUOI_DUNG WHERE MaNguoiDung LIKE N'QA3B%')
       OR EXISTS (SELECT 1 FROM dbo.DON_HANG WHERE MaDonHang LIKE N'QA3B%')
        THROW 56003, N'Tiền tố QA3B đã tồn tại; test không ghi đè dữ liệu.', 1;

    IF NOT EXISTS (SELECT 1 FROM dbo.PHIEN_BAN_SAN_PHAM WHERE MaPhienBan = N'PB001')
       OR NOT EXISTS (SELECT 1 FROM dbo.DON_VI_GIAO_HANG WHERE MaDonVi = N'DV001')
        THROW 56004, N'Test cần seed 1A có sẵn PB001 và DV001.', 1;

    INSERT INTO dbo.NGUOI_DUNG (MaNguoiDung, Ho, TenGoi, SoDienThoai)
    VALUES
        (N'QA3B_KH', N'Test', N'Khach 3B', N'0900000301'),
        (N'QA3B_QTV', N'Test', N'Admin 3B', N'0900000302');

    INSERT INTO dbo.KHACH_HANG (MaNguoiDung, NgayBatDau)
    VALUES (N'QA3B_KH', '2026-01-01');

    INSERT INTO dbo.QUAN_TRI_VIEN (MaNguoiDung, MaNhanSu, NgayCapQuyen, TrangThaiQuyen)
    VALUES (N'QA3B_QTV', N'NS_QA3B', '2026-01-01', N'Còn hiệu lực');

    DECLARE @T0 DATETIME2(0) = '2026-11-01 09:00:00';
    DECLARE @T1 DATETIME2(0) = '2026-11-01 09:05:00';
    DECLARE @T2 DATETIME2(0) = '2026-11-01 09:10:00';
    DECLARE @T3 DATETIME2(0) = '2026-11-01 09:15:00';
    DECLARE @T4 DATETIME2(0) = '2026-11-01 09:20:00';

    INSERT INTO dbo.GIO_HANG (MaGioHang, ThoiDiemTao, ThoiDiemCapNhat, TrangThai, MaKhachHang)
    VALUES
        (N'QA3B_GH2A', @T0, @T0, N'Đã chuyển thành đơn', N'QA3B_KH'),
        (N'QA3B_GH2B', @T0, @T0, N'Đã chuyển thành đơn', N'QA3B_KH'),
        (N'QA3B_GH3',  @T0, @T0, N'Đã chuyển thành đơn', N'QA3B_KH'),
        (N'QA3B_GH4',  @T0, @T0, N'Đã chuyển thành đơn', N'QA3B_KH'),
        (N'QA3B_GH5',  @T0, @T0, N'Đã chuyển thành đơn', N'QA3B_KH'),
        (N'QA3B_GH6',  @T0, @T0, N'Đã chuyển thành đơn', N'QA3B_KH');

    INSERT INTO dbo.DON_HANG (
        MaDonHang, ThoiDiemDat, TrangThaiHienTai, PhuongThucTT,
        TenNguoiNhan, SDTNguoiNhan, SoNhaViTriNhan, DuongNhan, PhuongXaNhan, TinhThanhPhoNhan,
        MaKhachHang, MaGioHang, MaDonVi
    )
    VALUES
        (N'QA3B_DH2A', @T0, N'Chờ xác nhận', N'Trực tuyến', N'Test', N'0900000301', N'1', N'A', N'B', N'HCM', N'QA3B_KH', N'QA3B_GH2A', N'DV001'),
        (N'QA3B_DH2B', @T0, N'Chờ xác nhận', N'Trực tuyến', N'Test', N'0900000301', N'1', N'A', N'B', N'HCM', N'QA3B_KH', N'QA3B_GH2B', N'DV001'),
        (N'QA3B_DH3',  @T0, N'Chờ xác nhận', N'Trực tuyến', N'Test', N'0900000301', N'1', N'A', N'B', N'HCM', N'QA3B_KH', N'QA3B_GH3',  N'DV001'),
        (N'QA3B_DH4',  @T0, N'Chờ xác nhận', N'Trực tuyến', N'Test', N'0900000301', N'1', N'A', N'B', N'HCM', N'QA3B_KH', N'QA3B_GH4',  N'DV001'),
        (N'QA3B_DH5',  @T0, N'Chờ xác nhận', N'Trực tuyến', N'Test', N'0900000301', N'1', N'A', N'B', N'HCM', N'QA3B_KH', N'QA3B_GH5',  N'DV001'),
        (N'QA3B_DH6',  @T0, N'Chờ xác nhận', N'COD',        N'Test', N'0900000301', N'1', N'A', N'B', N'HCM', N'QA3B_KH', N'QA3B_GH6',  N'DV001');

    INSERT INTO dbo.CHI_TIET_DON_HANG (MaDonHang, STTDong, SoLuong, DonGiaLucDat, MaPhienBan)
    VALUES
        (N'QA3B_DH2A', 1, 2, 60000, N'PB001'),
        (N'QA3B_DH2B', 1, 2, 60000, N'PB001'),
        (N'QA3B_DH3',  1, 2, 60000, N'PB001'),
        (N'QA3B_DH4',  1, 2, 60000, N'PB001'),
        (N'QA3B_DH5',  1, 2, 60000, N'PB001'),
        (N'QA3B_DH6',  1, 1, 85000, N'PB001');

    UPDATE dbo.DON_HANG SET TrangThaiHienTai = N'Hoàn tất' WHERE MaDonHang = N'QA3B_DH2A';
    UPDATE dbo.DON_HANG SET TrangThaiHienTai = N'Đang giao' WHERE MaDonHang = N'QA3B_DH2B';
    UPDATE dbo.DON_HANG
    SET TrangThaiHienTai = N'Đã hủy', LyDoHuy = N'Test 3B'
    WHERE MaDonHang IN (N'QA3B_DH3', N'QA3B_DH4', N'QA3B_DH5', N'QA3B_DH6');

    INSERT INTO dbo.LICH_SU_TRANG_THAI (MaDonHang, STTTrongDon, TrangThaiTruoc, TrangThaiSau, ThoiDiemThayDoi, MaNguoiDung)
    VALUES
        (N'QA3B_DH3', 1, NULL, N'Chờ xác nhận', @T0, N'QA3B_KH'),
        (N'QA3B_DH3', 2, N'Chờ xác nhận', N'Đã hủy', @T2, N'QA3B_QTV'),
        (N'QA3B_DH4', 1, NULL, N'Chờ xác nhận', @T0, N'QA3B_KH'),
        (N'QA3B_DH4', 2, N'Chờ xác nhận', N'Đã hủy', @T2, N'QA3B_QTV'),
        (N'QA3B_DH5', 1, NULL, N'Chờ xác nhận', @T0, N'QA3B_KH'),
        (N'QA3B_DH5', 2, N'Chờ xác nhận', N'Đã hủy', @T2, N'QA3B_QTV'),
        (N'QA3B_DH6', 1, NULL, N'Chờ xác nhận', @T0, N'QA3B_KH'),
        (N'QA3B_DH6', 2, N'Chờ xác nhận', N'Đã xác nhận', @T1, N'QA3B_QTV'),
        (N'QA3B_DH6', 3, N'Đã xác nhận', N'Đang chuẩn bị', @T1, N'QA3B_QTV'),
        (N'QA3B_DH6', 4, N'Đang chuẩn bị', N'Đang giao', @T1, N'QA3B_QTV'),
        (N'QA3B_DH6', 5, N'Đang giao', N'Đã hủy', @T2, N'QA3B_QTV');

    INSERT INTO dbo.GIAO_DICH_THANH_TOAN (
        MaGiaoDich, LoaiGiaoDich, PhuongThuc, SoTien, ThoiDiemKhoiTao, ThoiDiemHoanTat,
        TrangThai, MaDonHang, MaGiaoDichGoc, MaQTV
    )
    VALUES
        (N'QA3B_GD3_THU',  N'Thu tiền',  N'Trực tuyến', 120000, @T0, @T1,  N'Thành công', N'QA3B_DH3', NULL, NULL),
        (N'QA3B_GD3_HOAN', N'Hoàn tiền', N'Trực tuyến', 120000, @T3, NULL, N'Đang chờ',   N'QA3B_DH3', N'QA3B_GD3_THU', N'QA3B_QTV'),
        (N'QA3B_GD4_THU',  N'Thu tiền',  N'Trực tuyến', 120000, @T0, @T1,  N'Thành công', N'QA3B_DH4', NULL, NULL),
        (N'QA3B_GD4_FAIL', N'Hoàn tiền', N'Trực tuyến', 120000, @T3, @T3,  N'Thất bại',   N'QA3B_DH4', N'QA3B_GD4_THU', N'QA3B_QTV'),
        (N'QA3B_GD5_THU',  N'Thu tiền',  N'Trực tuyến', 120000, @T0, @T1,  N'Thành công', N'QA3B_DH5', NULL, NULL),
        (N'QA3B_GD5_HOAN', N'Hoàn tiền', N'Trực tuyến', 120000, @T3, @T4,  N'Thành công', N'QA3B_DH5', N'QA3B_GD5_THU', N'QA3B_QTV'),
        (N'QA3B_GD6_COD',  N'Thu tiền',  N'COD',        85000,  @T0, @T1,  N'Thành công', N'QA3B_DH6', NULL, NULL);

    DECLARE @KQ TABLE (
        Ca INT PRIMARY KEY,
        MoTa NVARCHAR(150),
        MongDoi DECIMAL(19,0),
        ThucTe DECIMAL(19,0)
    );

    INSERT INTO @KQ (Ca, MoTa, MongDoi, ThucTe)
    VALUES
        (1, N'Ca 1a: Mã đơn NULL', -1, dbo.fn_SoTienConPhaiHoan(NULL)),
        (2, N'Ca 1b: Mã đơn rỗng', -1, dbo.fn_SoTienConPhaiHoan(N'   ')),
        (3, N'Ca 1c: Mã đơn không tồn tại', -1, dbo.fn_SoTienConPhaiHoan(N'QA3B_KHONG_CO')),
        (4, N'Ca 1d: Mã đơn quá 20 ký tự', -1, dbo.fn_SoTienConPhaiHoan(REPLICATE(N'X', 21))),
        (5, N'Ca 2a: Đơn Hoàn tất (chưa hủy)', -2, dbo.fn_SoTienConPhaiHoan(N'QA3B_DH2A')),
        (6, N'Ca 2b: Đơn Đang giao (chưa hủy)', -2, dbo.fn_SoTienConPhaiHoan(N'QA3B_DH2B')),
        (7, N'Ca 3: Đơn Đã hủy còn giao dịch hoàn Đang chờ', -3, dbo.fn_SoTienConPhaiHoan(N'QA3B_DH3')),
        (8, N'Ca 4: Đơn trực tuyến Đã hủy chưa hoàn thành công', 120000, dbo.fn_SoTienConPhaiHoan(N'QA3B_DH4')),
        (9, N'Ca 5: Đơn trực tuyến Đã hủy đã hoàn thành công', 0, dbo.fn_SoTienConPhaiHoan(N'QA3B_DH5')),
        (10, N'Ca 6: Đơn COD giao thất bại chuyển Đã hủy', 0, dbo.fn_SoTienConPhaiHoan(N'QA3B_DH6'));

    SELECT
        Ca,
        MoTa,
        MongDoi,
        ThucTe,
        CASE WHEN ThucTe = MongDoi THEN N'PASS' ELSE N'FAIL' END AS KetQua
    FROM @KQ
    ORDER BY Ca;

    IF EXISTS (SELECT 1 FROM @KQ WHERE ThucTe IS NULL OR ThucTe <> MongDoi)
        THROW 56005, N'FAIL 3B: Có ca kiểm thử fn_SoTienConPhaiHoan không khớp kết quả mong đợi.', 1;

    ROLLBACK TRANSACTION;

    IF EXISTS (SELECT 1 FROM dbo.NGUOI_DUNG WHERE MaNguoiDung LIKE N'QA3B%')
        THROW 56006, N'FAIL 3B: Dữ liệu test chưa được hoàn tác sau ROLLBACK.', 1;

    PRINT N'PASS 3B: Đạt cả 6 kịch bản (10 assertion) cho dbo.fn_SoTienConPhaiHoan; đã ROLLBACK sạch dữ liệu.';
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0
        ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO

-- END database/tests/fn_sotienconphaihoan.test.sql

GO
PRINT N'PASS: toàn bộ các bộ test SQL được include đã hoàn thành.';
GO

-- END database/tests/run_all_tests.sql

GO

-- BEGIN database/schema/extend_storefront.sql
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
COMMIT TRANSACTION;
GO

-- END database/schema/extend_storefront.sql


-- END database/run_all.sql

