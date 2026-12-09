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
