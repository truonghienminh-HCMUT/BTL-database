const express = require('express');
const { guard, signedInAccount } = require('./auth');
const { fail, route, str, integer, oneOf, id, day, time, now, paging, page, offset, query, rows, row, transaction } = require('./common');
const { imageBody, parseProductInput, productPhotoUrls, storeProductImages, sendProductImage } = require('./product-images');
const router = express.Router(), admin = guard('QuanTriVien'), customer = guard('KhachHang');
const active = ['Hoạt động','Ngừng hoạt động'];
const productStatuses = ['Đang kinh doanh','Ngừng kinh doanh'];
function stripVietnamese(value) {
    return String(value ?? '')
        .normalize('NFD')
        .replace(/[\u0300-\u036f]/g, '')
        .replace(/đ/g, 'd')
        .replace(/Đ/g, 'D')
        .trim()
        .replace(/\s+/g, ' ')
        .toLowerCase();
}
const categories = 'MaDanhMuc,TenDanhMuc,MaDanhMucCha,MoTa';
const productFields = `s.MaSanPham,s.TenSanPham,s.MoTa,s.MaDanhMuc,s.TrangThaiKinhDoanh,
   CASE WHEN t.MaSanPham IS NULL THEN N'Đồ uống' ELSE N'Topping' END LoaiSanPham,
   v.HinhThucPhucVu,v.ThoiGianChuanBi`;
const productFrom = `FROM dbo.SAN_PHAM s LEFT JOIN dbo.TOPPING t ON t.MaSanPham=s.MaSanPham
    LEFT JOIN dbo.DO_UONG_PHA_CHE v ON v.MaSanPham=s.MaSanPham`;
const reviews = 'MaDanhGia,MaDonHang,STTDong,MaSanPham,SoSao,NoiDung,ThoiDiemTao,TrangThai';
const reviewFrom = `FROM (SELECT r.MaDanhGia,r.MaDonHang,r.STTDong,r.SoSao,r.NoiDung,r.ThoiDiemTao,r.TrangThai,r.MaKhachHang,p.MaSanPham
  FROM dbo.DANH_GIA r JOIN dbo.CHI_TIET_DON_HANG c ON c.MaDonHang=r.MaDonHang AND c.STTDong=r.STTDong
  JOIN dbo.PHIEN_BAN_SAN_PHAM p ON p.MaPhienBan=c.MaPhienBan) r`;
const discountFields = 'MaDinhDanh,ChuoiMaSuDung,TenChuongTrinh,ThoiDiemBatDau,ThoiDiemKetThuc,TrangThai,LoaiGiam,GiaTriGiam,MucGiamToiDa,GiaTriDonToiThieu,GioiHanLuotDung';
function optional(query, key, max = 20) { return query[key] === undefined ? null : str(query[key], max); }
async function list(tx, p, fields, from, where, order, params = {}, prefix = '') {
    return page(await query(tx, `${prefix} SELECT COUNT(*) Total ${from} WHERE ${where};
       ${prefix} SELECT ${fields} ${from} WHERE ${where} ORDER BY ${order} ${offset};`, { ...p, ...params }), p);
}
function array(value, max, validate) {
    if (!Array.isArray(value) || value.length > max) fail(57000);
    const result = value.map(validate);
    if (new Set(result.map(v => v.toLowerCase())).size !== result.length) fail(57000, 'Danh sách chứa dữ liệu trùng.');
    return result;
}
async function images(tx, ma) {
    return (await rows(tx, 'SELECT URLHinhAnh FROM dbo.HINH_ANH_SAN_PHAM WHERE MaSanPham=@ma ORDER BY URLHinhAnh', { ma }))
        .map(x => x.URLHinhAnh);
}
async function publicProduct(tx, product) {
    const { MaSanPham,TenSanPham,MoTa,MaDanhMuc,LoaiSanPham } = product;
    const PhienBan = await rows(tx, `SELECT MaPhienBan,TenPhienBan,GiaBanHienTai,TrangThaiKhaDung,DungTichMl,KhoiLuongG
        FROM dbo.PHIEN_BAN_SAN_PHAM WHERE MaSanPham=@ma AND DaXoa=0 ORDER BY TenPhienBan,MaPhienBan`, { ma: MaSanPham });
    return { MaSanPham,TenSanPham,MoTa,MaDanhMuc,LoaiSanPham,HinhAnh: await images(tx, MaSanPham),PhienBan };
}
async function adminProduct(tx, product) {
    const { HinhThucPhucVu, ThoiGianChuanBi, ...base } = product;
    return { ...base, ...(base.LoaiSanPham === 'Đồ uống' ? { HinhThucPhucVu, ThoiGianChuanBi } : {}),
        HinhAnh: await images(tx, base.MaSanPham) };
}
router.get('/danh-muc', route(async (req, res) => res.json(await rows(null, `SELECT ${categories}
    FROM dbo.DANH_MUC WHERE DaXoa=0 ORDER BY TenDanhMuc,MaDanhMuc`))));
router.get('/anh-san-pham/:name', sendProductImage);
router.get('/thuc-don', route(async (req, res) => {
    const dm = optional(req.query, 'MaDanhMuc'), kw = optional(req.query, 'TuKhoa', 120);
    const type = req.query.LoaiSanPham === undefined ? null : oneOf(req.query.LoaiSanPham, ['Đồ uống','Topping']);
    const p = paging(req.query);
    const result = await transaction(async tx => {
        const items = await list(tx, p, productFields, productFrom,
            `s.TrangThaiKinhDoanh=N'Đang kinh doanh' AND EXISTS (SELECT 1 FROM dbo.DANH_MUC d WHERE d.MaDanhMuc=s.MaDanhMuc AND d.DaXoa=0)
             AND (@dm IS NULL OR s.MaDanhMuc IN (SELECT MaDanhMuc FROM subtree))
             AND (@type IS NULL OR @type=CASE WHEN t.MaSanPham IS NULL THEN N'Đồ uống' ELSE N'Topping' END)
             AND (@kw IS NULL OR CHARINDEX(@kw,s.TenSanPham)>0 OR EXISTS (SELECT 1 FROM dbo.PHIEN_BAN_SAN_PHAM b
                WHERE b.MaSanPham=s.MaSanPham AND b.DaXoa=0 AND CHARINDEX(@kw,b.TenPhienBan)>0))`,
            's.TenSanPham,s.MaSanPham', { dm, kw, type }, `;WITH subtree AS
                (SELECT MaDanhMuc FROM dbo.DANH_MUC WHERE MaDanhMuc=@dm AND DaXoa=0 UNION ALL
                 SELECT c.MaDanhMuc FROM dbo.DANH_MUC c JOIN subtree x ON c.MaDanhMucCha=x.MaDanhMuc WHERE c.DaXoa=0)`);
        for (const [i, mon] of items.DanhSach.entries()) items.DanhSach[i] = await publicProduct(tx, mon);
        return items;
    });
    res.json(result);
}));
router.get('/san-pham/:ma', route(async (req, res) => {
    const ma = str(req.params.ma, 20);
    res.json(await transaction(async tx => {
        const product = await row(tx, `SELECT ${productFields} ${productFrom} WHERE s.MaSanPham=@ma AND s.TrangThaiKinhDoanh=N'Đang kinh doanh'`, { ma });
        if (!product) fail(57005);
        return publicProduct(tx, product);
    }));
}));
router.get('/san-pham/:ma/danh-gia', route(async (req, res) => {
    const ma = str(req.params.ma, 20), p = paging(req.query);
    const account = await signedInAccount(req), u = account?.IsCustomer ? account.MaNguoiDung : null;
    if (!(await row(null, "SELECT MaSanPham FROM dbo.SAN_PHAM WHERE MaSanPham=@ma AND TrangThaiKinhDoanh=N'Đang kinh doanh'", { ma }))) fail(57005);
    const result = await list(null, p, `MaDanhGia,SoSao,NoiDung,ThoiDiemTao,
        CASE WHEN MaKhachHang=@u THEN MaDonHang END DonHangCuaBan`, reviewFrom,
        "MaSanPham=@ma AND TrangThai=N'Hiển thị'", 'ThoiDiemTao DESC,MaDanhGia DESC', { ma, u });
    result.DanhSach = result.DanhSach.map(x => ({ ...x, ThoiDiemTao: time(x.ThoiDiemTao) }));
    res.set('Cache-Control', 'private, no-store').json(result);
}));
router.get('/san-pham/:ma/don-co-the-danh-gia', customer, route(async (req, res) => {
    const ma = str(req.params.ma, 20), u = req.user.MaNguoiDung;
    if (!(await row(null, "SELECT MaSanPham FROM dbo.SAN_PHAM WHERE MaSanPham=@ma AND TrangThaiKinhDoanh=N'Đang kinh doanh'", { ma }))) fail(57005);
    const items = await rows(null, `SELECT d.MaDonHang, d.ThoiDiemDat, c.STTDong, c.SoLuong, p.TenPhienBan
        FROM dbo.DON_HANG d
        JOIN dbo.CHI_TIET_DON_HANG c ON c.MaDonHang = d.MaDonHang
        JOIN dbo.PHIEN_BAN_SAN_PHAM p ON p.MaPhienBan = c.MaPhienBan
        WHERE d.MaKhachHang = @u
          AND d.TrangThaiHienTai = N'Hoàn tất'
          AND p.MaSanPham = @ma
          AND NOT EXISTS (
              SELECT 1 FROM dbo.DANH_GIA dg
              WHERE dg.MaDonHang = d.MaDonHang AND dg.STTDong = c.STTDong
          )
        ORDER BY d.ThoiDiemDat DESC, d.MaDonHang DESC, c.STTDong ASC`, { ma, u });
    res.set('Cache-Control', 'private, no-store')
        .json({ DanhSach: items.map(x => ({ ...x, ThoiDiemDat: time(x.ThoiDiemDat) })) });
}));
router.post('/don-hang/:d/danh-gia', customer, route(async (req, res) => {
    const d = str(req.params.d, 20), seq = integer(req.body?.STTDong), stars = integer(req.body?.SoSao, 1, 5);
    const note = str(req.body?.NoiDung ?? null, 1000, true), ma = id('DG'), u = req.user.MaNguoiDung;
    const rec = await transaction(async tx => {
        const item = await row(tx, `SELECT d.TrangThaiHienTai FROM dbo.DON_HANG d
          JOIN dbo.CHI_TIET_DON_HANG c ON c.MaDonHang=d.MaDonHang AND c.STTDong=@seq WHERE d.MaDonHang=@d AND d.MaKhachHang=@u`, { d, seq, u });
        if (!item) fail(57005);
        if (item.TrangThaiHienTai !== 'Hoàn tất') fail(57007);
        await query(tx, `DECLARE @stamp datetime2(0)=${now};
          SELECT @stamp=CASE WHEN ThoiDiemThayDoi>=@stamp THEN DATEADD(SECOND,1,ThoiDiemThayDoi) ELSE @stamp END
          FROM dbo.LICH_SU_TRANG_THAI WHERE MaDonHang=@d AND TrangThaiSau=N'Hoàn tất';
          INSERT dbo.DANH_GIA(MaDanhGia,MaDonHang,STTDong,SoSao,NoiDung,ThoiDiemTao,TrangThai,MaKhachHang)
          VALUES(@ma,@d,@seq,@stars,@note,@stamp,N'Hiển thị',@u)`, { d, seq, stars, note, ma, u });
        return row(tx, `SELECT ${reviews} ${reviewFrom} WHERE MaDanhGia=@ma`, { ma });
    });
    res.status(201).json({ ...rec, ThoiDiemTao: time(rec.ThoiDiemTao) });
}));
router.get('/admin/danh-gia', admin, route(async (req, res) => {
    const st = req.query.TrangThai === undefined ? null : oneOf(req.query.TrangThai, ['Hiển thị','Bị ẩn']);
    const result = await list(null, paging(req.query), reviews, reviewFrom,
        '(@ma IS NULL OR MaSanPham=@ma) AND (@st IS NULL OR TrangThai=@st)',
        'ThoiDiemTao DESC,MaDanhGia DESC', { ma: optional(req.query, 'MaSanPham'), st });
    result.DanhSach = result.DanhSach.map(x => ({ ...x, ThoiDiemTao: time(x.ThoiDiemTao) }));
    res.json(result);
}));
router.patch('/admin/danh-gia/:ma', admin, route(async (req, res) => {
    const ma = str(req.params.ma, 20), st = oneOf(req.body?.TrangThai, ['Hiển thị','Bị ẩn']);
    const rec = await transaction(async tx => {
        if (!(await query(tx, 'UPDATE dbo.DANH_GIA SET TrangThai=@st WHERE MaDanhGia=@ma', { st, ma })).rowsAffected[0]) fail(57005);
        return row(tx, `SELECT ${reviews} ${reviewFrom} WHERE MaDanhGia=@ma`, { ma });
    });
    res.json({ ...rec, ThoiDiemTao: time(rec.ThoiDiemTao) });
}));
async function saveCategory(tx, b, ma, creating) {
    const st = { ma, name: str(b.TenDanhMuc,120), note: str(b.MoTa ?? null,500,true), parent: str(b.MaDanhMucCha,20,true) };
    if (st.parent?.toUpperCase() === ma.toUpperCase()) fail(57009);
    if (st.parent && await row(tx, `;WITH parents AS (
         SELECT MaDanhMuc,MaDanhMucCha FROM dbo.DANH_MUC WHERE MaDanhMuc=@parent UNION ALL
         SELECT c.MaDanhMuc,c.MaDanhMucCha FROM dbo.DANH_MUC c JOIN parents p ON c.MaDanhMuc=p.MaDanhMucCha
       ) SELECT MaDanhMuc FROM parents WHERE MaDanhMuc=@ma`, st)) fail(57009);
    return save(tx, creating, 'DANH_MUC', 'MaDanhMuc', { MaDanhMuc: ma, TenDanhMuc: st.name, MoTa: st.note, MaDanhMucCha: st.parent }, categories);
}
async function save(tx, creating, table, key, fields, select) {
    const keys = Object.keys(fields);
    const result = await query(tx, creating ? `INSERT dbo.${table}(${keys}) VALUES(${keys.map(k=>'@'+k)})`
        : `UPDATE dbo.${table} SET ${keys.filter(k=>k!==key).map(k=>k+'=@'+k)} WHERE ${key}=@${key}`, fields);
    if (!result.rowsAffected[0]) fail(57005);
    if (select) return row(tx, `SELECT ${select} FROM dbo.${table} WHERE ${key}=@key`, { key: fields[key] });
}
async function saveProduct(tx, b, ma, creating, photos) {
    const type = oneOf(b.LoaiSanPham, ['Đồ uống','Topping']);
    const past = creating ? null : await row(tx, `SELECT ${productFields} ${productFrom} WHERE s.MaSanPham=@ma`, { ma });
    if (!creating && !past) fail(57005);
    const changing = past && past.LoaiSanPham !== type;
    if (changing && await row(tx, 'SELECT TOP (1) MaPhienBan FROM dbo.PHIEN_BAN_SAN_PHAM WHERE MaSanPham=@ma', { ma })) fail(57009);
    await save(tx, creating, 'SAN_PHAM', 'MaSanPham', {
        MaSanPham: ma, TenSanPham: str(b.TenSanPham,120), MoTa: str(b.MoTa ?? null,500,true),
        MaDanhMuc: str(b.MaDanhMuc,20), TrangThaiKinhDoanh: oneOf(b.TrangThaiKinhDoanh,productStatuses)
    });
    if (changing) await query(tx, `DELETE dbo.${type === 'Topping' ? 'DO_UONG_PHA_CHE' : 'TOPPING'} WHERE MaSanPham=@ma`, { ma });
    if (type === 'Đồ uống') {
        await save(tx, creating || changing, 'DO_UONG_PHA_CHE', 'MaSanPham',
            { MaSanPham: ma, HinhThucPhucVu: str(b.HinhThucPhucVu,50), ThoiGianChuanBi: integer(b.ThoiGianChuanBi,0,32767) });
    } else if (creating || changing) await query(tx, 'INSERT dbo.TOPPING(MaSanPham) VALUES(@ma)', { ma });
    await query(tx, `DELETE dbo.HINH_ANH_SAN_PHAM WHERE MaSanPham=@ma;
        INSERT dbo.HINH_ANH_SAN_PHAM(MaSanPham,URLHinhAnh) SELECT @ma,value FROM OPENJSON(@json)`,
    { ma, json: JSON.stringify(photos) });
    return adminProduct(tx, await row(tx, `SELECT ${productFields} ${productFrom} WHERE s.MaSanPham=@ma`, { ma }));
}
for (const method of ['post','put']) {
    const creating = method === 'post';
    router[method](creating ? '/admin/san-pham' : '/admin/san-pham/:ma', admin, imageBody, route(async (req, res) => {
        const { product, uploads } = await parseProductInput(req);
        const photos = await productPhotoUrls(product.HinhAnh, uploads);
        const ma = creating ? id('SP') : str(req.params.ma, 20);
        const saved = await transaction(async tx => {
            const result = await saveProduct(tx, product, ma, creating, photos);
            await storeProductImages(uploads);
            return result;
        });
        res.status(creating ? 201 : 200).json(saved);
    }));
}
router.delete('/admin/danh-muc/:ma', admin, route(async (req, res) => {
    const ma = str(req.params.ma, 20);
    const confirmText = str(req.body?.XacNhan, 200);
    await transaction(async tx => {
        const cat = await row(tx, 'SELECT MaDanhMuc, TenDanhMuc FROM dbo.DANH_MUC WHERE MaDanhMuc=@ma AND DaXoa=0', { ma });
        if (!cat) fail(57005);
        const expected = `sudo dellete ${stripVietnamese(cat.TenDanhMuc)}`;
        if (confirmText.replace(/\s+/g, ' ').toLowerCase() !== expected) {
            fail(57000, `Sai lệnh xác nhận. Vui lòng nhập chính xác: ${expected}`);
        }
        const hasRefs = await row(tx, `SELECT TOP (1) 1 AS HasRef
            WHERE EXISTS (SELECT 1 FROM dbo.DANH_MUC WHERE MaDanhMucCha=@ma)
               OR EXISTS (SELECT 1 FROM dbo.SAN_PHAM WHERE MaDanhMuc=@ma)`, { ma });
        if (!hasRefs) {
            await query(tx, 'DELETE dbo.DANH_MUC WHERE MaDanhMuc=@ma', { ma });
            return;
        }
        await query(tx, `;WITH subtree AS (
                SELECT MaDanhMuc FROM dbo.DANH_MUC WHERE MaDanhMuc=@ma
                UNION ALL
                SELECT c.MaDanhMuc FROM dbo.DANH_MUC c JOIN subtree x ON c.MaDanhMucCha=x.MaDanhMuc
            )
            UPDATE dbo.DANH_MUC SET DaXoa=1 WHERE MaDanhMuc IN (SELECT MaDanhMuc FROM subtree);
            ;WITH subtree AS (
                SELECT MaDanhMuc FROM dbo.DANH_MUC WHERE MaDanhMuc=@ma
                UNION ALL
                SELECT c.MaDanhMuc FROM dbo.DANH_MUC c JOIN subtree x ON c.MaDanhMucCha=x.MaDanhMuc
            )
            UPDATE dbo.SAN_PHAM SET TrangThaiKinhDoanh=N'Ngừng kinh doanh'
            WHERE MaDanhMuc IN (SELECT MaDanhMuc FROM subtree);`, { ma });
    });
    res.status(204).end();
}));
router.delete('/admin/san-pham/:ma', admin, route(async (req, res) => {
    const ma = str(req.params.ma, 20);
    const result = await query(null, "UPDATE dbo.SAN_PHAM SET TrangThaiKinhDoanh=N'Ngừng kinh doanh' WHERE MaSanPham=@ma", { ma });
    if (!result.rowsAffected[0]) fail(57005);
    res.status(204).end();
}));
function localSqlTime(value) {
    const s = str(value, 40);
    if (!/^\d{4}-\d\d-\d\dT\d\d:\d\d:\d\d(?:\.\d{1,3})?(?:Z|[+-]\d\d:\d\d)$/.test(s)) fail(57000);
    day(s.slice(0,10));
    const d = new Date(s);
    if (!Number.isFinite(+d)) fail(57000);
    return new Date(+d + 25200000);
}
async function discountOut(tx, rec) {
    const items = await rows(tx, 'SELECT MaSanPham FROM dbo.AP_DUNG_MA_GIAM_GIA WHERE MaDinhDanh=@ma ORDER BY MaSanPham', { ma: rec.MaDinhDanh });
    return { ...rec, ThoiDiemBatDau: time(rec.ThoiDiemBatDau), ThoiDiemKetThuc: time(rec.ThoiDiemKetThuc),
        MaSanPhamApDung: items.map(x => x.MaSanPham) };
}
async function saveDiscount(tx, b, ma, creating) {
    const start = localSqlTime(b.ThoiDiemBatDau), end = localSqlTime(b.ThoiDiemKetThuc);
    if (start >= end) fail(57000);
    const prod = array(b.MaSanPhamApDung,100, v => str(v,20));
    if (!prod.length) fail(57000);
    const type = oneOf(b.LoaiGiam,['Số tiền','Phần trăm']);
    const value = b.GiaTriGiam, cap = b.MucGiamToiDa;
    if (typeof value !== 'number' || !Number.isFinite(value) || value <= 0 ||
        (type === 'Phần trăm' && (value > 100 || Math.abs(value * 100 - Math.round(value * 100)) > 1e-8)) ||
        (type === 'Số tiền' && (!Number.isSafeInteger(value) || cap !== null))) fail(57000);
    const result = await save(tx, creating, 'MA_GIAM_GIA', 'MaDinhDanh', {
        MaDinhDanh: ma, ChuoiMaSuDung: str(b.ChuoiMaSuDung,32), TenChuongTrinh: str(b.TenChuongTrinh,120),
        ThoiDiemBatDau: start, ThoiDiemKetThuc: end, TrangThai: oneOf(b.TrangThai,active), LoaiGiam: type,
        GiaTriGiam: value, MucGiamToiDa: type === 'Phần trăm' ? integer(cap,1,Number.MAX_SAFE_INTEGER) : null,
        GiaTriDonToiThieu: integer(b.GiaTriDonToiThieu,0,Number.MAX_SAFE_INTEGER), GioiHanLuotDung: integer(b.GioiHanLuotDung)
    }, discountFields);
    await query(tx, `DELETE dbo.AP_DUNG_MA_GIAM_GIA WHERE MaDinhDanh=@ma;
         INSERT dbo.AP_DUNG_MA_GIAM_GIA(MaDinhDanh,MaSanPham) SELECT @ma,value FROM OPENJSON(@json)`,
    { ma, json: JSON.stringify(prod) });
    return discountOut(tx, result);
}
async function shippingOut(tx, rec) {
    const phones = await rows(tx, 'SELECT SoDienThoai FROM dbo.SDT_DON_VI_GIAO_HANG WHERE MaDonVi=@ma ORDER BY SoDienThoai', { ma: rec.MaDonVi });
    return { ...rec, SoDienThoai: phones.map(x => x.SoDienThoai) };
}
const shippingFields = 'MaDonVi,TenDonVi,Email,TrangThai';
async function saveShipping(tx, b, ma, creating) {
    const phones = array(b.SoDienThoai,30, v => str(v,20));
    const result = await save(tx, creating, 'DON_VI_GIAO_HANG', 'MaDonVi',
        { MaDonVi: ma, TenDonVi: str(b.TenDonVi,120), Email: str(b.Email ?? null,254,true), TrangThai: oneOf(b.TrangThai,active) },
        shippingFields);
    await query(tx, `DELETE dbo.SDT_DON_VI_GIAO_HANG WHERE MaDonVi=@ma;
        INSERT dbo.SDT_DON_VI_GIAO_HANG(MaDonVi,SoDienThoai) SELECT @ma,value FROM OPENJSON(@json)`,
    { ma, json: JSON.stringify(phones) });
    return shippingOut(tx, result);
}
for (const r of [
    { path:'danh-muc', pre:'DM', write:saveCategory, fields:categories, from:'FROM dbo.DANH_MUC', by:'TenDanhMuc,MaDanhMuc', baseWhere:'DaXoa=0' },
    { path:'san-pham', fields:productFields, from:productFrom, by:'s.TenSanPham,s.MaSanPham', out:adminProduct,
        status: { column:'s.TrangThaiKinhDoanh', values:productStatuses } },
    { path:'ma-giam-gia', pre:'GG', write:saveDiscount, fields:discountFields, from:'FROM dbo.MA_GIAM_GIA', by:'TenChuongTrinh,MaDinhDanh', out:discountOut },
    { path:'don-vi-giao-hang', pre:'DV', write:saveShipping, fields:shippingFields, from:'FROM dbo.DON_VI_GIAO_HANG', by:'TenDonVi,MaDonVi', out:shippingOut,
        status: { column:'TrangThai', values:active } }
]) {
    const path = '/admin/' + r.path;
    router.get(path, admin, route(async (req,res) => {
        const st = r.status && req.query.TrangThai !== undefined ? oneOf(req.query.TrangThai,r.status.values) : null;
        const where = [r.baseWhere, r.status ? `(@st IS NULL OR ${r.status.column}=@st)` : null].filter(Boolean).join(' AND ') || '1=1';
        res.json(await transaction(async tx => {
            const result = await list(tx, paging(req.query), r.fields, r.from, where, r.by, { st });
            if (r.out) for (const [i, item] of result.DanhSach.entries()) result.DanhSach[i] = await r.out(tx, item);
            return result;
        }));
    }));
    if (!r.write) continue;
    for (const method of ['post','put']) router[method](path + (method === 'put' ? '/:ma' : ''), admin, route(async (req,res) => {
        const creating = method === 'post', ma = creating ? id(r.pre) : str(req.params.ma,20);
        res.status(creating ? 201 : 200).json(await transaction(tx => r.write(tx, req.body ?? {}, ma, creating)));
    }));
}
module.exports = router;
