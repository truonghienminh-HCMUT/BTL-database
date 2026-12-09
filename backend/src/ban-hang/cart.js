const express = require('express');
const { createHmac, createHash, timingSafeEqual } = require('node:crypto');
const { guard } = require('./auth');
const { fail, route, str, integer, oneOf, token, id, time, now, query, row, rows, transaction } = require('./common');

const { emitOrderEvent } = require('./order-events');
const { activeVoucher } = require('./vouchers');
const router = express.Router();
const quoteKey = token();
const methods = ['COD', 'Trực tuyến'];
const sum = items => items.reduce((total, item) => total + item.ThanhTien, 0);
async function lockCustomer(tx, u) {
    await row(tx, 'SELECT MaNguoiDung FROM dbo.KHACH_HANG WITH (UPDLOCK,HOLDLOCK) WHERE MaNguoiDung=@u', { u });
}
async function cart(tx, u) {
    const active = await row(tx, "SELECT MaGioHang FROM dbo.GIO_HANG WHERE MaKhachHang=@u AND TrangThai=N'Đang hoạt động'", { u });
    if (!active) return { MaGioHang: null, DanhSach: [], TongTienHang: 0 };
    const items = await rows(tx, `SELECT d.STTDong,d.STTDongMuaKem,d.MaPhienBan,d.SoLuong,d.GhiChuTuyChinh,
         s.TenSanPham,p.TenPhienBan,p.GiaBanHienTai,CONVERT(decimal(19,0),p.GiaBanHienTai*d.SoLuong) ThanhTien,
         CAST(CASE WHEN p.TrangThaiKhaDung=N'Đang bán' AND s.TrangThaiKinhDoanh=N'Đang kinh doanh' THEN 1 ELSE 0 END AS bit) CoTheDat,
         s.MaSanPham
         FROM dbo.CHI_TIET_GIO_HANG d JOIN dbo.PHIEN_BAN_SAN_PHAM p ON p.MaPhienBan=d.MaPhienBan
         JOIN dbo.SAN_PHAM s ON s.MaSanPham=p.MaSanPham WHERE d.MaGioHang=@g ORDER BY d.STTDong`, { g: active.MaGioHang });
    const total = sum(items);
    if (!Number.isSafeInteger(total)) fail(57000, 'Tổng tiền vượt giới hạn.');
    return { ...active, DanhSach: items, TongTienHang: total };
}
const safeCart = c => ({ ...c, DanhSach: c.DanhSach.map(({ MaSanPham, ...d }) => d) });
async function variant(tx, ma, topping = false) {
    const v = await row(tx, `SELECT p.MaPhienBan, CAST(CASE WHEN t.MaSanPham IS NULL THEN 0 ELSE 1 END AS bit) IsTopping
         FROM dbo.PHIEN_BAN_SAN_PHAM p JOIN dbo.SAN_PHAM s ON s.MaSanPham=p.MaSanPham
         LEFT JOIN dbo.TOPPING t ON t.MaSanPham=p.MaSanPham WHERE p.MaPhienBan=@ma
           AND p.TrangThaiKhaDung=N'Đang bán' AND s.TrangThaiKinhDoanh=N'Đang kinh doanh'`, { ma });
    if (!v) fail(57006);
    if (topping && !v.IsTopping) fail(57002);
    return v;
}
function toppingList(value, cups) {
    if (!Array.isArray(value) || value.length > 50) fail(57002);
    return value.map(item => {
        const ma = str(item?.MaPhienBan, 20), count = integer(item?.SoLuong);
        if (count % cups) fail(57002);
        return { ma, count };
    });
}
async function addToppings(tx, g, parent, toppings) {
    let { maxLine } = await row(tx, 'SELECT COALESCE(MAX(STTDong),0) maxLine FROM dbo.CHI_TIET_GIO_HANG WHERE MaGioHang=@g', { g });
    for (const { ma, count } of toppings) {
        await variant(tx, ma, true);
        await query(tx, `INSERT dbo.CHI_TIET_GIO_HANG(MaGioHang,STTDong,STTDongMuaKem,SoLuong,MaPhienBan)
             VALUES(@g,@seq,@parent,@count,@ma)`, { g, seq: ++maxLine, parent, count, ma });
    }
}
async function addCartLine(tx, g, seq, b) {
    const count = integer(b.SoLuong), ma = str(b.MaPhienBan, 20);
    const toppings = toppingList(b.Topping === undefined ? [] : b.Topping, count);
    const v = await variant(tx, ma);
    if (v.IsTopping && toppings.length) fail(57002);
    await query(tx, `INSERT dbo.CHI_TIET_GIO_HANG(MaGioHang,STTDong,SoLuong,MaPhienBan,GhiChuTuyChinh)
        VALUES(@g,@seq,@count,@ma,@note)`, { g, seq, count, ma, note: str(b.GhiChuTuyChinh ?? null, 250, true) });
    await addToppings(tx, g, seq, toppings);
    return seq + toppings.length + 1;
}
async function editCart(tx, req) {
    const b = req.body ?? {}, u = req.user.MaNguoiDung;
    await lockCustomer(tx, u);
    const c = await cart(tx, u);
    let g = c.MaGioHang;
    if (req.method === 'POST') {
        if (b.MaGioHang !== undefined && str(b.MaGioHang, 20) !== g) fail(57006);
        if (!g) {
            g = id('GH');
            await query(tx, `INSERT dbo.GIO_HANG(MaGioHang,MaKhachHang,ThoiDiemTao,ThoiDiemCapNhat,TrangThai)
                VALUES(@g,@u,${now},${now},N'Đang hoạt động')`, { g, u });
        }
        const seq = (c.DanhSach.at(-1)?.STTDong ?? 0) + 1;
        await addCartLine(tx, g, seq, b);
    } else {
        if (str(req.method === 'DELETE' ? req.query.MaGioHang : b.MaGioHang, 20) !== g) fail(57006);
        const seq = integer(req.params.seq), main = c.DanhSach.find(d => d.STTDong === seq);
        if (!main) fail(57005);
        if (main.STTDongMuaKem !== null) fail(57002, 'Hãy sửa topping qua dòng đồ uống.');
        if (req.method === 'DELETE' || b.Topping !== undefined)
            await query(tx, 'DELETE dbo.CHI_TIET_GIO_HANG WHERE MaGioHang=@g AND STTDongMuaKem=@seq', { g, seq });
        if (req.method === 'DELETE') {
            await query(tx, 'DELETE dbo.CHI_TIET_GIO_HANG WHERE MaGioHang=@g AND STTDong=@seq', { g, seq });
        } else {
            const count = b.SoLuong === undefined ? main.SoLuong : integer(b.SoLuong);
            const note = b.GhiChuTuyChinh === undefined ? main.GhiChuTuyChinh : str(b.GhiChuTuyChinh, 250, true);
            const v = await variant(tx, main.MaPhienBan);
            const kept = b.Topping === undefined ? c.DanhSach.filter(d => d.STTDongMuaKem === seq) : [];
            for (const child of kept) {
                if (!child.CoTheDat) fail(57006);
                integer(child.SoLuong / main.SoLuong * count);
            }
            await query(tx, `UPDATE dbo.CHI_TIET_GIO_HANG
                SET SoLuong=CASE WHEN STTDong=@seq THEN @count ELSE (SoLuong/@old)*@count END,
                    GhiChuTuyChinh=CASE WHEN STTDong=@seq THEN @note ELSE GhiChuTuyChinh END
                WHERE MaGioHang=@g AND (STTDong=@seq OR STTDongMuaKem=@seq)`,
            { g, seq, count, old: main.SoLuong, note });
            if (b.Topping !== undefined) {
                const list = toppingList(b.Topping, count);
                if (v.IsTopping && list.length) fail(57002);
                await addToppings(tx, g, seq, list);
            }
        }
    }
    await query(tx, `UPDATE dbo.GIO_HANG SET ThoiDiemCapNhat=${now} WHERE MaGioHang=@g`, { g });
    return safeCart(await cart(tx, u));
}
async function calculate(tx, u, input) {
    if (input.ChuoiMaSuDung) {
        await row(tx, 'SELECT MaDinhDanh FROM dbo.MA_GIAM_GIA WITH (UPDLOCK,HOLDLOCK) WHERE ChuoiMaSuDung=@code',
            { code: input.ChuoiMaSuDung });
    }
    let calc;
    try {
        calc = await row(tx, `SELECT MaLoi, ThongBaoLoi, MaGiamGia, TongTienHang, SoTienGiamGia,
                TienMonSauGiam, PhiGiaoHang, TongTienPhaiTra
            FROM dbo.fn_TinhTruocDonHang(@u, @g, @a, @method, @code)`,
            { u, g: input.MaGioHang, a: input.MaDiaChi, method: input.PhuongThucTT, code: input.ChuoiMaSuDung });
    } catch (error) {
        if (error.number === 208) fail(57010, 'Chức năng tính trước đơn hàng chưa sẵn sàng.');
        throw error;
    }
    if (!calc) fail(57000);
    if (calc.MaLoi !== 0) fail(calc.MaLoi);
    const c = await cart(tx, u);
    const address = await row(tx, 'SELECT * FROM dbo.DIA_CHI_NHAN_HANG WHERE MaDiaChi=@a AND MaKhachHang=@u', { a: input.MaDiaChi, u });
    if (!address || c.MaGioHang !== input.MaGioHang) fail(57006);
    const money = {
        TongTienHang: Number(calc.TongTienHang),
        SoTienGiamGia: Number(calc.SoTienGiamGia),
        TienMonSauGiam: Number(calc.TienMonSauGiam),
        PhiGiaoHang: Number(calc.PhiGiaoHang),
        TongTienPhaiTra: Number(calc.TongTienPhaiTra)
    };
    if (!Number.isSafeInteger(money.TongTienPhaiTra)) fail(57000);
    return { address, MaGiamGia: calc.MaGiamGia, items: c.DanhSach, money };
}
function signature(value) { return createHmac('sha256', quoteKey).update(value).digest('base64url'); }
function fingerprint(quote) { return createHash('sha256').update(JSON.stringify(quote)).digest('base64url'); }
function sign(data) {
    const payload = Buffer.from(JSON.stringify(data)).toString('base64url');
    return payload + '.' + signature(payload);
}
function readQuote(proof, u, g) {
    const [payload, mac, extra] = str(proof, 2000).split('.');
    if (extra !== undefined || !/^[\w-]{43}$/.test(mac ?? '') ||
        !timingSafeEqual(Buffer.from(signature(payload)), Buffer.from(mac))) fail(57006);
    const data = JSON.parse(Buffer.from(payload, 'base64url').toString());
    if (data.u !== u || data.input.MaGioHang !== g || data.exp <= Date.now()) fail(57006);
    return data;
}
const summaryFields = `MaDonHang,ThoiDiemDat,TrangThaiHienTai,HinhThucNhan,PhuongThucTT,TongTienHang,SoTienGiamGia,
    TongTienHang-SoTienGiamGia AS TienMonSauGiam,PhiGiaoHang,TongTienPhaiTra,YeuCauHoanTienLuc,LyDoYeuCauHoanTien,TuChoiHoanTienLuc`;
function summary(rec) {
    const result = Object.fromEntries(['MaDonHang','ThoiDiemDat','TrangThaiHienTai','HinhThucNhan','PhuongThucTT','TongTienHang',
        'SoTienGiamGia','TienMonSauGiam','PhiGiaoHang','TongTienPhaiTra','YeuCauHoanTienLuc','LyDoYeuCauHoanTien'].map(k => [k, rec[k]]));
    result.ThoiDiemDat = time(rec.ThoiDiemDat);
    result.YeuCauHoanTienLuc = time(rec.YeuCauHoanTienLuc);
    result.TuChoiHoanTienLuc = time(rec.TuChoiHoanTienLuc);
    return result;
}
async function saveOrder(tx, params) {
    await query(tx, `DECLARE @placed datetime2(0)=${now};
        INSERT dbo.DON_HANG(MaDonHang,ThoiDiemDat,TrangThaiHienTai,PhuongThucTT,PhiGiaoHang,GhiChuChung,HinhThucNhan,ViTriTaiQuan,
          TenNguoiNhan,SDTNguoiNhan,SoNhaViTriNhan,DuongNhan,PhuongXaNhan,TinhThanhPhoNhan,MaKhachHang,MaGioHang,MaGiamGia)
        VALUES(@d,@placed,N'Chờ xác nhận',@method,@PhiGiaoHang,@note,@channel,@location,
          @TenNguoiNhan,@SDTNhanHang,@SoNhaViTri,@Duong,@PhuongXa,@TinhThanhPho,@u,@g,@discount);
        INSERT dbo.CHI_TIET_DON_HANG(MaDonHang,STTDong,MaPhienBan,SoLuong,DonGiaLucDat,GhiChuTuyChinh,STTDongMuaKem)
        SELECT @d,c.STTDong,c.MaPhienBan,c.SoLuong,p.GiaBanHienTai,c.GhiChuTuyChinh,c.STTDongMuaKem
          FROM dbo.CHI_TIET_GIO_HANG c JOIN dbo.PHIEN_BAN_SAN_PHAM p ON p.MaPhienBan=c.MaPhienBan WHERE c.MaGioHang=@g;
        UPDATE dbo.DON_HANG SET SoTienGiamGia=@SoTienGiamGia WHERE MaDonHang=@d;
        INSERT dbo.LICH_SU_TRANG_THAI(MaDonHang,STTTrongDon,TrangThaiSau,ThoiDiemThayDoi,MaNguoiDung)
        VALUES(@d,1,N'Chờ xác nhận',@placed,@actor);
        UPDATE dbo.GIO_HANG SET TrangThai=N'Đã chuyển thành đơn',ThoiDiemCapNhat=@placed WHERE MaGioHang=@g;`, params);
    return row(tx, `SELECT ${summaryFields} FROM dbo.DON_HANG WHERE MaDonHang=@d`, { d: params.d });
}
router.use('/gio-hang', guard('KhachHang'));
router.get('/gio-hang', route(async (req, res) => res.json(safeCart(await transaction(tx => cart(tx, req.user.MaNguoiDung))))));
for (const [method, path] of [['post','/gio-hang/dong'],['patch','/gio-hang/dong/:seq'],['delete','/gio-hang/dong/:seq']])
    router[method](path, route(async (req, res) => res.status(method === 'post' ? 201 : 200)
        .json(await transaction(tx => editCart(tx, req)))));
router.post('/don-hang/tinh-truoc', guard('KhachHang'), route(async (req, res) => {
    const b = req.body ?? {}, u = req.user.MaNguoiDung;
    const input = { MaGioHang: str(b.MaGioHang, 20), MaDiaChi: str(b.MaDiaChi, 20),
        PhuongThucTT: oneOf(b.PhuongThucTT, methods), ChuoiMaSuDung: str(b.ChuoiMaSuDung ?? null, 32, true) };
    const quote = await transaction(tx => calculate(tx, u, input));
    const exp = Date.now() + 600000;
    res.json({ ...quote.money, MaXacNhanGia: sign({ u, input, exp, fingerprint: fingerprint(quote) }),
        HetHanLuc: new Date(exp).toISOString(), DanhSach: quote.items.map(({ MaSanPham, ...d }) => d) });
}));
router.post('/don-hang', guard('KhachHang'), route(async (req, res) => {
    const b = req.body ?? {}, u = req.user.MaNguoiDung, g = str(b.MaGioHang, 20);
    const note = str(b.GhiChuChung ?? null, 250, true);
    const result = await transaction(async tx => {
        await lockCustomer(tx, u);
        const prior = await row(tx, `SELECT ${summaryFields} FROM dbo.DON_HANG WHERE MaGioHang=@g AND MaKhachHang=@u`, { g, u });
        if (prior) return { status: 200, order: summary(prior) };
        const data = readQuote(b.MaXacNhanGia, u, g);
        let q;
        try { q = await calculate(tx, u, data.input); }
        catch (e) { if ([57001, 57005, 57011, 57012].includes(e.code)) fail(57006); throw e; }
        if (fingerprint(q) !== data.fingerprint || data.exp <= Date.now()) fail(57006);
        const d = id('DH');
        const rec = await saveOrder(tx, { ...q.address, ...q.money, g, d, u, note, actor: u,
            channel: 'Giao hàng', location: null, discount: q.MaGiamGia, method: data.input.PhuongThucTT });
        if (rec.TongTienPhaiTra !== q.money.TongTienPhaiTra) fail(57006);
        return { status: 201, order: summary(rec) };
    });
    if (result.status === 201) {
        emitOrderEvent({ MaDonHang: result.order.MaDonHang, MaKhachHang: u, Loai: 'TaoMoi' });
    }
    res.status(result.status).json(result.order);
}));
const admin = guard('QuanTriVien');
const walkIn = 'ND_KHACH_LE';
router.get('/admin/don-hang/tai-quan/khach-hang', admin, route(async (req, res) => {
    const keyword = str(req.query.TuKhoa, 120);
    res.json(await rows(null, `SELECT TOP (20) k.MaNguoiDung,n.Ho,n.TenGoi,n.SoDienThoai
        FROM dbo.KHACH_HANG k JOIN dbo.NGUOI_DUNG n ON n.MaNguoiDung=k.MaNguoiDung
        JOIN dbo.TAI_KHOAN a ON a.MaNguoiDung=k.MaNguoiDung AND a.TrangThai=N'Hoạt động'
        WHERE CHARINDEX(@keyword,CONCAT(n.Ho,N' ',n.TenGoi))>0
           OR CHARINDEX(@keyword,n.SoDienThoai)>0 OR k.MaNguoiDung=@keyword
        ORDER BY n.TenGoi,n.Ho,k.MaNguoiDung`, { keyword }));
}));

router.post('/admin/don-hang/tai-quan', admin, route(async (req, res) => {
    const b = req.body ?? {}, actor = req.user.MaNguoiDung;
    const d = str(b.MaYeuCau, 18), u = str(b.MaKhachHang ?? walkIn, 20);
    const customerName = str(b.TenKhachHang ?? null, 120, true);
    const voucherCode = str(b.ChuoiMaSuDung ?? null, 32, true);
    const location = str(b.ViTriTaiQuan ?? null, 50, true), note = str(b.GhiChuChung ?? null, 250, true);
    if (!/^DH[A-F0-9]{16}$/.test(d) || !Array.isArray(b.DanhSach) || !b.DanhSach.length || b.DanhSach.length > 50
        || b.DanhSach.some(item => !item || typeof item !== 'object')) fail(57000);

    const result = await transaction(async tx => {
        const prior = await row(tx, `SELECT ${summaryFields},MaKhachHang FROM dbo.DON_HANG WITH (UPDLOCK,HOLDLOCK)
            WHERE MaDonHang=@d`, { d });
        if (prior) {
            if (prior.HinhThucNhan !== 'Tại quán' || prior.MaKhachHang !== u) fail(57008);
            return { status: 200, order: summary(prior) };
        }
        let guest;
        if (u === walkIn) {
            const walkInExists = await row(tx, 'SELECT MaNguoiDung FROM dbo.KHACH_HANG WHERE MaNguoiDung=@u', { u });
            if (!walkInExists) fail(57010, 'Thiếu dữ liệu khách lẻ trong CSDL.');
            guest = { TenNguoiNhan: customerName ?? 'Khách lẻ', SDTNhanHang: null };
        } else {
            guest = await row(tx, `SELECT CONCAT(n.Ho,N' ',n.TenGoi) TenNguoiNhan,NULLIF(n.SoDienThoai,N'') SDTNhanHang
                FROM dbo.KHACH_HANG k JOIN dbo.NGUOI_DUNG n ON n.MaNguoiDung=k.MaNguoiDung
                WHERE k.MaNguoiDung=@u AND EXISTS (SELECT 1 FROM dbo.TAI_KHOAN a
                    WHERE a.MaNguoiDung=@u AND a.TrangThai=N'Hoạt động')`, { u });
            if (!guest) fail(57005, 'Không tìm thấy thành viên đang hoạt động.');
            if (customerName) guest.TenNguoiNhan = customerName;
        }

        const g = id('GH');
        await query(tx, `INSERT dbo.GIO_HANG(MaGioHang,MaKhachHang,ThoiDiemTao,ThoiDiemCapNhat,TrangThai)
            VALUES(@g,@u,${now},${now},N'Đã chuyển thành đơn')`, { g, u });
        let seq = 1;
        for (const line of b.DanhSach) seq = await addCartLine(tx, g, seq, line);

        let discountAmount = 0, discountId = null;
        if (voucherCode) {
            const cartItems = await rows(tx, `SELECT s.MaSanPham, CONVERT(decimal(19,0),p.GiaBanHienTai*c.SoLuong) AS ThanhTien
                FROM dbo.CHI_TIET_GIO_HANG c
                JOIN dbo.PHIEN_BAN_SAN_PHAM p ON p.MaPhienBan=c.MaPhienBan
                JOIN dbo.SAN_PHAM s ON s.MaSanPham=p.MaSanPham
                WHERE c.MaGioHang=@g`, { g });
            const totalGoods = sum(cartItems);
            if (!Number.isSafeInteger(totalGoods) || totalGoods <= 0) fail(57000);
            const discount = await row(tx, `SELECT m.MaDinhDanh,
                CASE WHEN m.LoaiGiam=N'Số tiền' THEN IIF(m.GiaTriGiam>@total,@total,m.GiaTriGiam)
                  ELSE IIF(ROUND(CONVERT(decimal(19,0),@total)*m.GiaTriGiam/100,0)>m.MucGiamToiDa,
                    m.MucGiamToiDa,ROUND(CONVERT(decimal(19,0),@total)*m.GiaTriGiam/100,0)) END AS Amount
                FROM dbo.MA_GIAM_GIA m WITH (UPDLOCK,HOLDLOCK)
                WHERE m.ChuoiMaSuDung=@code AND ${activeVoucher} AND @total>=m.GiaTriDonToiThieu
                  AND NOT EXISTS (SELECT 1 FROM OPENJSON(@items) j WHERE NOT EXISTS
                    (SELECT 1 FROM dbo.AP_DUNG_MA_GIAM_GIA a WHERE a.MaDinhDanh=m.MaDinhDanh AND a.MaSanPham=j.value))`,
            { code: voucherCode, total: totalGoods, items: JSON.stringify(cartItems.map(item => item.MaSanPham)) });
            if (!discount) fail(57001);
            discountAmount = Number(discount.Amount);
            discountId = discount.MaDinhDanh;
            if (totalGoods - discountAmount <= 0) fail(57001, 'Mã giảm giá không thể giảm toàn bộ tiền đơn tại quán.');
        }

        const rec = await saveOrder(tx, { ...guest, SoNhaViTri: null, Duong: null, PhuongXa: null, TinhThanhPho: null,
            PhiGiaoHang: 0, SoTienGiamGia: discountAmount, g, d, u, actor, note, location, discount: discountId,
            channel: 'Tại quán', method: 'Tiền mặt' });
        if (rec.TongTienPhaiTra <= 0 || !Number.isSafeInteger(rec.TongTienPhaiTra)) fail(57000, 'Tổng tiền vượt giới hạn hoặc không hợp lệ.');
        return { status: 201, order: summary(rec) };
    });
    if (result.status === 201) emitOrderEvent({ MaDonHang: d, MaKhachHang: u, Loai: 'TaoMoi' });
    res.status(result.status).json(result.order);
}));

module.exports = { router, summaryFields, summary };
