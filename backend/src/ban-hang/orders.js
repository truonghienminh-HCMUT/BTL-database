const express = require('express');
const { guard } = require('./auth');
const { summaryFields, summary } = require('./cart');
const { subscribe, emitOrderEvent } = require('./order-events');
const { fail, route, str, oneOf, time, now, id, range, paging, offset, page, query, rows, row, transaction } = require('./common');
const router = express.Router();
const customer = guard('KhachHang'), admin = guard('QuanTriVien');
const states = ['Chờ xác nhận','Đã xác nhận','Đang chuẩn bị','Đang giao','Hoàn tất','Đã hủy'];
const [waiting, confirmed, preparing, delivering, complete, canceled] = states;
const paid = 'Thành công', pending = 'Đang chờ', failed = 'Thất bại';
const collection = 'Thu tiền', refund = 'Hoàn tiền', online = 'Trực tuyến';
const atShop = 'Tại quán';
const beforePreparation = [waiting, confirmed];
const refundableOrderStates = [...beforePreparation, delivering, canceled];
const demo = () => process.env.PAYMENT_DEMO === 'true';
const details = `MaGioHang,GhiChuChung,LyDoHuy,MaGiamGia,MaDonVi,MaVanDon,TenNguoiNhan,SDTNguoiNhan,
    SoNhaViTriNhan,DuongNhan,PhuongXaNhan,TinhThanhPhoNhan,ViTriTaiQuan`;
const txFields = `MaGiaoDich,MaDonHang,MaGiaoDichGoc,LoaiGiaoDich,PhuongThuc,SoTien,TrangThai,ThoiDiemKhoiTao,ThoiDiemHoanTat`;
function publicPayment(g, canConfirm = false) {
    return g ? { ...g, ThoiDiemKhoiTao: time(g.ThoiDiemKhoiTao), ThoiDiemHoanTat: time(g.ThoiDiemHoanTat),
        CoTheXacNhanKetQuaDemo: canConfirm } : null;
}
async function getOrder(tx, req, isAdmin, lock = false) {
    const d = str(req.params.d, 20), u = isAdmin ? null : req.user.MaNguoiDung;
    const raw = await row(tx, `SELECT MaKhachHang,${summaryFields},${details} FROM dbo.DON_HANG ${lock ? 'WITH (UPDLOCK,HOLDLOCK)' : ''}
         WHERE MaDonHang=@d AND (@u IS NULL OR MaKhachHang=@u)`, { d, u });
    if (!raw) fail(57005);
    const { MaKhachHang: customerId, ...order } = raw;
    const payments = await rows(tx, `SELECT ${txFields} FROM dbo.GIAO_DICH_THANH_TOAN WHERE MaDonHang=@d
        ORDER BY ThoiDiemKhoiTao DESC,MaGiaoDich DESC`, { d });
    const shipping = order.MaDonVi ? await row(tx, 'SELECT TrangThai FROM dbo.DON_VI_GIAO_HANG WHERE MaDonVi=@m', { m: order.MaDonVi }) : null;
    const schema = await row(tx, "SELECT COL_LENGTH(N'dbo.DON_HANG',N'SoTienGiaoDichKyVong') AS Col");
    return { order, customerId, payments, shipping, codReady: schema.Col !== null };
}
const find = (s, kind, status) => s.payments.find(g => g.LoaiGiaoDich === kind && (!status || g.TrangThai === status));
function hasOpenRefundRequest(order) {
    return Boolean(order.YeuCauHoanTienLuc && !order.TuChoiHoanTienLuc && order.TrangThaiHienTai !== complete);
}
function actions(s, isAdmin) {
    const d = s.order, st = d.TrangThaiHienTai, isOnline = d.PhuongThucTT === online;
    const hasPayment = find(s, collection, paid), pendingPayment = find(s, collection, pending);
    const canRefund = isOnline && hasPayment && !pendingPayment && refundableOrderStates.includes(st)
        && !find(s, refund, paid) && !find(s, refund, pending);
    const activeShipping = s.shipping?.TrangThai === 'Hoạt động';
    const list = [];
    if (!isAdmin) {
        if (st === waiting && !hasPayment && !pendingPayment) list.push('HuyDon');
        if (demo() && isOnline && [waiting, confirmed, preparing].includes(st) && !hasPayment && !pendingPayment)
            list.push(find(s, collection, failed) ? 'ThuLaiThanhToan' : 'BatDauThanhToan');
        if (canRefund && (!d.YeuCauHoanTienLuc || (st === canceled && d.TuChoiHoanTienLuc)))
            list.push('YeuCauHoanTien');
    } else {
        const openRequest = hasOpenRefundRequest(d), refundPayment = find(s, refund);
        if (openRequest || refundPayment) {
            if (demo() && canRefund && openRequest) list.push('TaoHoanTien');
            if (openRequest && !refundPayment) list.push('TuChoiHoanTien');
            return list;
        }
        if (st === waiting) list.push('XacNhanDon');
        if (st === confirmed) list.push('BatDauChuanBi');
        if (!pendingPayment && (beforePreparation.includes(st) || (!isOnline && st === preparing)))
            list.push('HuyDon');
        if (d.HinhThucNhan === atShop) {
            if (st === preparing) list.push('HoanTat');
            return list;
        }
        if ([confirmed, preparing].includes(st) && (isOnline || !hasPayment)) list.push('PhanCongGiao');
        if (st === preparing && activeShipping) {
            if (!isOnline && !hasPayment && !pendingPayment && s.codReady && d.TienMonSauGiam > 0) list.push('GhiUngCOD');
            if (hasPayment) list.push('BanGiao');
        }
        if (st === delivering) {
            list.push('GiaoThatBai');
            if (hasPayment) list.push('HoanTat');
        }
    }
    return list;
}
function canResolve(s, g) {
    return demo() && g.PhuongThuc === online && g.TrangThai === pending &&
        (g.LoaiGiaoDich === collection
            ? [waiting, confirmed, preparing].includes(s.order.TrangThaiHienTai)
            : s.order.TrangThaiHienTai === canceled && find(s, collection, paid)?.MaGiaoDich === g.MaGiaoDichGoc);
}
async function detail(tx, s, isAdmin) {
    const d = s.order, params = { d: d.MaDonHang };
    const record = await query(tx, `SELECT c.STTDong,c.STTDongMuaKem,c.MaPhienBan,p.TenPhienBan,s.TenSanPham,
        c.SoLuong,c.GhiChuTuyChinh,c.DonGiaLucDat,c.ThanhTien,
        dg.MaDanhGia,dg.SoSao AS SoSaoDanhGia,dg.NoiDung AS NoiDungDanhGia
        FROM dbo.CHI_TIET_DON_HANG c
        JOIN dbo.PHIEN_BAN_SAN_PHAM p ON p.MaPhienBan=c.MaPhienBan JOIN dbo.SAN_PHAM s ON s.MaSanPham=p.MaSanPham
        LEFT JOIN dbo.DANH_GIA dg ON dg.MaDonHang=c.MaDonHang AND dg.STTDong=c.STTDong
        WHERE c.MaDonHang=@d ORDER BY c.STTDong;
        SELECT STTTrongDon,TrangThaiTruoc,TrangThaiSau,ThoiDiemThayDoi,GhiChu FROM dbo.LICH_SU_TRANG_THAI
        WHERE MaDonHang=@d ORDER BY STTTrongDon;`, params);
    const result = { ...d, ThoiDiemDat: time(d.ThoiDiemDat), YeuCauHoanTienLuc: time(d.YeuCauHoanTienLuc),
        TuChoiHoanTienLuc: time(d.TuChoiHoanTienLuc),
        ChiTiet: record.recordsets[0],
        LichSu: record.recordsets[1].map(x => ({ ...x, ThoiDiemThayDoi: time(x.ThoiDiemThayDoi) })),
        HanhDongChoPhep: actions(s, isAdmin) };
    if (isAdmin) result.TienUngCOD = d.PhuongThucTT === 'COD' ? d.TienMonSauGiam : null;
    return result;
}
async function listOrders(req, isAdmin) {
    const p = paging(req.query), bounds = range(req.query);
    const state = req.query.TrangThaiHienTai === undefined ? null : oneOf(req.query.TrangThaiHienTai, states);
    const d = !isAdmin || req.query.MaDonHang === undefined ? null : str(req.query.MaDonHang, 20);
    const filter = `FROM dbo.DON_HANG WHERE (@u IS NULL OR MaKhachHang=@u) AND (@state IS NULL OR TrangThaiHienTai=@state)
        AND (@d IS NULL OR MaDonHang=@d) AND (@dateFrom IS NULL OR ThoiDiemDat>=@dateFrom)
        AND (@dateTo IS NULL OR ThoiDiemDat<@dateTo)`;
    const result = page(await query(null, `SELECT COUNT(*) Total ${filter};
        SELECT ${summaryFields},
            (SELECT TOP 1 g.TrangThai FROM dbo.GIAO_DICH_THANH_TOAN g
             WHERE g.MaDonHang = dbo.DON_HANG.MaDonHang AND g.LoaiGiaoDich = N'Hoàn tiền'
             ORDER BY g.ThoiDiemKhoiTao DESC, g.MaGiaoDich DESC) AS TrangThaiHoanTien
        ${filter} ORDER BY ThoiDiemDat DESC,MaDonHang DESC ${offset}`,
    { ...p, dateFrom: bounds.from, dateTo: bounds.to, u: isAdmin ? null : req.user.MaNguoiDung, d, state }), p);
    result.DanhSach = result.DanhSach.map(rec => ({ ...summary(rec), TrangThaiHoanTien: rec.TrangThaiHoanTien ?? null }));
    return result;
}
async function change(tx, s, next, u, note, reason) {
    await query(tx, `DECLARE @stamp datetime2(0)=${now};
        SELECT @stamp=CASE WHEN MAX(ThoiDiemThayDoi)>@stamp THEN MAX(ThoiDiemThayDoi) ELSE @stamp END
        FROM dbo.LICH_SU_TRANG_THAI WHERE MaDonHang=@d;
        UPDATE dbo.DON_HANG SET TrangThaiHienTai=@next,LyDoHuy=@reason WHERE MaDonHang=@d;
        INSERT dbo.LICH_SU_TRANG_THAI(MaDonHang,STTTrongDon,TrangThaiTruoc,TrangThaiSau,ThoiDiemThayDoi,MaNguoiDung,GhiChu)
        SELECT @d,COALESCE(MAX(STTTrongDon),0)+1,@previous,@next,@stamp,@u,@note FROM dbo.LICH_SU_TRANG_THAI WHERE MaDonHang=@d;`,
    { d: s.order.MaDonHang, previous: s.order.TrangThaiHienTai, next, u, note, reason });
}
router.get('/don-hang/su-kien', guard(), route(async (req, res) => {
    if (!req.user.VaiTro.length) fail(57004);
    subscribe(req, res);
}));
router.get('/don-hang', customer, route(async (req, res) => res.json(await listOrders(req, false))));
router.get('/admin/don-hang', admin, route(async (req, res) => res.json(await listOrders(req, true))));
for (const isAdmin of [false, true]) {
    router.get((isAdmin ? '/admin' : '') + '/don-hang/:d', isAdmin ? admin : customer,
        route(async (req, res) => res.json(await transaction(async tx => detail(tx, await getOrder(tx, req, isAdmin), isAdmin)))));
}
router.post('/don-hang/:d/huy', customer, route(async (req, res) => {
    const reason = str(req.body?.LyDoHuy, 250);
    const result = await transaction(async tx => {
        const s = await getOrder(tx, req, false, true);
        if (!actions(s, false).includes('HuyDon')) fail(57007);
        await change(tx, s, canceled, req.user.MaNguoiDung, reason, reason);
        return { body: await detail(tx, await getOrder(tx, req, false), false), customerId: s.customerId };
    });
    emitOrderEvent({ MaDonHang: result.body.MaDonHang, MaKhachHang: result.customerId, Loai: 'TrangThai' });
    res.json(result.body);
}));
function checkRefundOrderState(order) {
    if (order.TrangThaiHienTai === preparing) fail(57007, 'Quán đang chuẩn bị đơn, chưa thể xử lý hoàn tiền.');
    if (order.TrangThaiHienTai === complete) fail(57007, 'Đơn đã hoàn tất, không thể hoàn tiền.');
}
router.post('/don-hang/:d/yeu-cau-hoan-tien', customer, route(async (req, res) => {
    const reason = str(req.body?.LyDoYeuCauHoanTien, 250);
    const result = await transaction(async tx => {
        const s = await getOrder(tx, req, false, true);
        checkRefundOrderState(s.order);
        if (!actions(s, false).includes('YeuCauHoanTien')) fail(57007);
        await query(tx, `UPDATE dbo.DON_HANG
            SET YeuCauHoanTienLuc=${now}, LyDoYeuCauHoanTien=@reason, TuChoiHoanTienLuc=NULL
            WHERE MaDonHang=@d`, { d: s.order.MaDonHang, reason });
        return { body: await detail(tx, await getOrder(tx, req, false), false), customerId: s.customerId };
    });
    emitOrderEvent({ MaDonHang: result.body.MaDonHang, MaKhachHang: result.customerId, Loai: 'ThanhToan' });
    res.json(result.body);
}));
router.post('/admin/don-hang/:d/tu-choi-hoan-tien', admin, route(async (req, res) => {
    const result = await transaction(async tx => {
        const s = await getOrder(tx, req, true, true);
        if (s.order.TuChoiHoanTienLuc) return { body: await detail(tx, s, true) };
        if (!actions(s, true).includes('TuChoiHoanTien')) fail(57007, 'Yêu cầu hoàn tiền này đã được xử lý hoặc không còn chờ duyệt.');
        await query(tx, `UPDATE dbo.DON_HANG SET TuChoiHoanTienLuc=${now} WHERE MaDonHang=@d`, { d: s.order.MaDonHang });
        return { body: await detail(tx, await getOrder(tx, req, true), true), customerId: s.customerId };
    });
    if (result.customerId)
        emitOrderEvent({ MaDonHang: result.body.MaDonHang, MaKhachHang: result.customerId, Loai: 'ThanhToan' });
    res.json(result.body);
}));
router.post('/admin/don-hang/:d/trang-thai', admin, route(async (req, res) => {
    const b = req.body ?? {}, expected = oneOf(b.TrangThaiDuKien, states), next = oneOf(b.TrangThaiSau, states);
    const reason = next === canceled ? str(b.LyDoHuy, 250) : null;
    const note = str(b.GhiChu ?? null, 250, true);
    const map = { [confirmed]: 'XacNhanDon', [preparing]: 'BatDauChuanBi', [delivering]: 'BanGiao', [complete]: 'HoanTat' };
    const result = await transaction(async tx => {
        const s = await getOrder(tx, req, true, true);
        const act = next === canceled ? (expected === delivering ? 'GiaoThatBai' : 'HuyDon') : map[next];
        if (hasOpenRefundRequest(s.order) && !find(s, refund))
            fail(57007, 'Hãy duyệt hoặc từ chối yêu cầu hoàn tiền trước khi chuyển trạng thái đơn.');
        if (s.order.TrangThaiHienTai !== expected || !actions(s, true).includes(act)) fail(57007);
        const codDone = next === complete && s.order.PhuongThucTT === 'COD';
        const shopDone = next === complete && s.order.HinhThucNhan === atShop;
        if (codDone && b.DaTraTienChoTaiXe !== true) fail(57000, 'Cần xác nhận khách đã trả đủ tiền cho tài xế.');
        if (shopDone) {
            if (b.DaThuTienTaiQuan !== true) fail(57000, 'Cần xác nhận đã thu đủ tiền mặt tại quán.');
            if (!find(s, collection, paid)) await payment(tx, s, collection, paid, req.user.MaNguoiDung);
        }
        const statusNote = shopDone ? 'Đã thu đủ tiền mặt tại quán.' : codDone ? 'Khách đã trả đủ tiền cho tài xế.' : note ?? reason;
        await change(tx, s, next, req.user.MaNguoiDung, statusNote, reason);
        return { body: await detail(tx, await getOrder(tx, req, true), true), customerId: s.customerId };
    });
    emitOrderEvent({ MaDonHang: result.body.MaDonHang, MaKhachHang: result.customerId, Loai: 'TrangThai' });
    res.json(result.body);
}));
router.put('/admin/don-hang/:d/giao-hang', admin, route(async (req, res) => {
    const m = str(req.body?.MaDonVi, 20), waybill = str(req.body?.MaVanDon, 40, true);
    const result = await transaction(async tx => {
        const s = await getOrder(tx, req, true, true);
        if (!actions(s, true).includes('PhanCongGiao')) fail(57007);
        if (!(await row(tx, "SELECT MaDonVi FROM dbo.DON_VI_GIAO_HANG WHERE MaDonVi=@m AND TrangThai=N'Hoạt động'", { m }))) fail(57007);
        await query(tx, 'UPDATE dbo.DON_HANG SET MaDonVi=@m,MaVanDon=@waybill WHERE MaDonHang=@d', { d: s.order.MaDonHang, m, waybill });
        return { body: await detail(tx, await getOrder(tx, req, true), true), customerId: s.customerId };
    });
    emitOrderEvent({ MaDonHang: result.body.MaDonHang, MaKhachHang: result.customerId, Loai: 'GiaoHang' });
    res.json(result.body);
}));
router.get('/admin/don-hang/:d/giao-dich', admin, route(async (req, res) => {
    const s = await transaction(tx => getOrder(tx, req, true));
    res.json(s.payments.map(g => publicPayment(g, canResolve(s, g))));
}));
router.get('/don-hang/:d/thanh-toan', customer, route(async (req, res) => {
    const s = await transaction(tx => getOrder(tx, req, false));
    const isOnline = s.order.PhuongThucTT === online;
    res.json({ ThuTien: isOnline ? publicPayment(find(s, collection)) : null,
        HoanTien: isOnline ? publicPayment(find(s, refund)) : null });
}));
async function payment(tx, s, kind, status, actor) {
    const g = id('GD'), d = s.order.MaDonHang, method = s.order.PhuongThucTT;
    const original = kind === refund ? find(s, collection, paid) : null;
    const amount = method === 'COD' ? s.order.TienMonSauGiam : original?.SoTien ?? s.order.TongTienPhaiTra;
    await query(tx, `DECLARE @stamp datetime2(0)=${now};
        SELECT @stamp=CASE WHEN ThoiDiemDat>@stamp THEN ThoiDiemDat ELSE @stamp END FROM dbo.DON_HANG WHERE MaDonHang=@d;
        SELECT @stamp=CASE WHEN MAX(ThoiDiemThayDoi)>@stamp THEN MAX(ThoiDiemThayDoi) ELSE @stamp END
            FROM dbo.LICH_SU_TRANG_THAI WHERE MaDonHang=@d;
        IF @orig IS NOT NULL
            SELECT @stamp=CASE WHEN ThoiDiemHoanTat>@stamp THEN ThoiDiemHoanTat ELSE @stamp END
                FROM dbo.GIAO_DICH_THANH_TOAN WHERE MaGiaoDich=@orig;
        INSERT dbo.GIAO_DICH_THANH_TOAN(MaGiaoDich,LoaiGiaoDich,PhuongThuc,SoTien,ThoiDiemKhoiTao,
          ThoiDiemHoanTat,TrangThai,MaDonHang,MaGiaoDichGoc,MaQTV)
        VALUES(@g,@kind,@method,@amount,@stamp,CASE WHEN @status=N'Thành công' THEN @stamp END,@status,@d,@orig,@actor);`,
    { g, d, method, amount, kind, status, orig: original?.MaGiaoDich ?? null, actor });
    return row(tx, `SELECT ${txFields} FROM dbo.GIAO_DICH_THANH_TOAN WHERE MaGiaoDich=@g`, { g });
}
for (const [path, isAdmin, mode] of [
    ['/don-hang/:d/thanh-toan', false, 'online'],
    ['/admin/don-hang/:d/ung-cod', true, 'cod'],
    ['/admin/don-hang/:d/hoan-tien', true, 'refund']
]) {
    router.post(path, isAdmin ? admin : customer, route(async (req, res) => {
        const result = await transaction(async tx => {
            let s = await getOrder(tx, req, isAdmin, true);
            const cod = mode === 'cod', kind = mode === 'refund' ? refund : collection;
            if (kind === refund) checkRefundOrderState(s.order);
            if (s.order.PhuongThucTT !== (cod ? 'COD' : online)) fail(57007);
            if (cod && !s.codReady) fail(57010);
            if (!cod && !demo()) fail(57010);
            const existing = find(s, kind, paid) ?? (!cod ? find(s, kind, pending) : null);
            if (existing) return { status: 200, body: publicPayment(existing, isAdmin && canResolve(s, existing)) };
            if (kind === refund && !hasOpenRefundRequest(s.order))
                fail(57007, s.order.TuChoiHoanTienLuc ? 'Yêu cầu hoàn tiền đã bị từ chối.' : 'Khách hàng chưa gửi yêu cầu hoàn tiền cho đơn này.');
            const possible = actions(s, isAdmin);
            const required = cod ? ['GhiUngCOD'] : kind === refund ? ['TaoHoanTien'] : ['BatDauThanhToan','ThuLaiThanhToan'];
            if (!required.some(a => possible.includes(a))) fail(57007);
            if (kind === refund && s.order.TrangThaiHienTai !== canceled) {
                const cancelReason = s.order.LyDoYeuCauHoanTien || 'Hoàn tiền theo xử lý của quản trị viên.';
                await change(tx, s, canceled, req.user.MaNguoiDung, cancelReason, cancelReason);
                s = await getOrder(tx, req, isAdmin, true);
            }
            const g = await payment(tx, s, kind, cod ? paid : pending, isAdmin ? req.user.MaNguoiDung : null);
            return { status: 201, body: publicPayment(g, isAdmin && canResolve(s, g)), customerId: s.customerId, orderId: s.order.MaDonHang };
        });
        if (result.status === 201) {
            emitOrderEvent({ MaDonHang: result.orderId, MaKhachHang: result.customerId, Loai: 'ThanhToan' });
        }
        res.status(result.status).json(result.body);
    }));
}
router.post('/admin/don-hang/:d/giao-dich/:g/ket-qua-demo', admin, route(async (req, res) => {
    if (!demo()) fail(57010);
    const g = str(req.params.g, 20), status = oneOf(req.body?.KetQua, [paid, failed]);
    const result = await transaction(async tx => {
        const s = await getOrder(tx, req, true, true);
        const item = s.payments.find(p => p.MaGiaoDich === g);
        if (!item) fail(57005);
        if (item.PhuongThuc !== online) fail(57007);
        if (item.TrangThai === status) return { body: publicPayment(item), changed: false };
        if (!canResolve(s, item)) fail(57007);
        await query(tx, `UPDATE dbo.GIAO_DICH_THANH_TOAN SET TrangThai=@status,
            ThoiDiemHoanTat=CASE WHEN ThoiDiemKhoiTao>${now} THEN ThoiDiemKhoiTao ELSE ${now} END WHERE MaGiaoDich=@g`, { g, status });
        return {
            body: publicPayment(await row(tx, `SELECT ${txFields} FROM dbo.GIAO_DICH_THANH_TOAN WHERE MaGiaoDich=@g`, { g })),
            changed: true,
            orderId: s.order.MaDonHang,
            customerId: s.customerId
        };
    });
    if (result.changed) {
        emitOrderEvent({ MaDonHang: result.orderId, MaKhachHang: result.customerId, Loai: 'ThanhToan' });
    }
    res.json(result.body);
}));
module.exports = { router, txFields, publicPayment };
