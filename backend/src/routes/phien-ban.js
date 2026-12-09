const { Router } = require('express');
const sql = require('mssql');
const db = require('../db');
const { ApiError, batDongBo } = require('../loi');
const { chuoi, soNguyen, quyCach, soNguyenTuSql, khongHopLe } = require('../tham-so');

const router = Router();

function boDauTiengViet(value) {
    return String(value ?? '')
        .normalize('NFD')
        .replace(/[\u0300-\u036f]/g, '')
        .replace(/đ/g, 'd')
        .replace(/Đ/g, 'D')
        .trim()
        .replace(/\s+/g, ' ')
        .toLowerCase();
}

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
            throw khongHopLe('Vui lòng nhập lệnh xác nhận xóa.');
        }
        const { recordset } = await (await db.request())
            .input('MaPhienBan', sql.NVarChar(20), ma)
            .query(`SELECT pb.MaPhienBan, sp.TenSanPham
                FROM dbo.PHIEN_BAN_SAN_PHAM pb
                JOIN dbo.SAN_PHAM sp ON sp.MaSanPham = pb.MaSanPham
                WHERE pb.MaPhienBan = @MaPhienBan`);
        const info = recordset[0];
        if (!info) {
            throw new ApiError(404, 52003, 'Không tìm thấy phiên bản.');
        }
        const lenhDung = `sudo dellete ${boDauTiengViet(info.TenSanPham)}`;
        if (xacNhan.trim().replace(/\s+/g, ' ').toLowerCase() !== lenhDung) {
            throw khongHopLe(`Sai lệnh xác nhận. Vui lòng nhập chính xác: ${lenhDung}`);
        }
    }

    try {
        await (await db.request())
            .input('MaPhienBan', sql.NVarChar(sql.MAX), ma)
            .execute('dbo.sp_XoaPhienBan');
    } catch (error) {
        if (xacNhan !== undefined && [52013, 52014, 52015].includes(error.number)) {
            await (await db.request())
                .input('MaPhienBan', sql.NVarChar(20), ma)
                .query(`SET XACT_ABORT ON;
                    BEGIN TRANSACTION;
                    DELETE c
                    FROM dbo.CHI_TIET_GIO_HANG c
                    JOIN dbo.GIO_HANG g ON g.MaGioHang = c.MaGioHang AND g.TrangThai = N'Đang hoạt động'
                    WHERE c.STTDongMuaKem IN (
                        SELECT p.STTDong FROM dbo.CHI_TIET_GIO_HANG p
                        WHERE p.MaGioHang = c.MaGioHang AND p.MaPhienBan = @MaPhienBan
                    );
                    DELETE c
                    FROM dbo.CHI_TIET_GIO_HANG c
                    JOIN dbo.GIO_HANG g ON g.MaGioHang = c.MaGioHang AND g.TrangThai = N'Đang hoạt động'
                    WHERE c.MaPhienBan = @MaPhienBan;
                    UPDATE dbo.PHIEN_BAN_SAN_PHAM
                    SET TrangThaiKhaDung = N'Không khả dụng', DaXoa = 1
                    WHERE MaPhienBan = @MaPhienBan;
                    COMMIT TRANSACTION;`);
            res.status(204).end();
            return;
        }
        throw error;
    }

    res.status(204).end();
}));

module.exports = router;
