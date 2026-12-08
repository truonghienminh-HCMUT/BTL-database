const assert = require('node:assert/strict');
const { once } = require('node:events');
const { test } = require('node:test');

test('API v1.3 trên SQL Server: phiên, đặt đơn, COD, trực tuyến và quản trị', {
    skip: process.env.BTL2_SQL_INTEGRATION !== 'true', timeout: 120000
}, async t => {
    const app = require('../src/server');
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
    function client() {
        let cookie, csrf;
        const call = async (method, path, body, expected = 200) => {
            const headers = { 'Content-Type': 'application/json' };
            if (cookie) headers.Cookie = cookie;
            if (csrf) headers['X-CSRF-Token'] = csrf;
            const response = await fetch(root + path, { method, headers, body: body === undefined ? undefined : JSON.stringify(body) });
            if (response.headers.get('set-cookie')) cookie = response.headers.get('set-cookie').split(';')[0];
            const content = await response.text(), data = content ? JSON.parse(content) : null;
            if (data?.CsrfToken) csrf = data.CsrfToken;
            assert.ok([expected].flat().includes(response.status), method + ' ' + path + ' → ' + response.status + ' ' + content);
            return { status: response.status, data };
        };
        return { call, async login(name, status = 200) {
            await call('GET','/auth/csrf');
            return call('POST','/auth/dang-nhap',{ TenDangNhap: name, MatKhau: secret },status);
        } };
    }
    const customer = client(), admin = client(), visitor = client();
    await visitor.call('GET','/me',undefined,401);
    await visitor.call('POST','/auth/dang-nhap',{ TenDangNhap:'demo_nd001',MatKhau:secret },403);
    await visitor.login('demo_nd013',403);
    const shopper = (await customer.login('demo_nd001')).data;
    assert.ok(shopper.NguoiDung.VaiTro.includes('KhachHang'));
    assert.ok((await admin.login('demo_nd010')).data.NguoiDung.VaiTro.includes('QuanTriVien'));
    await customer.call('GET','/admin/don-hang',undefined,403);
    await admin.call('GET','/admin/tai-khoan?TuKhoa=demo_nd001');
    await customer.call('PATCH','/me',{ TenGoi:'An thử' });
    const address = (await customer.call('POST','/dia-chi', {
        NhanDiaChi:'Test',TenNguoiNhan:'An',SDTNhanHang:'0900000001',SoNhaViTri:'2',
        Duong:'Hà Nội',PhuongXa:'Sài Gòn',TinhThanhPho:'TP. Hồ Chí Minh'
    },201)).data;
    const menu = (await visitor.call('GET','/thuc-don?MaDanhMuc=DM001&TuKhoa=Phin')).data;
    assert.ok(menu.DanhSach.some(m => m.PhienBan.some(p => p.MaPhienBan === 'PB001')));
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
    const cod = await checkout('COD',true), d = cod.MaDonHang;
    let detail = (await customer.call('GET','/don-hang/' + d)).data;
    assert.equal(detail.LichSu.length,1);
    assert.ok(detail.ChiTiet.some(line => line.STTDongMuaKem !== null));
    await update(d,'Chờ xác nhận','Đã xác nhận');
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
    await customer.call('POST','/don-hang/' + d + '/danh-gia',{ STTDong:detail.ChiTiet[0].STTDong,SoSao:5 },201);

    const online = await checkout('Trực tuyến',false), od = online.MaDonHang;
    const collect = async () => (await customer.call('POST','/don-hang/' + od + '/thanh-toan',undefined,201)).data;
    const confirm = (g, KetQua) => admin.call('POST','/admin/don-hang/' + od + '/giao-dich/' + g.MaGiaoDich + '/ket-qua-demo',{ KetQua });
    const first = await collect();
    assert.equal(first.SoTien,online.TongTienPhaiTra);
    await confirm(first,'Thất bại');
    const second = await collect();
    await confirm(second,'Thành công');
    await confirm(second,'Thành công');
    await update(od,'Chờ xác nhận','Đã hủy',{ LyDoHuy:'Thử hoàn tiền' });
    const refund = (await admin.call('POST','/admin/don-hang/' + od + '/hoan-tien',undefined,201)).data;
    assert.equal(refund.MaGiaoDichGoc,second.MaGiaoDich);
    assert.equal(refund.SoTien,online.TongTienPhaiTra);
    await confirm(refund,'Thành công');

    const day = cod.ThoiDiemDat.slice(0,10), filter = '?TuNgay=' + day + '&DenNgay=' + day;
    const report = (await admin.call('GET','/admin/bao-cao/ban-hang' + filter)).data;
    assert.ok(report.DoanhThuTienMon >= cod.TienMonSauGiam);
    assert.ok(report.TongHoanTrucTuyenMoPhong >= online.TongTienPhaiTra);
    const breakdown = (await admin.call('GET','/admin/bao-cao/ban-hang/chi-tiet' + filter + '&ChiSo=DoanhThuTienMon')).data;
    assert.ok(breakdown.DanhSach.some(x => x.MaDonHang === d));
    const paymentBreakdown = (await admin.call('GET','/admin/bao-cao/ban-hang/chi-tiet' + filter + '&ChiSo=TongUngCODDaNhan')).data;
    assert.ok(paymentBreakdown.DanhSach.some(x => x.MaGiaoDich === advance.MaGiaoDich));
    const category = { TenDanhMuc:'Danh mục API', MoTa:null, MaDanhMucCha:null };
    const dm = (await admin.call('POST','/admin/danh-muc',category,201)).data.MaDanhMuc;
    await admin.call('PUT','/admin/danh-muc/' + dm,{ ...category, MoTa:'Updated' });
    const product = { TenSanPham:'Món API', MoTa:null, MaDanhMuc:dm, LoaiSanPham:'Topping',
        TrangThaiKinhDoanh:'Đang kinh doanh', HinhAnh:[] };
    const sp = (await admin.call('POST','/admin/san-pham',product,201)).data.MaSanPham;
    await admin.call('PUT','/admin/san-pham/' + sp,product);
    const ship = { TenDonVi:'Test giao',Email:null,TrangThai:'Hoạt động',SoDienThoai:['0900000002'] };
    const dv = (await admin.call('POST','/admin/don-vi-giao-hang',ship,201)).data.MaDonVi;
    await admin.call('PUT','/admin/don-vi-giao-hang/' + dv,{ ...ship,TrangThai:'Ngừng hoạt động' });
    await customer.call('DELETE','/dia-chi/' + address.MaDiaChi,undefined,204);
    await admin.call('PATCH','/admin/tai-khoan/TK001/trang-thai',{ TrangThai:'Bị khóa' });
    await customer.call('GET','/me',undefined,401);
    await admin.call('PATCH','/admin/tai-khoan/TK001/trang-thai',{ TrangThai:'Hoạt động' });
    await customer.login('demo_nd001');
    await customer.call('POST','/auth/dang-xuat',undefined,204);
});
