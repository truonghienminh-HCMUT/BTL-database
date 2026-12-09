const { Router } = require('express');
const db = require('../db');
const { batDongBo } = require('../loi');

const router = Router();

router.get('/danh-muc', batDongBo(async (req, res) => {
    const result = await (await db.request()).query(`
        SELECT MaDanhMuc, TenDanhMuc, MaDanhMucCha
        FROM dbo.DANH_MUC
        WHERE DaXoa = 0
        ORDER BY TenDanhMuc, MaDanhMuc;
    `);
    res.json(result.recordset);
}));

router.get('/san-pham', batDongBo(async (req, res) => {
    const result = await (await db.request()).query(`
        SELECT sp.MaSanPham, sp.TenSanPham, sp.TrangThaiKinhDoanh,
               CASE WHEN du.MaSanPham IS NOT NULL AND tp.MaSanPham IS NULL THEN N'Đồ uống'
                    WHEN tp.MaSanPham IS NOT NULL AND du.MaSanPham IS NULL THEN N'Topping'
               END AS LoaiSanPham
        FROM dbo.SAN_PHAM AS sp
        LEFT JOIN dbo.DO_UONG_PHA_CHE AS du ON du.MaSanPham = sp.MaSanPham
        LEFT JOIN dbo.TOPPING AS tp ON tp.MaSanPham = sp.MaSanPham
        ORDER BY sp.TenSanPham, sp.MaSanPham;
    `);
    res.json(result.recordset);
}));

router.get('/khach-hang', batDongBo(async (req, res) => {
    const result = await (await db.request()).query(`
        SELECT nd.MaNguoiDung, nd.Ho, nd.TenGoi, CONVERT(char(10), kh.NgayBatDau, 23) AS NgayBatDau
        FROM dbo.KHACH_HANG AS kh
        JOIN dbo.NGUOI_DUNG AS nd ON nd.MaNguoiDung = kh.MaNguoiDung
        ORDER BY nd.TenGoi, nd.Ho, nd.MaNguoiDung;
    `);
    res.json(result.recordset);
}));

module.exports = router;
