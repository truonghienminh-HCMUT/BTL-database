# Hợp đồng lược đồ cơ sở dữ liệu BTL2 CO2013

**CO2013 · 28/11/2026 · Phụ trách: 1A**

Tất cả 22 bảng dùng schema `dbo` trên Microsoft SQL Server 2025 Standard Developer Edition. Mốc lược đồ là trang 1 của `finale 3 2811.drawio` và trang sơ đồ của `EERD(1).drawio`, có thêm ba cột tiền của mục 2.2.2. [Mâu thuẫn và cách xử lý](../report-final/phan-1a.md#ban-giao)

## Kiểu dữ liệu và quy ước ghi

- Mã nhận diện và đầu khóa ngoại cùng kiểu `NVARCHAR(20)`, do lệnh ghi cung cấp. Dùng tiền tố và mã mẫu đã công bố để test. Chuỗi tiếng Việt truyền kiểu Unicode.
- Đơn giá, tổng tiền, phí, giảm giá đã áp dụng và số tiền thanh toán lưu `DECIMAL(19,0)` theo đồng. `GiaTriGiam` lưu `DECIMAL(19,2)` để biểu diễn được tỷ lệ phần trăm lẻ và giá trị mã giảm theo số tiền. Dung tích và khối lượng lưu `DECIMAL(9,2)`.
- Thời điểm lưu `DATETIME2(0)` ở độ chính xác giây. Dữ liệu mẫu dùng giờ địa phương Việt Nam. Ngày sinh, ngày bắt đầu và ngày cấp quyền lưu `DATE`.
- Lược đồ dùng collation mặc định của database mới. SP, hàm và ứng dụng dùng đúng chuỗi trạng thái Unicode ở bảng dưới.
- Khóa ngoại dùng `NO ACTION`. Địa chỉ trên đơn là bản chụp của người nhận, tách khỏi bản ghi địa chỉ lưu. `DonGiaLucDat` là giá trên dòng đã đặt.
- `ThanhTien`, `TongTienHang` và `TongTienPhaiTra` là cột đọc đối với ứng dụng. Khi dựng đơn mới, ghi đầu đơn với phí và `SoTienGiamGia = 0`, ghi chi tiết, sau đó ghi tiền giảm đã tính. Trigger cập nhật ba cột tiền; nếu ghi trực tiếp tổng tiền sai mà vượt qua CHECK/FK thì trigger đầu đơn tính lại từ chi tiết. FK ghép kiểm tra số tiền theo `SoTienGiaoDichKyVong`. Trigger đầu đơn chặn sửa các khoản tiền của đơn COD đã có giao dịch.
- `STTTrongDon` tăng từ 1 theo từng đơn. `LICH_SU_TRANG_THAI` dùng PK `(MaDonHang, STTTrongDon)`. `MaNguoiDung` được để `NULL` khi hệ thống tạo sự kiện.

## Giá trị trạng thái và loại

| Cột | Giá trị lưu |
|---|---|
| `TAI_KHOAN.TrangThai` | `Hoạt động`, `Bị khóa` |
| `QUAN_TRI_VIEN.TrangThaiQuyen` | `Còn hiệu lực`, `Ngừng hiệu lực` |
| `SAN_PHAM.TrangThaiKinhDoanh` | `Đang kinh doanh`, `Ngừng kinh doanh` |
| `PHIEN_BAN_SAN_PHAM.TrangThaiKhaDung` | `Đang bán`, `Tạm hết`, `Không khả dụng` |
| `GIO_HANG.TrangThai` | `Đang hoạt động`, `Đã chuyển thành đơn`, `Đã bỏ` |
| `DON_HANG.TrangThaiHienTai`, `LICH_SU_TRANG_THAI.TrangThaiSau` | `Chờ xác nhận`, `Đã xác nhận`, `Đang chuẩn bị`, `Đang giao`, `Hoàn tất`, `Đã hủy` |
| `LICH_SU_TRANG_THAI.TrangThaiTruoc` | `NULL` ở bước 1, các trạng thái trước hợp lệ theo sơ đồ chuyển trạng thái ở [SC11–SC13](../report-final/phan-1a.md#sc01-sc21) |
| `DON_HANG.PhuongThucTT`, `GIAO_DICH_THANH_TOAN.PhuongThuc` | `COD`, `Trực tuyến` |
| `GIAO_DICH_THANH_TOAN.LoaiGiaoDich` | `Thu tiền`, `Hoàn tiền` |
| `GIAO_DICH_THANH_TOAN.TrangThai` | `Đang chờ`, `Thành công`, `Thất bại` |
| `MA_GIAM_GIA.TrangThai`, `DON_VI_GIAO_HANG.TrangThai` | `Hoạt động`, `Ngừng hoạt động` |
| `MA_GIAM_GIA.LoaiGiam` | `Số tiền`, `Phần trăm` |
| `DANH_GIA.TrangThai` | `Hiển thị`, `Bị ẩn` |

Quy ước kiểu và chuỗi trạng thái ở trên dùng để đồng bộ tham số của SP, kết quả của hàm và API. 2C đối chiếu với hợp đồng SQL trước khi merge. Mọi thay đổi tên cột, kiểu hoặc miền giá trị phải được thống nhất với nhóm.

## Cột cần dùng khi tích hợp

| Vai và tác vụ | Điểm nối |
|---|---|
| 2A · CRUD phiên bản | `PHIEN_BAN_SAN_PHAM` lưu `MaPhienBan`, `MaSanPham`, `TenPhienBan`, `GiaBanHienTai`, `TrangThaiKhaDung`, `DungTichMl`, `KhoiLuongG`. Dùng lớp con sản phẩm để xác định quy cách. FK ở hai bảng chi tiết bảo toàn bản ghi đã dùng. |
| 2B · SC21 | `CHI_TIET_DON_HANG` có khóa `(MaDonHang, STTDong)` và `STTDongMuaKem`. Join qua `PHIEN_BAN_SAN_PHAM` để xác định `TOPPING` và `DO_UONG_PHA_CHE`. Trigger SC21 nên bỏ qua lần cập nhật chỉ có `ThanhTien` do trigger 1A sinh ra. |
| 2B · Thống kê bán chạy | Đọc `DON_HANG.ThoiDiemDat`, `TrangThaiHienTai`, `CHI_TIET_DON_HANG.SoLuong` và `ThanhTien`. |
| 2C · Xếp hạng khách | Nối `KHACH_HANG.MaNguoiDung` với `DON_HANG.MaKhachHang`. Đọc `NgayBatDau`, `ThoiDiemDat`, `TrangThaiHienTai` và `TongTienPhaiTra`. |
| 3A · Danh sách phiên bản | Nối phiên bản với `SAN_PHAM`, `DANH_MUC` và lớp con. Chuỗi cha–con qua `DANH_MUC.MaDanhMucCha`. |
| 3B · Số tiền còn phải hoàn | Đọc `DON_HANG.TrangThaiHienTai`, `GIAO_DICH_THANH_TOAN.LoaiGiaoDich`, `PhuongThuc`, `TrangThai`, `SoTien` và `MaGiaoDichGoc`. |

## Danh mục cột và khóa

Dấu — ở cột Cho NULL chỉ `NOT NULL`. Dấu — ở cột Mặc định chỉ cột chưa khai báo `DEFAULT`.

Kiểu, NULL, giá trị mặc định và khóa dưới đây lấy từ [create_tables.sql](../../../database/schema/create_tables.sql). Các `CHECK` theo nghiệp vụ được giải thích trong [bảng SC01–SC21](../report-final/phan-1a.md#sc01-sc21).

### 1. NGUOI_DUNG

**PK** `(MaNguoiDung)`.

| Cột | Kiểu | Cho NULL | Mặc định |
|---|---|:---:|:---:|
| `MaNguoiDung` | `NVARCHAR(20)` | — | — |
| `Ho` | `NVARCHAR(60)` | — | — |
| `TenGoi` | `NVARCHAR(60)` | — | — |
| `SoDienThoai` | `NVARCHAR(20)` | — | — |
| `Email` | `NVARCHAR(254)` | Có | — |
| `NgaySinh` | `DATE` | Có | — |
| `GioiTinh` | `NVARCHAR(30)` | Có | — |

### 2. TAI_KHOAN

**PK** `(MaTaiKhoan)`.

**UNIQUE** `(TenDangNhap)`, `(MaNguoiDung)`.

**FK**

- `(MaNguoiDung)` → `dbo.NGUOI_DUNG(MaNguoiDung)`.

| Cột | Kiểu | Cho NULL | Mặc định |
|---|---|:---:|:---:|
| `MaTaiKhoan` | `NVARCHAR(20)` | — | — |
| `TenDangNhap` | `NVARCHAR(64)` | — | — |
| `MatKhauHash` | `NVARCHAR(255)` | — | — |
| `ThoiDiemTao` | `DATETIME2(0)` | — | — |
| `TrangThai` | `NVARCHAR(20)` | — | — |
| `MaNguoiDung` | `NVARCHAR(20)` | — | — |

### 3. KHACH_HANG

**PK** `(MaNguoiDung)`.

**FK**

- `(MaNguoiDung)` → `dbo.NGUOI_DUNG(MaNguoiDung)`.

| Cột | Kiểu | Cho NULL | Mặc định |
|---|---|:---:|:---:|
| `MaNguoiDung` | `NVARCHAR(20)` | — | — |
| `NgayBatDau` | `DATE` | — | — |

### 4. QUAN_TRI_VIEN

**PK** `(MaNguoiDung)`.

**UNIQUE** `(MaNhanSu)`.

**FK**

- `(MaNguoiDung)` → `dbo.NGUOI_DUNG(MaNguoiDung)`.

| Cột | Kiểu | Cho NULL | Mặc định |
|---|---|:---:|:---:|
| `MaNguoiDung` | `NVARCHAR(20)` | — | — |
| `MaNhanSu` | `NVARCHAR(20)` | — | — |
| `NgayCapQuyen` | `DATE` | — | — |
| `TrangThaiQuyen` | `NVARCHAR(20)` | — | — |

### 5. DIA_CHI_NHAN_HANG

**PK** `(MaDiaChi)`.

**FK**

- `(MaKhachHang)` → `dbo.KHACH_HANG(MaNguoiDung)`.

| Cột | Kiểu | Cho NULL | Mặc định |
|---|---|:---:|:---:|
| `MaDiaChi` | `NVARCHAR(20)` | — | — |
| `TenNguoiNhan` | `NVARCHAR(120)` | — | — |
| `SDTNhanHang` | `NVARCHAR(20)` | — | — |
| `NhanDiaChi` | `NVARCHAR(50)` | — | — |
| `SoNhaViTri` | `NVARCHAR(120)` | — | — |
| `Duong` | `NVARCHAR(120)` | — | — |
| `PhuongXa` | `NVARCHAR(100)` | — | — |
| `TinhThanhPho` | `NVARCHAR(100)` | — | — |
| `MaKhachHang` | `NVARCHAR(20)` | — | — |

### 6. DANH_MUC

**PK** `(MaDanhMuc)`.

**FK**

- `(MaDanhMucCha)` → `dbo.DANH_MUC(MaDanhMuc)`.

| Cột | Kiểu | Cho NULL | Mặc định |
|---|---|:---:|:---:|
| `MaDanhMuc` | `NVARCHAR(20)` | — | — |
| `TenDanhMuc` | `NVARCHAR(120)` | — | — |
| `MoTa` | `NVARCHAR(500)` | Có | — |
| `MaDanhMucCha` | `NVARCHAR(20)` | Có | — |

### 7. SAN_PHAM

**PK** `(MaSanPham)`.

**FK**

- `(MaDanhMuc)` → `dbo.DANH_MUC(MaDanhMuc)`.

| Cột | Kiểu | Cho NULL | Mặc định |
|---|---|:---:|:---:|
| `MaSanPham` | `NVARCHAR(20)` | — | — |
| `TenSanPham` | `NVARCHAR(120)` | — | — |
| `MoTa` | `NVARCHAR(500)` | Có | — |
| `TrangThaiKinhDoanh` | `NVARCHAR(20)` | — | — |
| `MaDanhMuc` | `NVARCHAR(20)` | — | — |

### 8. HINH_ANH_SAN_PHAM

**PK** `(MaSanPham, URLHinhAnh)`.

**FK**

- `(MaSanPham)` → `dbo.SAN_PHAM(MaSanPham)`.

| Cột | Kiểu | Cho NULL | Mặc định |
|---|---|:---:|:---:|
| `MaSanPham` | `NVARCHAR(20)` | — | — |
| `URLHinhAnh` | `NVARCHAR(400)` | — | — |

### 9. DO_UONG_PHA_CHE

**PK** `(MaSanPham)`.

**FK**

- `(MaSanPham)` → `dbo.SAN_PHAM(MaSanPham)`.

| Cột | Kiểu | Cho NULL | Mặc định |
|---|---|:---:|:---:|
| `MaSanPham` | `NVARCHAR(20)` | — | — |
| `HinhThucPhucVu` | `NVARCHAR(50)` | — | — |
| `ThoiGianChuanBi` | `SMALLINT` | — | — |

### 10. TOPPING

**PK** `(MaSanPham)`.

**FK**

- `(MaSanPham)` → `dbo.SAN_PHAM(MaSanPham)`.

| Cột | Kiểu | Cho NULL | Mặc định |
|---|---|:---:|:---:|
| `MaSanPham` | `NVARCHAR(20)` | — | — |

### 11. PHIEN_BAN_SAN_PHAM

**PK** `(MaPhienBan)`.

**UNIQUE** `(MaSanPham, TenPhienBan)`.

**FK**

- `(MaSanPham)` → `dbo.SAN_PHAM(MaSanPham)`.

| Cột | Kiểu | Cho NULL | Mặc định |
|---|---|:---:|:---:|
| `MaPhienBan` | `NVARCHAR(20)` | — | — |
| `TenPhienBan` | `NVARCHAR(80)` | — | — |
| `GiaBanHienTai` | `DECIMAL(19,0)` | — | — |
| `TrangThaiKhaDung` | `NVARCHAR(20)` | — | — |
| `DungTichMl` | `DECIMAL(9,2)` | Có | — |
| `KhoiLuongG` | `DECIMAL(9,2)` | Có | — |
| `MaSanPham` | `NVARCHAR(20)` | — | — |

### 12. MA_GIAM_GIA

**PK** `(MaDinhDanh)`.

**UNIQUE** `(ChuoiMaSuDung)`.

| Cột | Kiểu | Cho NULL | Mặc định |
|---|---|:---:|:---:|
| `MaDinhDanh` | `NVARCHAR(20)` | — | — |
| `ChuoiMaSuDung` | `NVARCHAR(32)` | — | — |
| `TenChuongTrinh` | `NVARCHAR(120)` | — | — |
| `ThoiDiemBatDau` | `DATETIME2(0)` | — | — |
| `ThoiDiemKetThuc` | `DATETIME2(0)` | — | — |
| `TrangThai` | `NVARCHAR(20)` | — | — |
| `LoaiGiam` | `NVARCHAR(20)` | — | — |
| `GiaTriGiam` | `DECIMAL(19,2)` | — | — |
| `MucGiamToiDa` | `DECIMAL(19,0)` | Có | — |
| `GiaTriDonToiThieu` | `DECIMAL(19,0)` | — | — |
| `GioiHanLuotDung` | `INT` | — | — |

### 13. AP_DUNG_MA_GIAM_GIA

**PK** `(MaDinhDanh, MaSanPham)`.

**FK**

- `(MaDinhDanh)` → `dbo.MA_GIAM_GIA(MaDinhDanh)`.
- `(MaSanPham)` → `dbo.SAN_PHAM(MaSanPham)`.

| Cột | Kiểu | Cho NULL | Mặc định |
|---|---|:---:|:---:|
| `MaDinhDanh` | `NVARCHAR(20)` | — | — |
| `MaSanPham` | `NVARCHAR(20)` | — | — |

### 14. DON_VI_GIAO_HANG

**PK** `(MaDonVi)`.

| Cột | Kiểu | Cho NULL | Mặc định |
|---|---|:---:|:---:|
| `MaDonVi` | `NVARCHAR(20)` | — | — |
| `TenDonVi` | `NVARCHAR(120)` | — | — |
| `Email` | `NVARCHAR(254)` | Có | — |
| `TrangThai` | `NVARCHAR(20)` | — | — |

### 15. SDT_DON_VI_GIAO_HANG

**PK** `(MaDonVi, SoDienThoai)`.

**FK**

- `(MaDonVi)` → `dbo.DON_VI_GIAO_HANG(MaDonVi)`.

| Cột | Kiểu | Cho NULL | Mặc định |
|---|---|:---:|:---:|
| `MaDonVi` | `NVARCHAR(20)` | — | — |
| `SoDienThoai` | `NVARCHAR(20)` | — | — |

### 16. GIO_HANG

**PK** `(MaGioHang)`.

**UNIQUE** `(MaGioHang, MaKhachHang)`.

**Chỉ mục duy nhất có lọc**

- `(MaKhachHang)` khi `TrangThai = N'Đang hoạt động'`.

**FK**

- `(MaKhachHang)` → `dbo.KHACH_HANG(MaNguoiDung)`.

| Cột | Kiểu | Cho NULL | Mặc định |
|---|---|:---:|:---:|
| `MaGioHang` | `NVARCHAR(20)` | — | — |
| `ThoiDiemTao` | `DATETIME2(0)` | — | — |
| `ThoiDiemCapNhat` | `DATETIME2(0)` | — | — |
| `TrangThai` | `NVARCHAR(24)` | — | — |
| `MaKhachHang` | `NVARCHAR(20)` | — | — |

### 17. CHI_TIET_GIO_HANG

**PK** `(MaGioHang, STTDong)`.

**FK**

- `(MaGioHang)` → `dbo.GIO_HANG(MaGioHang)`.
- `(MaPhienBan)` → `dbo.PHIEN_BAN_SAN_PHAM(MaPhienBan)`.
- `(MaGioHang, STTDongMuaKem)` → `dbo.CHI_TIET_GIO_HANG(MaGioHang, STTDong)`.

| Cột | Kiểu | Cho NULL | Mặc định |
|---|---|:---:|:---:|
| `MaGioHang` | `NVARCHAR(20)` | — | — |
| `STTDong` | `INT` | — | — |
| `SoLuong` | `INT` | — | — |
| `GhiChuTuyChinh` | `NVARCHAR(250)` | Có | — |
| `MaPhienBan` | `NVARCHAR(20)` | — | — |
| `STTDongMuaKem` | `INT` | Có | — |

### 18. DON_HANG

**PK** `(MaDonHang)`.

**UNIQUE** `(MaGioHang)`, `(MaDonHang, MaKhachHang)`, `(MaDonHang, PhuongThucTT, SoTienGiaoDichKyVong)`.

**FK**

- `(MaKhachHang)` → `dbo.KHACH_HANG(MaNguoiDung)`.
- `(MaGioHang, MaKhachHang)` → `dbo.GIO_HANG(MaGioHang, MaKhachHang)`.
- `(MaGiamGia)` → `dbo.MA_GIAM_GIA(MaDinhDanh)`.
- `(MaDonVi)` → `dbo.DON_VI_GIAO_HANG(MaDonVi)`.

| Cột | Kiểu | Cho NULL | Mặc định |
|---|---|:---:|:---:|
| `MaDonHang` | `NVARCHAR(20)` | — | — |
| `ThoiDiemDat` | `DATETIME2(0)` | — | — |
| `TrangThaiHienTai` | `NVARCHAR(20)` | — | — |
| `PhuongThucTT` | `NVARCHAR(20)` | — | — |
| `PhiGiaoHang` | `DECIMAL(19,0)` | — | `0` |
| `SoTienGiamGia` | `DECIMAL(19,0)` | — | `0` |
| `LyDoHuy` | `NVARCHAR(250)` | Có | — |
| `GhiChuChung` | `NVARCHAR(250)` | Có | — |
| `TenNguoiNhan` | `NVARCHAR(120)` | — | — |
| `SDTNguoiNhan` | `NVARCHAR(20)` | — | — |
| `SoNhaViTriNhan` | `NVARCHAR(120)` | — | — |
| `DuongNhan` | `NVARCHAR(120)` | — | — |
| `PhuongXaNhan` | `NVARCHAR(100)` | — | — |
| `TinhThanhPhoNhan` | `NVARCHAR(100)` | — | — |
| `MaKhachHang` | `NVARCHAR(20)` | — | — |
| `MaGioHang` | `NVARCHAR(20)` | — | — |
| `MaGiamGia` | `NVARCHAR(20)` | Có | — |
| `MaDonVi` | `NVARCHAR(20)` | Có | — |
| `MaVanDon` | `NVARCHAR(40)` | Có | — |
| `TongTienHang` | `DECIMAL(19,0)` | — | `0` |
| `TongTienPhaiTra` | `DECIMAL(19,0)` | — | `0` |
| `SoTienGiaoDichKyVong` | `DECIMAL(19,0)` | — | Cột suy diễn `PERSISTED`: COD dùng tiền hàng sau giảm, trực tuyến dùng tổng khách phải trả. |

### 19. CHI_TIET_DON_HANG

**PK** `(MaDonHang, STTDong)`.

**FK**

- `(MaDonHang)` → `dbo.DON_HANG(MaDonHang)`.
- `(MaPhienBan)` → `dbo.PHIEN_BAN_SAN_PHAM(MaPhienBan)`.
- `(MaDonHang, STTDongMuaKem)` → `dbo.CHI_TIET_DON_HANG(MaDonHang, STTDong)`.

| Cột | Kiểu | Cho NULL | Mặc định |
|---|---|:---:|:---:|
| `MaDonHang` | `NVARCHAR(20)` | — | — |
| `STTDong` | `INT` | — | — |
| `SoLuong` | `INT` | — | — |
| `DonGiaLucDat` | `DECIMAL(19,0)` | — | — |
| `GhiChuTuyChinh` | `NVARCHAR(250)` | Có | — |
| `MaPhienBan` | `NVARCHAR(20)` | — | — |
| `STTDongMuaKem` | `INT` | Có | — |
| `ThanhTien` | `DECIMAL(19,0)` | — | `0` |

### 20. LICH_SU_TRANG_THAI

**PK** `(MaDonHang, STTTrongDon)`.

**Chỉ mục duy nhất có lọc**

- `(MaDonHang)` khi `TrangThaiSau = N'Đang giao'`.

**FK**

- `(MaDonHang)` → `dbo.DON_HANG(MaDonHang)`.
- `(MaNguoiDung)` → `dbo.NGUOI_DUNG(MaNguoiDung)`.

| Cột | Kiểu | Cho NULL | Mặc định |
|---|---|:---:|:---:|
| `MaDonHang` | `NVARCHAR(20)` | — | — |
| `STTTrongDon` | `INT` | — | — |
| `TrangThaiTruoc` | `NVARCHAR(20)` | Có | — |
| `TrangThaiSau` | `NVARCHAR(20)` | — | — |
| `ThoiDiemThayDoi` | `DATETIME2(0)` | — | — |
| `GhiChu` | `NVARCHAR(250)` | Có | — |
| `MaNguoiDung` | `NVARCHAR(20)` | Có | — |

### 21. GIAO_DICH_THANH_TOAN

**PK** `(MaGiaoDich)`.

**UNIQUE** `(MaDonHang, MaGiaoDich)`.

**Chỉ mục duy nhất có lọc**

- `(MaDonHang)` khi `LoaiGiaoDich = N'Thu tiền' AND TrangThai IN (N'Đang chờ', N'Thành công')`.
- `(MaGiaoDichGoc)` khi `LoaiGiaoDich = N'Hoàn tiền' AND TrangThai IN (N'Đang chờ', N'Thành công')`.

**FK**

- `(MaDonHang, PhuongThuc, SoTien)` → `dbo.DON_HANG(MaDonHang, PhuongThucTT, SoTienGiaoDichKyVong)`.
- `(MaDonHang, MaGiaoDichGoc)` → `dbo.GIAO_DICH_THANH_TOAN(MaDonHang, MaGiaoDich)`.
- `(MaQTV)` → `dbo.QUAN_TRI_VIEN(MaNguoiDung)`.

| Cột | Kiểu | Cho NULL | Mặc định |
|---|---|:---:|:---:|
| `MaGiaoDich` | `NVARCHAR(20)` | — | — |
| `LoaiGiaoDich` | `NVARCHAR(20)` | — | — |
| `PhuongThuc` | `NVARCHAR(20)` | — | — |
| `SoTien` | `DECIMAL(19,0)` | — | — |
| `ThoiDiemKhoiTao` | `DATETIME2(0)` | — | — |
| `ThoiDiemHoanTat` | `DATETIME2(0)` | Có | — |
| `TrangThai` | `NVARCHAR(20)` | — | — |
| `MaThamChieuDoiTac` | `NVARCHAR(80)` | Có | — |
| `MaDonHang` | `NVARCHAR(20)` | — | — |
| `MaGiaoDichGoc` | `NVARCHAR(20)` | Có | — |
| `MaQTV` | `NVARCHAR(20)` | Có | — |

### 22. DANH_GIA

**PK** `(MaDanhGia)`.

**UNIQUE** `(MaDonHang, STTDong)`.

**FK**

- `(MaKhachHang)` → `dbo.KHACH_HANG(MaNguoiDung)`.
- `(MaDonHang, MaKhachHang)` → `dbo.DON_HANG(MaDonHang, MaKhachHang)`.
- `(MaDonHang, STTDong)` → `dbo.CHI_TIET_DON_HANG(MaDonHang, STTDong)`.

| Cột | Kiểu | Cho NULL | Mặc định |
|---|---|:---:|:---:|
| `MaDanhGia` | `NVARCHAR(20)` | — | — |
| `SoSao` | `TINYINT` | — | — |
| `NoiDung` | `NVARCHAR(1000)` | Có | — |
| `ThoiDiemTao` | `DATETIME2(0)` | — | — |
| `TrangThai` | `NVARCHAR(20)` | — | — |
| `MaKhachHang` | `NVARCHAR(20)` | — | — |
| `MaDonHang` | `NVARCHAR(20)` | — | — |
| `STTDong` | `INT` | — | — |

## Quy tắc ghi dữ liệu và kiểm tra liên bảng

- `UX_GIAO_DICH_THANH_TOAN_ThamChieu`: UNIQUE filtered index trên `(PhuongThuc, MaThamChieuDoiTac)` khi mã tham chiếu khác NULL. Giả định mỗi phương thức có một không gian mã đối tác; callback lặp phải cập nhật bản ghi có sẵn, không INSERT mới.
- Trigger tại `database/triggers/business/trg_1a_semantic.sql` thuộc 1A. 2A vẫn phải kiểm tra quy cách và trả thông báo lỗi chi tiết trước DML; không đổi `MaSanPham` của phiên bản đã có lịch sử nếu làm sai nghĩa dòng hàng. 2B vẫn viết trigger mua kèm trên **CHI_TIET_DON_HANG**; trigger 1A chỉ kiểm tra **CHI_TIET_GIO_HANG**.
- Khi cập nhật số ly và số phần topping trên giỏ, ghi các dòng trong một câu lệnh theo tập để trạng thái sau DML hợp lệ. Khi ghi khoản giảm, dùng công thức trên tổng đã tính; khoản 0 trong bước dựng đơn là trạng thái trung gian được phép.
- Mã lỗi 51601–51608 dành cho 1A. Xem [mã lỗi và kiểm thử trong báo cáo](../report-final/phan-1a.md#rang-buoc-lien-bang).
