const assert = require('node:assert/strict');
const { once } = require('node:events');
const { after, before, test } = require('node:test');
const app = require('../src/server').createApp({ legacyPublic: true });
const db = require('../src/db');

let server;
let baseUrl;

before(async () => {
    server = app.listen(0, '127.0.0.1');
    await once(server, 'listening');
    baseUrl = `http://127.0.0.1:${server.address().port}/api`;
});

after(() => new Promise(resolve => server.close(resolve)));

function giaLapSql(t, call) {
    t.mock.method(db, 'request', async () => {
        const params = {};
        return {
            input(name, type, value) {
                params[name] = value;
                return this;
            },
            async execute(name) { return call(name, params); },
            async query(statement) { return call(statement, params); }
        };
    });
}

test('Danh sách gọi SP với bộ lọc và trả CoTheXoa dạng boolean', async t => {
    giaLapSql(t, (name, params) => {
        assert.equal(name, 'dbo.sp_DanhSachPhienBan');
        assert.deepEqual(params, {
            TuKhoa: 'Latte', MaDanhMuc: null, GiaTu: 49000, GiaDen: null,
            TrangThaiKhaDung: null, SapXepTheo: 'Gia', Chieu: 'DESC'
        });
        return { recordset: [{ MaPhienBan: 'PB005', GiaBanHienTai: 49000, CoTheXoa: 0 }] };
    });
    const response = await fetch(`${baseUrl}/phien-ban?TuKhoa=Latte&GiaTu=49000&SapXepTheo=Gia&Chieu=DESC`);
    assert.equal(response.status, 200);
    assert.deepEqual(await response.json(), [{ MaPhienBan: 'PB005', GiaBanHienTai: 49000, CoTheXoa: false }]);
});

test('Giá và ngày sai kiểu được chặn trước khi lấy kết nối SQL', async t => {
    giaLapSql(t, () => assert.fail('Không được chạy lệnh SQL'));
    for (const path of ['/phien-ban?GiaTu=1.5', '/thong-ke/ban-chay?TuNgay=2026-02-30']) {
        const response = await fetch(`${baseUrl}${path}`);
        assert.equal(response.status, 400);
        assert.equal((await response.json()).maLoi, 55000);
    }
    assert.equal(db.request.mock.callCount(), 0);
});

test('CRUD ghi đúng ba SP và giữ nguyên thông báo lỗi nghiệp vụ', async t => {
    giaLapSql(t, (name, params) => {
        if (name === 'dbo.sp_XoaPhienBan' && params.MaPhienBan === 'PB015') {
            throw Object.assign(new Error('Phiên bản cuối.'), { number: 52015 });
        }
        assert.equal(params.MaPhienBan, 'PB021');
        if (name !== 'dbo.sp_XoaPhienBan') {
            assert.equal(params.MaSanPham, 'SP001');
            assert.equal(params.DungTichMl, 600);
        }
        assert.match(name, /^dbo\.sp_(Them|Sua|Xoa)PhienBan$/);
        return {};
    });
    const body = JSON.stringify({
        MaPhienBan: 'PB021', MaSanPham: 'SP001', TenPhienBan: 'Size XL',
        GiaBanHienTai: 55000, TrangThaiKhaDung: 'Đang bán', DungTichMl: 600
    });
    const headers = { 'Content-Type': 'application/json' };
    for (const [method, path, status] of [['POST', '/phien-ban', 201], ['PUT', '/phien-ban/PB021', 200]]) {
        const response = await fetch(`${baseUrl}${path}`, { method, headers, body });
        assert.equal(response.status, status);
        assert.deepEqual(await response.json(), { MaPhienBan: 'PB021' });
    }
    const deleted = await fetch(`${baseUrl}/phien-ban/PB021`, { method: 'DELETE' });
    assert.equal(deleted.status, 204);
    assert.equal(await deleted.text(), '');

    const rejected = await fetch(`${baseUrl}/phien-ban/PB015`, { method: 'DELETE' });
    assert.equal(rejected.status, 400);
    assert.deepEqual(await rejected.json(), { maLoi: 52015, thongBao: 'Phiên bản cuối.' });
});

test('Xác nhận bằng tên sản phẩm mới cho phép thủ tục xóa mềm', async t => {
    let deleteCalls = 0;
    giaLapSql(t, (name, params) => {
        assert.equal(params.MaPhienBan, 'PB001');
        if (name.startsWith('SELECT')) return { recordset: [{ TenSanPham: 'Phin sữa đá' }] };
        assert.equal(name, 'dbo.sp_XoaPhienBan');
        assert.equal(params.XoaMem, true);
        deleteCalls += 1;
        return {};
    });
    const remove = (name) => fetch(`${baseUrl}/phien-ban/PB001`, {
        method: 'DELETE', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ XacNhan: name })
    });
    const wrongName = await remove('Sai tên');
    assert.equal(wrongName.status, 400);
    assert.match((await wrongName.json()).thongBao, /Tên xác nhận không khớp/);
    assert.equal(deleteCalls, 0);
    assert.equal((await remove('Phin sữa đá'.normalize('NFD'))).status, 204);
    assert.equal(deleteCalls, 1);
});

test('Báo cáo giữ mặc định SQL, đọc giá trị hàm và trả lỗi khi hàm hoàn tiền chưa có', async t => {
    giaLapSql(t, (name, params) => {
        if (name === 'dbo.sp_ThongKeBanChay') {
            assert.equal(params.SoLuongToiThieu, 1);
            assert.equal(params.TuNgay.toISOString().slice(0, 10), '2026-12-01');
            return { recordset: [{ XepHang: '1', DoanhThu: 87000, DonGiaBinhQuan: 43500 }] };
        }
        assert.match(name, /dbo\.fn_SoTienConPhaiHoan/);
        if (params.MaDonHang === 'DH0001') return { recordset: [{ SoTienConPhaiHoan: 87000 }] };
        if (params.MaDonHang === 'DH0002') return { recordset: [{ SoTienConPhaiHoan: -2 }] };
        throw Object.assign(new Error('Function is unavailable'), { number: 4121 });
    });
    const statistics = await fetch(`${baseUrl}/thong-ke/ban-chay?TuNgay=2026-12-01`);
    assert.equal(statistics.status, 200);
    assert.deepEqual(await statistics.json(), [{ XepHang: 1, DoanhThu: 87000, DonGiaBinhQuan: 43500 }]);

    const rank = await fetch(`${baseUrl}/khach-hang/KH0/xep-hang?Nam=2026`);
    assert.equal(rank.status, 404);

    const refund = await fetch(`${baseUrl}/don-hang/DH0001/so-tien-hoan`);
    assert.equal(refund.status, 200);
    assert.deepEqual(await refund.json(), { SoTienConPhaiHoan: 87000, ThongBao: null });
    const rejected = await fetch(`${baseUrl}/don-hang/DH0002/so-tien-hoan`);
    assert.equal(rejected.status, 400);
    assert.equal((await rejected.json()).maLoi, -2);

    const unavailable = await fetch(`${baseUrl}/don-hang/DH0003/so-tien-hoan`);
    assert.equal(unavailable.status, 503);
    assert.equal((await unavailable.json()).maLoi, 0);
});
