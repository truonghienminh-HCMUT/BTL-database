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
