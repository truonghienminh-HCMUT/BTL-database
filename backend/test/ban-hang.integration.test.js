const assert = require('node:assert/strict');
const { randomBytes } = require('node:crypto');
const { once } = require('node:events');
const { mkdtemp, readFile, readdir, rmdir, unlink } = require('node:fs/promises');
const { tmpdir } = require('node:os');
const { join } = require('node:path');
const { test } = require('node:test');

test('API v1.3 trên SQL Server: phiên, đặt đơn, COD, trực tuyến và quản trị', {
    skip: process.env.BTL2_SQL_INTEGRATION !== 'true', timeout: 120000
}, async t => {
    const uploadDirectory = await mkdtemp(join(tmpdir(), 'btl2-product-images-'));
    process.env.PRODUCT_IMAGE_DIR = uploadDirectory;
    t.after(async () => {
        for (const file of await readdir(uploadDirectory)) await unlink(join(uploadDirectory, file));
        await rmdir(uploadDirectory);
    });
    const app = require('../src/server').createApp({ legacyPublic: false });
    const db = require('../src/db');
    const { hashPassword } = require('../src/ban-hang/auth');
    const { query } = require('../src/ban-hang/common');
    const secret = process.env.DEMO_SEED_PASSWORD;
    assert.match(process.env.DB_NAME, /^BTL2_API_QA_/);
    await query(null, `UPDATE dbo.TAI_KHOAN SET MatKhauHash=@hash
        WHERE TenDangNhap IN (N'demo_nd001', N'demo_nd010', N'demo_nd013')`, { hash: await hashPassword(secret) });
    const server = app.listen(0, '127.0.0.1');
    await once(server, 'listening');
    t.after(async () => {
        await new Promise(resolve => server.close(resolve));
        await (await db.pool()).close();
    });
    const root = 'http://127.0.0.1:' + server.address().port + '/api/ban-hang';
    const cookies = new Map();
    const cookieHeader = () => [...cookies.values()].join('; ');
    function client() {
        const tab = randomBytes(16).toString('hex');
        let csrf;
        const call = async (method, path, body, expected = 200, base = root) => {
            const multipart = body instanceof FormData;
            const headers = { Cookie: cookieHeader(), 'X-Session-Tab': tab };
            if (!multipart) headers['Content-Type'] = 'application/json';
            if (csrf) headers['X-CSRF-Token'] = csrf;
            const response = await fetch(base + path, { method, headers, body: multipart || body === undefined ? body : JSON.stringify(body) });
            const cookie = response.headers.get('set-cookie')?.split(';')[0];
            if (cookie) cookies.set(tab, cookie);
            const content = await response.text(), data = content ? JSON.parse(content) : null;
            if (data?.CsrfToken) csrf = data.CsrfToken;
            assert.ok([expected].flat().includes(response.status), method + ' ' + path + ' → ' + response.status + ' ' + content);
            return { status: response.status, data };
        };
        return { call, async login(name, status = 200) {
            await call('GET','/auth/csrf');
            return call('POST','/auth/dang-nhap',{ TenDangNhap: name, MatKhau: secret },status);
        }, async stream() {
            const response = await fetch(root + '/don-hang/su-kien?tab=' + tab, {
                headers: { Cookie: cookieHeader() }, signal: AbortSignal.timeout(20000)
            });
            assert.equal(response.status, 200);
            const reader = response.body.pipeThrough(new TextDecoderStream()).getReader();
            t.after(() => reader.cancel().catch(() => {}));
            let buffer = '';
            return { close: () => reader.cancel(), async next() {
                for (;;) {
                    const end = buffer.indexOf('\n\n');
                    if (end === -1) {
                        const part = await reader.read();
                        assert.equal(part.done, false, 'SSE closed before the order update');
                        buffer += part.value;
                        continue;
                    }
                    const frame = buffer.slice(0, end);
                    buffer = buffer.slice(end + 2);
                    if (frame.startsWith('event: order\ndata: ')) return JSON.parse(frame.split('\ndata: ')[1]);
                }
            } };
        } };
    }
    const customer = client(), admin = client(), visitor = client();
    const signedOut = await visitor.call('GET','/me',undefined,401);
    assert.equal(signedOut.data.maLoi, 57003);
    const badCsrf = await visitor.call('POST','/auth/dang-nhap',{ TenDangNhap:'demo_nd001',MatKhau:secret },403);
    assert.equal(badCsrf.data.maLoi, 57015);
    const locked = await visitor.login('demo_nd013',403);
    assert.deepEqual(locked.data, { maLoi:57014,thongBao:'Tài khoản đã bị khóa.' });
    for (const [TenDangNhap, MatKhau] of [['demo_nd001','sai'],['demo_nd001','Wrong123@!'],['demo_unknown',secret]]) {
        const invalid = await visitor.call('POST','/auth/dang-nhap',{ TenDangNhap, MatKhau },401);
        assert.deepEqual(invalid.data, { maLoi:57013,thongBao:'Tên đăng nhập hoặc mật khẩu không đúng.' });
    }
    const duplicate = await visitor.call('POST','/auth/dang-ky',{
        TenDangNhap:'demo_nd001',MatKhau:secret,Ho:'Nguyễn',TenGoi:'An',SoDienThoai:'0900000001'
    },409);
    assert.equal(duplicate.data.thongBao, 'Tên đăng nhập này đã được sử dụng. Vui lòng chọn tên khác.');
    const limited = client();
    await limited.call('GET','/auth/csrf');
    for (let i = 0; i < 10; i++) {
        await limited.call('POST','/auth/dang-nhap',{ TenDangNhap:'demo_nd001',MatKhau:'sai' },401);
    }
    assert.equal((await limited.call('POST','/auth/dang-nhap',{
        TenDangNhap:'demo_nd001',MatKhau:'sai'
    },429)).data.maLoi, 57016);
    const shopper = (await customer.login('demo_nd001')).data;
    assert.ok(shopper.NguoiDung.VaiTro.includes('KhachHang'));
    assert.ok((await admin.login('demo_nd010')).data.NguoiDung.VaiTro.includes('QuanTriVien'));
    assert.equal((await customer.call('GET','/me')).data.MaNguoiDung, 'ND001');
    assert.equal((await customer.call('GET','/admin/don-hang',undefined,403)).data.maLoi, 57004);
    await admin.call('GET','/admin/tai-khoan?TuKhoa=demo_nd001');
    await customer.call('PATCH','/me',{ TenGoi:'An thử' });
    const address = (await customer.call('POST','/dia-chi', {
        NhanDiaChi:'Test',TenNguoiNhan:'An',SDTNhanHang:'0900000001',SoNhaViTri:'2',
        Duong:'Hà Nội',PhuongXa:'Sài Gòn',TinhThanhPho:'TP. Hồ Chí Minh'
    },201)).data;
    const menu = (await visitor.call('GET','/thuc-don?MaDanhMuc=DM001&TuKhoa=Phin')).data;
    assert.ok(menu.DanhSach.some(m => m.PhienBan.some(p => p.MaPhienBan === 'PB001')));
    const coffee = (await visitor.call('GET','/thuc-don?MaDanhMuc=DM001')).data.DanhSach;
    assert.ok(coffee.some(item => item.MaDanhMuc === 'DM002'));
    assert.ok(coffee.some(item => item.MaDanhMuc === 'DM003'));
    assert.ok(coffee.every(item => ['DM001','DM002','DM003'].includes(item.MaDanhMuc)));
    await visitor.call('GET','/san-pham/SP001/danh-gia');

    const discount = { ChuoiMaSuDung:'API12',TenChuongTrinh:'Test',ThoiDiemBatDau:'2020-01-01T00:00:00+07:00',
        ThoiDiemKetThuc:'2099-01-01T00:00:00+07:00',TrangThai:'Hoạt động',LoaiGiam:'Phần trăm',
        GiaTriGiam:12.5,MucGiamToiDa:15000,GiaTriDonToiThieu:0,GioiHanLuotDung:5,MaSanPhamApDung:['SP001','SP009'] };
    const discountId = (await admin.call('POST','/admin/ma-giam-gia',discount,201)).data.MaDinhDanh;
    await admin.call('PUT','/admin/ma-giam-gia/' + discountId,discount);
    const checkout = async (method, concurrent) => {
        const basket = (await customer.call('POST','/gio-hang/dong',{ MaPhienBan:'PB001', SoLuong:2,
            Topping:[{ MaPhienBan:'PB014', SoLuong:4 }] },201)).data;
        const main = basket.DanhSach.at(-2);
        const edited = (await customer.call('PATCH','/gio-hang/dong/' + main.STTDong,{ MaGioHang:basket.MaGioHang, SoLuong:3 })).data;
        assert.equal(edited.DanhSach.at(-1).SoLuong,6);
        const quote = (await customer.call('POST','/don-hang/tinh-truoc',{
            MaGioHang:basket.MaGioHang,MaDiaChi:address.MaDiaChi,PhuongThucTT:method,
            ...(concurrent ? { ChuoiMaSuDung:discount.ChuoiMaSuDung } : {})
        })).data;
        if (concurrent) assert.equal(quote.SoTienGiamGia,15000);
        assert.equal(quote.TongTienPhaiTra, quote.TienMonSauGiam + 15000);
        const body = { MaGioHang:basket.MaGioHang, MaXacNhanGia:quote.MaXacNhanGia };
        if (!concurrent) return (await customer.call('POST','/don-hang',body,201)).data;
        const two = await Promise.all([1,2].map(() => customer.call('POST','/don-hang',body,[200,201])));
        assert.deepEqual(two.map(x=>x.status).sort(),[200,201]);
        assert.equal(two[0].data.MaDonHang,two[1].data.MaDonHang);
        return two[0].data;
    };
    const update = (d, from, to, extra) => admin.call('POST','/admin/don-hang/' + d + '/trang-thai',
        { TrangThaiDuKien:from,TrangThaiSau:to,...extra });
    const adminEvents = await admin.stream();
    const cod = await checkout('COD',true), d = cod.MaDonHang;
    const createdEvent = await adminEvents.next();
    assert.equal(createdEvent.MaDonHang, d);
    assert.equal(createdEvent.Loai, 'TaoMoi');
    await adminEvents.close();
    let detail = (await customer.call('GET','/don-hang/' + d)).data;
    assert.equal(detail.LichSu.length,1);
    assert.ok(detail.ChiTiet.some(line => line.STTDongMuaKem !== null));
    const customerEvents = await customer.stream();
    await update(d,'Chờ xác nhận','Đã xác nhận');
    const statusEvent = await customerEvents.next();
    assert.equal(statusEvent.MaDonHang, d);
    assert.equal(statusEvent.Loai, 'TrangThai');
    await customerEvents.close();
    await update(d,'Đã xác nhận','Đang chuẩn bị');
    await admin.call('PUT','/admin/don-hang/' + d + '/giao-hang',{ MaDonVi:'DV001',MaVanDon:null });
    detail = (await admin.call('GET','/admin/don-hang/' + d)).data;
    assert.ok(detail.HanhDongChoPhep.includes('GhiUngCOD'));
    const advance = (await admin.call('POST','/admin/don-hang/' + d + '/ung-cod',undefined,201)).data;
    assert.equal(advance.SoTien, cod.TongTienPhaiTra - 15000);
    const repeated = (await admin.call('POST','/admin/don-hang/' + d + '/ung-cod')).data;
    assert.equal(repeated.MaGiaoDich,advance.MaGiaoDich);
    await update(d,'Đang chuẩn bị','Đang giao');
    await update(d,'Đang giao','Hoàn tất',{ DaTraTienChoTaiXe:true });
    const reviewableBefore = (await customer.call('GET', '/san-pham/SP001/don-co-the-danh-gia')).data.DanhSach;
    assert.ok(reviewableBefore.some(item => item.MaDonHang === d && item.STTDong === detail.ChiTiet[0].STTDong));
    const review = (await customer.call('POST','/don-hang/' + d + '/danh-gia',{ STTDong:detail.ChiTiet[0].STTDong,SoSao:5 },201)).data;
    const reviewableAfter = (await customer.call('GET', '/san-pham/SP001/don-co-the-danh-gia')).data.DanhSach;
    assert.ok(!reviewableAfter.some(item => item.MaDonHang === d && item.STTDong === detail.ChiTiet[0].STTDong));
    const detailAfterReview = (await customer.call('GET', '/don-hang/' + d)).data;
    assert.equal(detailAfterReview.ChiTiet[0].MaDanhGia, review.MaDanhGia);
    assert.equal(detailAfterReview.ChiTiet[0].SoSaoDanhGia, 5);
    const reviewPath = '/san-pham/SP001/danh-gia?KichThuoc=100';
    const myReview = (await customer.call('GET',reviewPath)).data.DanhSach.find(r => r.MaDanhGia === review.MaDanhGia);
    const publicReview = (await visitor.call('GET',reviewPath)).data.DanhSach.find(r => r.MaDanhGia === review.MaDanhGia);
    assert.equal(myReview.DonHangCuaBan, d);
    assert.equal(publicReview.DonHangCuaBan, null);

    const online = await checkout('Trực tuyến',false), od = online.MaDonHang;
    const collect = async () => (await customer.call('POST','/don-hang/' + od + '/thanh-toan',undefined,201)).data;
    const confirm = (g, KetQua) => admin.call('POST','/admin/don-hang/' + od + '/giao-dich/' + g.MaGiaoDich + '/ket-qua-demo',{ KetQua });
    const first = await collect();
    assert.equal(first.SoTien,online.TongTienPhaiTra);
    await confirm(first,'Thất bại');
    const second = await collect();
    await confirm(second,'Thành công');
    await confirm(second,'Thành công');
    await update(od,'Chờ xác nhận','Đã xác nhận');
    await admin.call('POST','/admin/don-hang/' + od + '/hoan-tien',undefined,409);
    const earlyRequest = (await customer.call('POST','/don-hang/' + od + '/yeu-cau-hoan-tien',{
        LyDoYeuCauHoanTien:'Đặt nhầm món'
    })).data;
    assert.equal(earlyRequest.TrangThaiHienTai,'Đã xác nhận');
    const lockedConfirmed = (await admin.call('GET', '/admin/don-hang/' + od)).data;
    assert.deepEqual(lockedConfirmed.HanhDongChoPhep, ['TaoHoanTien', 'TuChoiHoanTien']);
    await admin.call('PUT', '/admin/don-hang/' + od + '/giao-hang', { MaDonVi: 'DV001', MaVanDon: null }, 409);
    const refund = (await admin.call('POST','/admin/don-hang/' + od + '/hoan-tien',undefined,201)).data;
    assert.equal(refund.MaGiaoDichGoc,second.MaGiaoDich);
    assert.equal(refund.SoTien,online.TongTienPhaiTra);
    assert.equal(refund.CoTheXacNhanKetQuaDemo,true);
    const repeatedRefund = (await admin.call('POST','/admin/don-hang/' + od + '/hoan-tien')).data;
    assert.equal(repeatedRefund.MaGiaoDich,refund.MaGiaoDich);
    assert.deepEqual((await admin.call('GET', '/admin/don-hang/' + od)).data.HanhDongChoPhep, []);
    await admin.call('POST', '/admin/don-hang/' + od + '/tu-choi-hoan-tien', undefined, 409);
    assert.equal((await customer.call('GET','/don-hang/' + od)).data.TrangThaiHienTai,'Đã hủy');
    await confirm(refund,'Thành công');

    // Tạm khóa hoàn tiền khi đang chuẩn bị, mở lại khi đang giao.
    const reqRefundOrder = await checkout('Trực tuyến', false), rrd = reqRefundOrder.MaDonHang;
    const rrdPay = (await customer.call('POST', '/don-hang/' + rrd + '/thanh-toan', undefined, 201)).data;
    await admin.call('POST', '/admin/don-hang/' + rrd + '/giao-dich/' + rrdPay.MaGiaoDich + '/ket-qua-demo', { KetQua: 'Thành công' });
    await update(rrd, 'Chờ xác nhận', 'Đã xác nhận');
    await update(rrd, 'Đã xác nhận', 'Đang chuẩn bị');
    const beforeReq = (await customer.call('GET', '/don-hang/' + rrd)).data;
    assert.ok(!beforeReq.HanhDongChoPhep.includes('YeuCauHoanTien'));
    await customer.call('POST', '/don-hang/' + rrd + '/yeu-cau-hoan-tien', { LyDoYeuCauHoanTien: 'Đổi ý' }, 409);
    await admin.call('POST', '/admin/don-hang/' + rrd + '/hoan-tien', undefined, 409);
    await admin.call('POST', '/admin/don-hang/' + rrd + '/trang-thai', {
        TrangThaiDuKien: 'Đang chuẩn bị', TrangThaiSau: 'Đã hủy', LyDoHuy: 'Đổi ý'
    }, 409);
    await admin.call('PUT', '/admin/don-hang/' + rrd + '/giao-hang', { MaDonVi: 'DV001', MaVanDon: null });
    await update(rrd, 'Đang chuẩn bị', 'Đang giao');
    await customer.call('POST', '/admin/don-hang/' + rrd + '/hoan-tien', undefined, 403);
    const afterReq = (await customer.call('POST', '/don-hang/' + rrd + '/yeu-cau-hoan-tien', {
        LyDoYeuCauHoanTien: 'Đổi ý trước khi hoàn tất'
    })).data;
    assert.ok(afterReq.YeuCauHoanTienLuc);
    assert.equal(afterReq.LyDoYeuCauHoanTien, 'Đổi ý trước khi hoàn tất');
    assert.ok(!afterReq.HanhDongChoPhep.includes('YeuCauHoanTien'));
    const txAfterCustomerReq = (await admin.call('GET', '/admin/don-hang/' + rrd + '/giao-dich')).data;
    assert.equal(txAfterCustomerReq.filter(x => x.LoaiGiaoDich === 'Hoàn tiền').length, 0);
    const adminSeen = (await admin.call('GET', '/admin/don-hang/' + rrd)).data;
    assert.equal(adminSeen.LyDoYeuCauHoanTien, 'Đổi ý trước khi hoàn tất');
    assert.deepEqual(adminSeen.HanhDongChoPhep, ['TaoHoanTien', 'TuChoiHoanTien']);
    await admin.call('POST', '/admin/don-hang/' + rrd + '/trang-thai', {
        TrangThaiDuKien: 'Đang giao', TrangThaiSau: 'Hoàn tất'
    }, 409);
    const rrdRefund = (await admin.call('POST', '/admin/don-hang/' + rrd + '/hoan-tien', undefined, 201)).data;
    assert.equal(rrdRefund.TrangThai, 'Đang chờ');
    const adminAfterRefundInit = (await admin.call('GET', '/admin/don-hang/' + rrd)).data;
    assert.equal(adminAfterRefundInit.TrangThaiHienTai, 'Đã hủy');
    await admin.call('POST', '/admin/don-hang/' + rrd + '/giao-dich/' + rrdRefund.MaGiaoDich + '/ket-qua-demo', { KetQua: 'Thành công' });

    // Chờ quyết định hoàn tiền trước khi chuyển trạng thái, sau đó có thể tiếp tục đơn bị từ chối.
    const doneOnline = await checkout('Trực tuyến', false), dod = doneOnline.MaDonHang;
    const dodPay = (await customer.call('POST', '/don-hang/' + dod + '/thanh-toan', undefined, 201)).data;
    await admin.call('POST', '/admin/don-hang/' + dod + '/giao-dich/' + dodPay.MaGiaoDich + '/ket-qua-demo', { KetQua: 'Thành công' });
    await customer.call('POST', '/don-hang/' + dod + '/yeu-cau-hoan-tien', { LyDoYeuCauHoanTien: 'Muốn đổi món' });
    const lockedWaiting = (await admin.call('GET', '/admin/don-hang/' + dod)).data;
    assert.deepEqual(lockedWaiting.HanhDongChoPhep, ['TaoHoanTien', 'TuChoiHoanTien']);
    const blockedConfirmation = (await admin.call('POST', '/admin/don-hang/' + dod + '/trang-thai', {
        TrangThaiDuKien: 'Chờ xác nhận', TrangThaiSau: 'Đã xác nhận'
    }, 409)).data;
    assert.match(blockedConfirmation.thongBao, /duyệt hoặc từ chối yêu cầu hoàn tiền/);
    await customer.call('POST', '/admin/don-hang/' + dod + '/tu-choi-hoan-tien', undefined, 403);
    const rejectedOrder = (await admin.call('POST', '/admin/don-hang/' + dod + '/tu-choi-hoan-tien')).data;
    assert.equal(rejectedOrder.TrangThaiHienTai, 'Chờ xác nhận');
    assert.ok(rejectedOrder.TuChoiHoanTienLuc);
    assert.ok(rejectedOrder.HanhDongChoPhep.includes('XacNhanDon'));
    assert.equal((await customer.call('GET', '/don-hang/' + dod)).data.TuChoiHoanTienLuc, rejectedOrder.TuChoiHoanTienLuc);
    await admin.call('POST', '/admin/don-hang/' + dod + '/hoan-tien', undefined, 409);
    await update(dod, 'Chờ xác nhận', 'Đã xác nhận');
    await update(dod, 'Đã xác nhận', 'Đang chuẩn bị');
    await admin.call('PUT', '/admin/don-hang/' + dod + '/giao-hang', { MaDonVi: 'DV001', MaVanDon: null });
    await update(dod, 'Đang chuẩn bị', 'Đang giao');
    await update(dod, 'Đang giao', 'Hoàn tất');
    const refusedPayment = (await customer.call('GET', '/don-hang/' + dod + '/thanh-toan')).data;
    assert.equal(refusedPayment.HoanTien, null);
    await customer.call('POST', '/don-hang/' + dod + '/yeu-cau-hoan-tien', { LyDoYeuCauHoanTien: 'Quá muộn' }, 409);
    await admin.call('POST', '/admin/don-hang/' + dod + '/hoan-tien', undefined, 409);

    const publicOffer = { ...discount, ChuoiMaSuDung:'PUBLIC10', GiaTriDonToiThieu:50000 };
    const publicOfferId = (await admin.call('POST','/admin/ma-giam-gia',publicOffer,201)).data.MaDinhDanh;
    const publicOffers = (await visitor.call('GET','/voucher')).data.DanhSach;
    assert.equal(publicOffers.find(v => v.MaDinhDanh === publicOfferId).ChuoiMaSuDung, publicOffer.ChuoiMaSuDung);
    const outsider = client();
    await outsider.call('GET','/auth/csrf');
    await outsider.call('POST','/auth/dang-ky',{
        TenDangNhap:'counter_test_customer',MatKhau:secret,Ho:'Khách',TenGoi:'Thử',SoDienThoai:'0900000099'
    },201);
    const outsiderId = (await outsider.login('counter_test_customer')).data.NguoiDung.MaNguoiDung;
    await outsider.call('GET','/me/hang',undefined,404);
    const outsiderAddress = (await outsider.call('POST','/dia-chi',{
        ...address, NhanDiaChi:'Địa chỉ thử', SDTNhanHang:'0900000099'
    },201)).data;
    const outsiderBasket = (await outsider.call('POST','/gio-hang/dong',{ MaPhienBan:'PB001',SoLuong:1 },201)).data;
    const publicQuoteInput = {
        MaGioHang:outsiderBasket.MaGioHang,MaDiaChi:outsiderAddress.MaDiaChi,
        PhuongThucTT:'COD',ChuoiMaSuDung:publicOffer.ChuoiMaSuDung
    };
    await outsider.call('POST','/don-hang/tinh-truoc',publicQuoteInput,400);
    await outsider.call('POST','/gio-hang/dong',{ MaPhienBan:'PB001',SoLuong:1 },201);
    const publicQuote = (await outsider.call('POST','/don-hang/tinh-truoc',publicQuoteInput)).data;
    assert.ok(publicQuote.SoTienGiamGia > 0);
    const publicOrder = (await outsider.call('POST','/don-hang',{
        MaGioHang:outsiderBasket.MaGioHang,MaXacNhanGia:publicQuote.MaXacNhanGia
    },201)).data;
    assert.equal((await outsider.call('GET','/don-hang/' + publicOrder.MaDonHang)).data.MaGiamGia, publicOfferId);

    const counterPath = '/admin/don-hang/tai-quan';
    const menuLines = [{ MaPhienBan:'PB001',SoLuong:2,Topping:[{ MaPhienBan:'PB014',SoLuong:2 }] }];
    const makeCounterOrder = (MaKhachHang) => ({
        MaYeuCau:'DH' + randomBytes(8).toString('hex').toUpperCase(),MaKhachHang,ViTriTaiQuan:'Bàn 05 / Thẻ rung 10',DanhSach:menuLines
    });
    const request = makeCounterOrder(outsiderId);
    await customer.call('POST',counterPath,request,403);
    const counter = (await admin.call('POST',counterPath,request,201)).data;
    assert.equal((await admin.call('POST',counterPath,request)).data.MaDonHang, counter.MaDonHang);
    const counterId = counter.MaDonHang;
    assert.equal(counter.HinhThucNhan, 'Tại quán');
    assert.equal(counter.PhiGiaoHang, 0);
    const placedAtShop = (await outsider.call('GET','/don-hang/' + counterId)).data;
    assert.equal(placedAtShop.ViTriTaiQuan, 'Bàn 05 / Thẻ rung 10');
    const drinkLine = placedAtShop.ChiTiet.find(line => line.MaPhienBan === 'PB001');
    const toppingLine = placedAtShop.ChiTiet.find(line => line.MaPhienBan === 'PB014');
    assert.equal(toppingLine.STTDongMuaKem, drinkLine.STTDong);
    assert.equal(counter.TongTienPhaiTra, drinkLine.ThanhTien + toppingLine.ThanhTien);
    await customer.call('GET','/don-hang/' + counterId,undefined,404);
    await update(counterId,'Chờ xác nhận','Đã xác nhận');
    await update(counterId,'Đã xác nhận','Đang chuẩn bị');
    await admin.call('POST','/admin/don-hang/' + counterId + '/trang-thai',{
        TrangThaiDuKien:'Đang chuẩn bị',TrangThaiSau:'Hoàn tất'
    },400);
    await update(counterId,'Đang chuẩn bị','Hoàn tất',{ DaThuTienTaiQuan:true });
    const counterPayments = (await admin.call('GET','/admin/don-hang/' + counterId + '/giao-dich')).data;
    assert.equal(counterPayments.length, 1);
    assert.equal(counterPayments[0].PhuongThuc, 'Tiền mặt');
    assert.equal(counterPayments[0].SoTien, counter.TongTienPhaiTra);
    assert.equal((await outsider.call('GET','/don-hang/' + counterId)).data.TrangThaiHienTai, 'Hoàn tất');
    const walkIn = (await admin.call('POST',counterPath,makeCounterOrder(),201)).data;
    await outsider.call('GET','/don-hang/' + walkIn.MaDonHang,undefined,404);
    assert.equal((await admin.call('GET', '/admin/don-hang/' + walkIn.MaDonHang)).data.TenNguoiNhan, 'Khách lẻ');

    const namedVoucherOrder = (await admin.call('POST', counterPath, {
        MaYeuCau: 'DH' + randomBytes(8).toString('hex').toUpperCase(),
        TenKhachHang: 'Anh Minh tại quầy',
        ChuoiMaSuDung: discount.ChuoiMaSuDung,
        ViTriTaiQuan: 'Thẻ rung 3',
        GhiChuChung: null,
        DanhSach: menuLines
    }, 201)).data;
    assert.ok(namedVoucherOrder.SoTienGiamGia > 0);
    assert.equal(namedVoucherOrder.TongTienPhaiTra, namedVoucherOrder.TongTienHang - namedVoucherOrder.SoTienGiamGia);
    const namedDetail = (await admin.call('GET', '/admin/don-hang/' + namedVoucherOrder.MaDonHang)).data;
    assert.equal(namedDetail.TenNguoiNhan, 'Anh Minh tại quầy');
    assert.equal(namedDetail.MaGiamGia, discountId);

    const day = cod.ThoiDiemDat.slice(0,10), filter = '?TuNgay=' + day + '&DenNgay=' + day;
    const report = (await admin.call('GET','/admin/bao-cao/ban-hang' + filter)).data;
    assert.ok(report.DoanhThuTienMon >= cod.TienMonSauGiam);
    assert.ok(report.TongHoanTrucTuyenMoPhong >= online.TongTienPhaiTra);
    assert.equal(report.TongTienMatTaiQuan, counter.TongTienPhaiTra);
    const breakdown = (await admin.call('GET','/admin/bao-cao/ban-hang/chi-tiet' + filter + '&ChiSo=DoanhThuTienMon')).data;
    assert.ok(breakdown.DanhSach.some(x => x.MaDonHang === d));
    const paymentBreakdown = (await admin.call('GET','/admin/bao-cao/ban-hang/chi-tiet' + filter + '&ChiSo=TongUngCODDaNhan')).data;
    assert.ok(paymentBreakdown.DanhSach.some(x => x.MaGiaoDich === advance.MaGiaoDich));
    const cashBreakdown = (await admin.call('GET','/admin/bao-cao/ban-hang/chi-tiet' + filter + '&ChiSo=TongTienMatTaiQuan')).data;
    assert.ok(cashBreakdown.DanhSach.some(x => x.MaDonHang === counterId));
    const category = { TenDanhMuc:'Danh mục API', MoTa:null, MaDanhMucCha:null };
    const dm = (await admin.call('POST','/admin/danh-muc',category,201)).data.MaDanhMuc;
    await admin.call('PUT','/admin/danh-muc/' + dm,{ ...category, MoTa:'Updated' });
    const product = { TenSanPham:'Món API', MoTa:null, MaDanhMuc:dm, LoaiSanPham:'Topping',
        TrangThaiKinhDoanh:'Đang kinh doanh', HinhAnh:[] };
    function withPhoto(data, bytes) {
        const form = new FormData();
        form.append('sanPham', JSON.stringify(data));
        form.append('anh', new Blob([bytes], { type:'image/webp' }), 'photo.webp');
        return form;
    }
    const photo = await readFile(join(__dirname, '../../frontend/src/assets/storefront/sp001.webp'));
    const secondPhoto = await readFile(join(__dirname, '../../frontend/src/assets/storefront/sp002.webp'));
    await customer.call('POST','/admin/san-pham',withPhoto(product,photo),403);
    const invalidPhoto = await admin.call('POST','/admin/san-pham',withPhoto(product,'<svg/>'),400);
    assert.match(invalidPhoto.data.thongBao, /JPG, PNG hoặc WebP/);
    assert.deepEqual(await readdir(uploadDirectory), []);
    const createdProduct = (await admin.call('POST','/admin/san-pham',withPhoto(product,photo),201)).data;
    const sp = createdProduct.MaSanPham;
    assert.equal(createdProduct.HinhAnh.length, 1);
    const originalPhotoUrl = createdProduct.HinhAnh[0];
    assert.match(originalPhotoUrl, /^\/api\/ban-hang\/anh-san-pham\/[a-f0-9]{64}\.webp$/);
    const response = await fetch(new URL(originalPhotoUrl, root));
    assert.equal(response.status, 200);
    assert.equal(response.headers.get('content-type'), 'image/webp');
    assert.deepEqual(Buffer.from(await response.arrayBuffer()), photo);
    const updated = (await admin.call('PUT','/admin/san-pham/' + sp,
        withPhoto({ ...product, MoTa:'Updated', HinhAnh:[originalPhotoUrl] },secondPhoto))).data;
    assert.equal(updated.HinhAnh.length, 2);
    assert.ok(updated.HinhAnh.includes(originalPhotoUrl));
    const publicProduct = (await visitor.call('GET','/san-pham/' + sp)).data;
    assert.deepEqual(publicProduct.HinhAnh, updated.HinhAnh);
    const edited = (await admin.call('PUT','/admin/san-pham/' + sp,{
        ...product, HinhAnh:updated.HinhAnh
    })).data;
    assert.deepEqual(edited.HinhAnh, updated.HinhAnh);

    const removeProduct = '/admin/san-pham/SP001';
    await customer.call('DELETE', removeProduct, undefined, 403);
    await admin.call('DELETE', removeProduct, undefined, 204);
    await admin.call('DELETE', removeProduct, undefined, 204);
    await visitor.call('GET', '/san-pham/SP001', undefined, 404);
    const availableMenu = (await visitor.call('GET', '/thuc-don?KichThuoc=100')).data;
    assert.ok(!availableMenu.DanhSach.some(item => item.MaSanPham === 'SP001'));
    const productList = '/admin/san-pham?KichThuoc=100&TrangThai=';
    const sellingProducts = (await admin.call('GET', productList + encodeURIComponent('Đang kinh doanh'))).data;
    const stoppedProducts = (await admin.call('GET', productList + encodeURIComponent('Ngừng kinh doanh'))).data;
    assert.ok(!sellingProducts.DanhSach.some(item => item.MaSanPham === 'SP001'));
    assert.ok(stoppedProducts.DanhSach.some(item => item.MaSanPham === 'SP001'));
    const previousOrder = (await outsider.call('GET', '/don-hang/' + counterId)).data;
    assert.deepEqual(previousOrder.ChiTiet.find(line => line.MaPhienBan === 'PB001'), drinkLine);

    await admin.call('DELETE', '/admin/san-pham/' + sp, undefined, 204);
    await admin.call('PUT', '/admin/san-pham/' + sp, { ...product, HinhAnh: updated.HinhAnh });
    await visitor.call('GET', '/san-pham/' + sp);

    const legacyApi = root.replace(/\/ban-hang$/, '');
    await customer.call('DELETE', '/phien-ban/PB001', { XacNhan: 'Phin sữa đá' }, 403, legacyApi);
    await admin.call('DELETE', '/phien-ban/PB001', { XacNhan: 'Phin sữa đá' }, 204, legacyApi);
    const variantsAfterDelete = (await admin.call('GET', '/phien-ban', undefined, 200, legacyApi)).data;
    assert.ok(!variantsAfterDelete.some(variant => variant.MaPhienBan === 'PB001'));
    const orderAfterVariantDelete = (await outsider.call('GET', '/don-hang/' + counterId)).data;
    assert.deepEqual(orderAfterVariantDelete.ChiTiet.find(line => line.MaPhienBan === 'PB001'), drinkLine);
    const ship = { TenDonVi:'Test giao',Email:null,TrangThai:'Hoạt động',SoDienThoai:['0900000002'] };
    const dv = (await admin.call('POST','/admin/don-vi-giao-hang',ship,201)).data.MaDonVi;
    await admin.call('PUT','/admin/don-vi-giao-hang/' + dv,{ ...ship,TrangThai:'Ngừng hoạt động' });
    await customer.call('DELETE','/dia-chi/' + address.MaDiaChi,undefined,204);
    await admin.call('PATCH','/admin/tai-khoan/TK001/trang-thai',{ TrangThai:'Bị khóa' });
    await customer.call('GET','/me',undefined,401);
    await admin.call('PATCH','/admin/tai-khoan/TK001/trang-thai',{ TrangThai:'Hoạt động' });
    await customer.login('demo_nd001');
    await customer.call('POST','/auth/dang-xuat',undefined,204);
    await admin.call('GET','/me');
});
