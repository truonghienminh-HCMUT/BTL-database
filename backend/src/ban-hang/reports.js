const express = require('express');
const { guard } = require('./auth');
const { summaryFields, summary } = require('./cart');
const { txFields, publicPayment } = require('./orders');
const { route, oneOf, time, range, paging, offset, page, query, transaction } = require('./common');

const router = express.Router();
const admin = guard('QuanTriVien');
const orderMetrics = {
    SoDonHoanTat: 'Hoàn tất', DoanhThuTienMon: 'Hoàn tất', PhiGiaoKhachTra: 'Hoàn tất',
    TongKhachTra: 'Hoàn tất', SoDonDaHuy: 'Đã hủy'
};
const paymentMetrics = {
    TongUngCODDaNhan: ['COD','Thu tiền'], TongThuTrucTuyenMoPhong: ['Trực tuyến','Thu tiền'],
    TongHoanTrucTuyenMoPhong: ['Trực tuyến','Hoàn tiền'], TongTienMatTaiQuan: ['Tiền mặt','Thu tiền']
};
const orderSource = `FROM dbo.DON_HANG d JOIN dbo.LICH_SU_TRANG_THAI h ON h.MaDonHang=d.MaDonHang
  AND h.TrangThaiSau=d.TrangThaiHienTai
  WHERE h.ThoiDiemThayDoi>=@start AND h.ThoiDiemThayDoi<@end`;
const paymentSource = `FROM dbo.GIAO_DICH_THANH_TOAN
  WHERE TrangThai=N'Thành công' AND ThoiDiemHoanTat>=@start AND ThoiDiemHoanTat<@end`;
function dates(req) {
    const { from:start, to:end } = range(req.query, true);
    return { start, end };
}
router.get('/admin/bao-cao/ban-hang', admin, route(async (req, res) => {
    const results = await transaction(tx => query(tx, `SELECT
      COUNT(CASE WHEN h.TrangThaiSau=N'Hoàn tất' THEN 1 END) SoDonHoanTat,
      COALESCE(SUM(CASE WHEN h.TrangThaiSau=N'Hoàn tất' THEN d.TongTienHang-d.SoTienGiamGia END),0) DoanhThuTienMon,
      COALESCE(SUM(CASE WHEN h.TrangThaiSau=N'Hoàn tất' THEN d.PhiGiaoHang END),0) PhiGiaoKhachTra,
      COALESCE(SUM(CASE WHEN h.TrangThaiSau=N'Hoàn tất' THEN d.TongTienPhaiTra END),0) TongKhachTra,
      COUNT(CASE WHEN h.TrangThaiSau=N'Đã hủy' THEN 1 END) SoDonDaHuy
      ${orderSource} AND h.TrangThaiSau IN (N'Hoàn tất',N'Đã hủy');
      SELECT COALESCE(SUM(CASE WHEN PhuongThuc=N'COD' AND LoaiGiaoDich=N'Thu tiền' THEN SoTien END),0) TongUngCODDaNhan,
      COALESCE(SUM(CASE WHEN PhuongThuc=N'Trực tuyến' AND LoaiGiaoDich=N'Thu tiền' THEN SoTien END),0) TongThuTrucTuyenMoPhong,
      COALESCE(SUM(CASE WHEN PhuongThuc=N'Trực tuyến' AND LoaiGiaoDich=N'Hoàn tiền' THEN SoTien END),0) TongHoanTrucTuyenMoPhong,
      COALESCE(SUM(CASE WHEN PhuongThuc=N'Tiền mặt' AND LoaiGiaoDich=N'Thu tiền' THEN SoTien END),0) TongTienMatTaiQuan
      ${paymentSource};`, dates(req)));
    res.json({ ...results.recordsets[0][0], ...results.recordsets[1][0] });
}));
router.get('/admin/bao-cao/ban-hang/chi-tiet', admin, route(async (req, res) => {
    const ChiSo = oneOf(req.query.ChiSo, [...Object.keys(orderMetrics), ...Object.keys(paymentMetrics)]);
    const p = paging(req.query), d = dates(req);
    const byOrder = Object.hasOwn(orderMetrics, ChiSo);
    const filter = byOrder ? orderSource + ' AND h.TrangThaiSau=@st' : paymentSource + ' AND PhuongThuc=@method AND LoaiGiaoDich=@kind';
    const params = byOrder ? { st:orderMetrics[ChiSo] } : { method:paymentMetrics[ChiSo][0], kind:paymentMetrics[ChiSo][1] };
    const projection = byOrder
        ? summaryFields.replace(/\b(MaDonHang|ThoiDiemDat|TrangThaiHienTai|HinhThucNhan|PhuongThucTT|TongTienHang|SoTienGiamGia|PhiGiaoHang|TongTienPhaiTra)\b/g,'d.$1') + ',h.ThoiDiemThayDoi AS ThoiDiem'
        : txFields + ',ThoiDiemHoanTat AS ThoiDiem';
    const result = page(await transaction(tx => query(tx, `SELECT COUNT(*) Total ${filter};
        SELECT ${projection} ${filter} ORDER BY ThoiDiem DESC,${byOrder ? 'd.MaDonHang' : 'MaGiaoDich'} DESC ${offset}`,
    { ...params, ...p, ...d })), p);
    result.DanhSach = result.DanhSach.map(({ ThoiDiem, ...x }) => ({
        ...(byOrder ? summary(x) : publicPayment(x)), ThoiDiem: time(ThoiDiem)
    }));
    res.json({ ...result, ChiSo });
}));
module.exports = router;
