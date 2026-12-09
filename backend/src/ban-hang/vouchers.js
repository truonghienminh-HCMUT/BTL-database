const express = require('express');
const { route, time, now, rows } = require('./common');

const router = express.Router();
const activeVoucher = `m.TrangThai=N'Hoạt động' AND ${now}>=m.ThoiDiemBatDau AND ${now}<m.ThoiDiemKetThuc
    AND (SELECT COUNT_BIG(*) FROM dbo.DON_HANG d WHERE d.MaGiamGia=m.MaDinhDanh
        AND d.TrangThaiHienTai<>N'Đã hủy')<m.GioiHanLuotDung`;

router.get('/voucher', route(async (req, res) => {
    const vouchers = await rows(null, `SELECT m.MaDinhDanh,m.TenChuongTrinh,m.LoaiGiam,m.GiaTriGiam,m.MucGiamToiDa,
        m.GiaTriDonToiThieu,m.ThoiDiemKetThuc,m.ChuoiMaSuDung,
        (SELECT STRING_AGG(CONVERT(nvarchar(max),s.TenSanPham),N', ') WITHIN GROUP (ORDER BY s.TenSanPham)
         FROM dbo.AP_DUNG_MA_GIAM_GIA a JOIN dbo.SAN_PHAM s ON s.MaSanPham=a.MaSanPham
         WHERE a.MaDinhDanh=m.MaDinhDanh AND s.TrangThaiKinhDoanh=N'Đang kinh doanh') AS SanPhamApDung
        FROM dbo.MA_GIAM_GIA m WHERE ${activeVoucher}
        ORDER BY m.ThoiDiemBatDau DESC,m.MaDinhDanh`);
    res.set('Cache-Control', 'no-store');
    res.json({ DanhSach: vouchers.map(v => ({ ...v, ThoiDiemKetThuc: time(v.ThoiDiemKetThuc) })) });
}));

module.exports = { router, activeVoucher };
