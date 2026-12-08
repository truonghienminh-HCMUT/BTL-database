const { Router } = require('express');
const sql = require('mssql');
const db = require('../db');
const { ApiError, batDongBo } = require('../loi');
const { chuoi, soNguyen, ngay, soNguyenTuSql } = require('../tham-so');

const router = Router();

router.get('/thong-ke/ban-chay', batDongBo(async (req, res) => {
    const query = req.query;
    const tuNgay = ngay(query.TuNgay, 'TuNgay');
    const denNgay = ngay(query.DenNgay, 'DenNgay');
    const maDanhMuc = chuoi(query.MaDanhMuc, 'MaDanhMuc', 20);
    const toiThieu = soNguyen(query.SoLuongToiThieu, 'SoLuongToiThieu', 2147483647, -2147483648);

    const { recordset } = await (await db.request())
        .input('TuNgay', sql.Date, tuNgay)
        .input('DenNgay', sql.Date, denNgay)
        .input('MaDanhMuc', sql.NVarChar(20), maDanhMuc)
        .input('SoLuongToiThieu', sql.Int, toiThieu ?? 1)
        .execute('dbo.sp_ThongKeBanChay');

    res.json(recordset.map(row => ({
        ...row,
        XepHang: soNguyenTuSql(row.XepHang),
        DoanhThu: soNguyenTuSql(row.DoanhThu),
        DonGiaBinhQuan: soNguyenTuSql(row.DonGiaBinhQuan)
    })));
}));

router.get('/khach-hang/:MaKhachHang/xep-hang', batDongBo(async (req, res) => {
    const ma = chuoi(req.params.MaKhachHang, 'MaKhachHang');
    const nam = soNguyen(req.query.Nam, 'Nam', 2147483647, -2147483648);
    const { recordset: [{ XepHang }] } = await (await db.request())
        .input('MaKhachHang', sql.NVarChar(sql.MAX), ma)
        .input('Nam', sql.Int, nam)
        .query('SELECT dbo.fn_XepHangKhachHang(@MaKhachHang, @Nam) AS XepHang;');

    if (XepHang.startsWith('LỖI:')) {
        throw new ApiError(400, 54000, XepHang.slice('LỖI:'.length).trim());
    }
    res.json({ XepHang });
}));

router.get('/don-hang/:MaDonHang/so-tien-hoan', batDongBo(async (req, res) => {
    const ma = chuoi(req.params.MaDonHang, 'MaDonHang');
    const query = await db.request();
    const { recordset: [{ SoTienConPhaiHoan }] } = await query
        .input('MaDonHang', sql.NVarChar(sql.MAX), ma)
        .query('SELECT dbo.fn_SoTienConPhaiHoan(@MaDonHang) AS SoTienConPhaiHoan;')
        .catch(error => {
            if (error.number === 4121) {
                throw new ApiError(503, 0, 'Chức năng tra số tiền hoàn chưa sẵn sàng.');
            }
            throw error;
        });

    const soTien = soNguyenTuSql(SoTienConPhaiHoan);
    const thongBao = {
        [-1]: 'Mã đơn hàng trống hoặc không tồn tại.',
        [-2]: `Đơn ${ma} chưa ở trạng thái Đã hủy.`,
        [-3]: `Đơn ${ma} còn giao dịch đang chờ kết quả.`
    };
    if (thongBao[soTien]) throw new ApiError(400, soTien, thongBao[soTien]);
    if (soTien < 0) throw new Error(`Hàm hoàn tiền trả mã chưa được định nghĩa: ${soTien}`);
    res.json({ SoTienConPhaiHoan: soTien, ThongBao: null });
}));

module.exports = router;
