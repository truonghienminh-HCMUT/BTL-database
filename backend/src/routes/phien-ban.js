const { Router } = require('express');
const sql = require('mssql');
const db = require('../db');
const { ApiError, batDongBo } = require('../loi');
const { chuoi, soNguyen, quyCach, soNguyenTuSql, khongHopLe } = require('../tham-so');

const router = Router();

router.get('/', batDongBo(async (req, res) => {
    const query = req.query;
    const tuKhoa = chuoi(query.TuKhoa, 'TuKhoa', 200);
    const maDanhMuc = chuoi(query.MaDanhMuc, 'MaDanhMuc', 20);
    const giaTu = soNguyen(query.GiaTu, 'GiaTu');
    const giaDen = soNguyen(query.GiaDen, 'GiaDen');
    const trangThai = chuoi(query.TrangThaiKhaDung, 'TrangThaiKhaDung', 20);
    const sapXepTheo = chuoi(query.SapXepTheo, 'SapXepTheo', 20);
    const chieu = chuoi(query.Chieu, 'Chieu', 4);
    const { recordset } = await (await db.request())
        .input('TuKhoa', sql.NVarChar(200), tuKhoa)
        .input('MaDanhMuc', sql.NVarChar(20), maDanhMuc)
        .input('GiaTu', sql.Decimal(19, 0), giaTu)
        .input('GiaDen', sql.Decimal(19, 0), giaDen)
        .input('TrangThaiKhaDung', sql.NVarChar(20), trangThai)
        .input('SapXepTheo', sql.NVarChar(20), sapXepTheo)
        .input('Chieu', sql.NVarChar(4), chieu)
        .execute('dbo.sp_DanhSachPhienBan');

    res.json(recordset.map(row => ({
        ...row,
        GiaBanHienTai: soNguyenTuSql(row.GiaBanHienTai),
        CoTheXoa: Boolean(row.CoTheXoa)
    })));
}));

async function ghiPhienBan(body, ma, procedure) {
    if (!body || typeof body !== 'object' || Array.isArray(body)) {
        throw khongHopLe('Thân yêu cầu phải là một đối tượng JSON.');
    }
    const maPhienBan = chuoi(ma, 'MaPhienBan');
    const maSanPham = chuoi(body.MaSanPham, 'MaSanPham');
    const ten = chuoi(body.TenPhienBan, 'TenPhienBan');
    const gia = soNguyen(body.GiaBanHienTai, 'GiaBanHienTai');
    const trangThai = chuoi(body.TrangThaiKhaDung, 'TrangThaiKhaDung');
    const dungTich = quyCach(body.DungTichMl, 'DungTichMl');
    const khoiLuong = quyCach(body.KhoiLuongG, 'KhoiLuongG');

    await (await db.request())
        .input('MaPhienBan', sql.NVarChar(sql.MAX), maPhienBan)
        .input('MaSanPham', sql.NVarChar(sql.MAX), maSanPham)
        .input('TenPhienBan', sql.NVarChar(sql.MAX), ten)
        .input('GiaBanHienTai', sql.Decimal(19, 0), gia)
        .input('TrangThaiKhaDung', sql.NVarChar(sql.MAX), trangThai)
        .input('DungTichMl', sql.Decimal(9, 2), dungTich)
        .input('KhoiLuongG', sql.Decimal(9, 2), khoiLuong)
        .execute(procedure);

    return { MaPhienBan: maPhienBan };
}

router.post('/', batDongBo(async (req, res) => {
    const result = await ghiPhienBan(req.body, req.body?.MaPhienBan, 'dbo.sp_ThemPhienBan');
    res.status(201).json(result);
}));

router.put('/:MaPhienBan', batDongBo(async (req, res) => {
    const result = await ghiPhienBan(req.body, req.params.MaPhienBan, 'dbo.sp_SuaPhienBan');
    res.json(result);
}));

router.delete('/:MaPhienBan', batDongBo(async (req, res) => {
    const ma = chuoi(req.params.MaPhienBan, 'MaPhienBan');
    const xacNhan = req.body?.XacNhan;

    if (xacNhan !== undefined) {
        if (typeof xacNhan !== 'string' || !xacNhan.trim()) {
            throw khongHopLe('Vui lòng nhập lại tên sản phẩm để xác nhận xóa.');
        }
        const { recordset } = await (await db.request())
            .input('MaPhienBan', sql.NVarChar(sql.MAX), ma)
            .query(`SELECT sp.TenSanPham
                FROM dbo.PHIEN_BAN_SAN_PHAM pb
                JOIN dbo.SAN_PHAM sp ON sp.MaSanPham = pb.MaSanPham
                WHERE pb.MaPhienBan = @MaPhienBan`);
        const info = recordset[0];
        if (!info) {
            throw new ApiError(404, 52003, 'Không tìm thấy phiên bản.');
        }
        if (xacNhan.trim().normalize('NFC') !== info.TenSanPham.trim().normalize('NFC')) {
            throw khongHopLe(`Tên xác nhận không khớp. Vui lòng nhập lại tên sản phẩm “${info.TenSanPham}”.`);
        }
    }

    const request = (await db.request()).input('MaPhienBan', sql.NVarChar(sql.MAX), ma);
    if (xacNhan !== undefined) request.input('XoaMem', sql.Bit, true);
    await request.execute('dbo.sp_XoaPhienBan');
    res.status(204).end();
}));

module.exports = router;
