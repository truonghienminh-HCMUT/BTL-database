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
