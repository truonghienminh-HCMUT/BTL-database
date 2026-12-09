const express = require('express');
const { scrypt, timingSafeEqual } = require('node:crypto');
const { promisify } = require('node:util');
const { fail, route, str, token, id, now, query, rows, row, transaction, paging, page, offset, oneOf } = require('./common');
const derive = promisify(scrypt);
const sessions = new Map();
const cookieName = 'btl2_session';
const lifetime = 8 * 60 * 60 * 1000;
const loginAttemptWindow = 15 * 60 * 1000;
const maxLoginAttempts = 10;
const cookie = () => ({ httpOnly: true, sameSite: 'lax', secure: process.env.COOKIE_SECURE === 'true', path: '/api' });
const accountBase = `FROM dbo.TAI_KHOAN a JOIN dbo.NGUOI_DUNG n ON n.MaNguoiDung=a.MaNguoiDung
 LEFT JOIN dbo.KHACH_HANG k ON k.MaNguoiDung=n.MaNguoiDung
 LEFT JOIN dbo.QUAN_TRI_VIEN q ON q.MaNguoiDung=n.MaNguoiDung`;
const accountFields = `a.MaTaiKhoan,a.TenDangNhap,a.TrangThai,n.MaNguoiDung,n.Ho,n.TenGoi,n.SoDienThoai,n.Email,
 CAST(CASE WHEN k.MaNguoiDung IS NULL THEN 0 ELSE 1 END AS bit) AS IsCustomer,q.TrangThaiQuyen`;
function roles(a) {
    return [a.IsCustomer && 'KhachHang', a.TrangThaiQuyen === 'Còn hiệu lực' && 'QuanTriVien'].filter(Boolean);
}
function profile(a) {
    const { MaNguoiDung, Ho, TenGoi, SoDienThoai, Email } = a;
    return { MaNguoiDung, Ho, TenGoi, SoDienThoai, Email, VaiTro: roles(a) };
}
function publicAccount(a) {
    const { MaTaiKhoan, TenDangNhap, MaNguoiDung, Ho, TenGoi, TrangThai } = a;
    return { MaTaiKhoan, TenDangNhap, MaNguoiDung, Ho, TenGoi, TrangThai, VaiTro: roles(a) };
}
async function account(tx, where, params) {
    return row(tx, `SELECT ${accountFields},a.MatKhauHash ${accountBase} WHERE ${where}`, params);
}
function password(value) {
    if (typeof value !== 'string' || !value) fail(57000, 'Vui lòng nhập mật khẩu.');
    const length = Buffer.byteLength(value);
    if (length < 8) fail(57000, 'Mật khẩu quá ngắn. Nếu dùng ký tự không dấu, hãy nhập ít nhất 8 ký tự.');
    if (length > 72) fail(57000, 'Mật khẩu vượt quá 72 byte UTF-8. Vui lòng nhập mật khẩu ngắn hơn.');
    return value;
}
async function hashPassword(value) {
    const salt = token();
    return `scrypt$${salt}$${(await derive(password(value), salt, 64)).toString('hex')}`;
}
async function matches(value, hash) {
    const [, salt = 'btl2-dummy-salt', key] = /^scrypt\$([\w-]+)\$([a-f0-9]{128})$/.exec(hash ?? '') ?? [];
    const calculated = await derive(value, salt, 64);
    return timingSafeEqual(calculated, key ? Buffer.from(key, 'hex') : Buffer.alloc(64)) && Boolean(key);
}
function sessionCookie(req) {
    const tab = req.get('X-Session-Tab') ?? (req.path === '/don-hang/su-kien' ? req.query.tab : undefined);
    if (tab === undefined) return cookieName;
    if (typeof tab !== 'string' || !/^[a-f0-9]{32}$/.test(tab)) fail(57000);
    return cookieName + '_' + tab;
}
function sessionKey(req) {
    const cookiePrefix = sessionCookie(req) + '=';
    const value = (req.headers.cookie ?? '').split(/;\s*/).find(item => item.startsWith(cookiePrefix))?.slice(cookiePrefix.length);
    return /^[\w-]{43}$/.test(value ?? '') ? value : undefined;
}
function getSession(req) {
    const key = sessionKey(req);
    const s = sessions.get(key);
    if (s && s.expiry <= Date.now()) { sessions.delete(key); return undefined; }
    return s;
}
function setSession(req, res, accountId = null) {
    if (sessions.size >= 10000) {
        for (const [key, s] of sessions) if (s.expiry <= Date.now()) sessions.delete(key);
        if (sessions.size >= 10000) fail(57010);
    }
    sessions.delete(sessionKey(req));
    const key = token();
    const s = { csrf: token(), expiry: Date.now() + lifetime, accountId };
    sessions.set(key, s);
    res.cookie(sessionCookie(req), key, { ...cookie(), maxAge: lifetime });
    return s;
}
const writes = new Set(['POST', 'PUT', 'PATCH', 'DELETE']);
const publicAuth = new Set(['/auth/dang-nhap', '/auth/dang-ky']);
function csrf(req, res, next) {
    if (!writes.has(req.method)) return next();
    const session = getSession(req);
    const supplied = req.get('X-CSRF-Token') ?? '';
    if (!session?.accountId && !publicAuth.has(req.path)) {
        return route(async () => fail(57003, 'Phiên đăng nhập không còn hiệu lực. Vui lòng đăng nhập để tiếp tục.'))(req, res, next);
    }
    if (!session || supplied.length !== 43 || !/^[\w-]+$/.test(supplied) ||
        !timingSafeEqual(Buffer.from(supplied), Buffer.from(session.csrf))) {
        return route(async () => fail(57015))(req, res, next);
    }
    next();
}
async function signedInAccount(req) {
    const s = getSession(req);
    if (!s?.accountId) return null;
    const a = await account(null, 'a.MaTaiKhoan=@id', { id: s.accountId });
    if (a?.TrangThai === 'Hoạt động') return a;
    sessions.delete(sessionKey(req));
    return null;
}
function guard(role) {
    return (req, res, next) => route(async () => {
        const a = await signedInAccount(req);
        if (!a) fail(57003);
        if (role && !roles(a).includes(role)) fail(57004);
        req.user = profile(a);
        req.accountId = a.MaTaiKhoan;
        next();
    })(req, res, next);
}
function pick(body, fields, partial = false) {
    const result = {};
    for (const [name, max] of Object.entries(fields)) {
        if (body[name] === undefined && partial) continue;
        if (name === 'Email' && (body[name] == null || body[name] === '')) {
            result[name] = null;
            continue;
        }
        result[name] = fieldText(body[name], fieldLabels[name], max);
        if (name === 'Email' && !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(result[name])) {
            fail(57000, 'Địa chỉ email không đúng định dạng.');
        }
    }
    if (!Object.keys(result).length) fail(57000, 'Vui lòng cung cấp thông tin cần cập nhật.');
    return result;
}
function fieldText(value, label, max) {
    const text = typeof value === 'string' ? value.trim() : '';
    if (!text) fail(57000, `Vui lòng nhập ${label}.`);
    if (text.length > max) fail(57000, `Trường ${label} không được vượt quá ${max} ký tự.`);
    return text;
}
const fieldLabels = {
    Ho: 'họ', TenGoi: 'tên', SoDienThoai: 'số điện thoại', Email: 'email',
    NhanDiaChi: 'tên địa chỉ', TenNguoiNhan: 'tên người nhận', SDTNhanHang: 'số điện thoại nhận hàng',
    SoNhaViTri: 'số nhà hoặc vị trí', Duong: 'tên đường', PhuongXa: 'phường/xã', TinhThanhPho: 'tỉnh/thành phố'
};
const personal = { Ho: 60, TenGoi: 60, SoDienThoai: 20, Email: 254 };
const address = { NhanDiaChi: 50, TenNguoiNhan: 120, SDTNhanHang: 20, SoNhaViTri: 120, Duong: 120, PhuongXa: 100, TinhThanhPho: 100 };
const addressFields = ['MaDiaChi', ...Object.keys(address)].join(',');
const router = express.Router();

router.get('/auth/csrf', route(async (req, res) => {
    res.set('Cache-Control', 'no-store').json({ CsrfToken: (getSession(req) ?? setSession(req, res)).csrf });
}));
router.post('/auth/dang-ky', route(async (req, res) => {
    const b = req.body ?? {};
    const name = fieldText(b.TenDangNhap, 'tên đăng nhập', 64);
    const hash = await hashPassword(b.MatKhau);
    const values = pick(b, personal);
    const u = id('ND'), a = id('TK');
    await transaction(async tx => {
        const existing = await row(tx, 'SELECT MaTaiKhoan FROM dbo.TAI_KHOAN WITH (UPDLOCK,HOLDLOCK) WHERE TenDangNhap=@name', { name });
        if (existing) fail(57008, 'Tên đăng nhập này đã được sử dụng. Vui lòng chọn tên khác.');
        await query(tx, `
            INSERT dbo.NGUOI_DUNG(MaNguoiDung,Ho,TenGoi,SoDienThoai,Email) VALUES(@u,@Ho,@TenGoi,@SoDienThoai,@Email);
            INSERT dbo.TAI_KHOAN(MaTaiKhoan,TenDangNhap,MatKhauHash,ThoiDiemTao,TrangThai,MaNguoiDung)
            VALUES(@a,@name,@hash,${now},N'Hoạt động',@u);
            INSERT dbo.KHACH_HANG(MaNguoiDung,NgayBatDau) VALUES(@u,CONVERT(date,${now}));
        `, { ...values, u, a, name, hash });
    });
    res.status(201).json({ MaNguoiDung: u });
}));
router.post('/auth/dang-nhap', route(async (req, res) => {
    const s = getSession(req);
    if (!s) fail(57015);
    const name = fieldText(req.body?.TenDangNhap, 'tên đăng nhập', 64);
    const suppliedPassword = req.body?.MatKhau;
    if (typeof suppliedPassword !== 'string' || !suppliedPassword) fail(57000, 'Vui lòng nhập mật khẩu.');
    const stamp = Date.now();
    if (!s.attemptsUntil || s.attemptsUntil <= stamp) {
        s.attemptsUntil = stamp + loginAttemptWindow;
        s.attempts = 0;
    }
    if (s.attempts >= maxLoginAttempts) {
        const seconds = Math.ceil((s.attemptsUntil - stamp) / 1000);
        res.set('Retry-After', String(seconds));
        fail(57016, `Bạn đã thử đăng nhập quá nhiều lần. Vui lòng thử lại sau ${Math.ceil(seconds / 60)} phút.`);
    }
    s.attempts++;
    const length = Buffer.byteLength(suppliedPassword);
    if (length < 8 || length > 72) fail(57013);
    const a = await account(null, 'a.TenDangNhap=@name', { name });
    if (!(await matches(suppliedPassword, a?.MatKhauHash))) fail(57013);
    if (a.TrangThai !== 'Hoạt động') fail(57014);
    res.json({ NguoiDung: profile(a), CsrfToken: setSession(req, res, a.MaTaiKhoan).csrf });
}));
router.post('/auth/dang-xuat', guard(), route(async (req, res) => {
    sessions.delete(sessionKey(req));
    res.clearCookie(sessionCookie(req), cookie()).status(204).end();
}));
router.get('/me', guard(), (req, res) => res.json(req.user));
router.patch('/me', guard('KhachHang'), route(async (req, res) => {
    const values = pick(req.body ?? {}, personal, true);
    const u = req.user.MaNguoiDung;
    await query(null, `UPDATE dbo.NGUOI_DUNG SET ${Object.keys(values).map(k => k + '=@' + k).join(',')} WHERE MaNguoiDung=@u`, { ...values, u });
    res.json(profile(await account(null, 'n.MaNguoiDung=@u', { u })));
}));
router.use('/dia-chi', guard('KhachHang'));
router.get('/dia-chi', route(async (req, res) => res.json(await rows(null,
    `SELECT ${addressFields} FROM dbo.DIA_CHI_NHAN_HANG WHERE MaKhachHang=@u ORDER BY NhanDiaChi,MaDiaChi`,
    { u: req.user.MaNguoiDung }))));
for (const method of ['post', 'put']) {
    router[method](method === 'post' ? '/dia-chi' : '/dia-chi/:ma', route(async (req, res) => {
        const creating = method === 'post';
        const values = pick(req.body ?? {}, address);
        const keys = Object.keys(address);
        const ma = creating ? id('DC') : str(req.params.ma, 20);
        const output = 'OUTPUT ' + addressFields.split(',').map(k => 'inserted.' + k).join(',');
        const rec = await row(null, creating
            ? `INSERT dbo.DIA_CHI_NHAN_HANG(MaDiaChi,MaKhachHang,${keys}) ${output} VALUES(@ma,@u,${keys.map(k => '@' + k)})`
            : `UPDATE dbo.DIA_CHI_NHAN_HANG SET ${keys.map(k => k + '=@' + k)} ${output} WHERE MaDiaChi=@ma AND MaKhachHang=@u`,
        { ...values, ma, u: req.user.MaNguoiDung });
        if (!rec) fail(57005);
        res.status(creating ? 201 : 200).json(rec);
    }));
}
router.delete('/dia-chi/:ma', route(async (req, res) => {
    const result = await query(null, 'DELETE dbo.DIA_CHI_NHAN_HANG WHERE MaDiaChi=@ma AND MaKhachHang=@u',
        { ma: str(req.params.ma, 20), u: req.user.MaNguoiDung });
    if (!result.rowsAffected[0]) fail(57005);
    res.status(204).end();
}));
router.get('/admin/tai-khoan', guard('QuanTriVien'), route(async (req, res) => {
    const p = paging(req.query);
    const keyword = req.query.TuKhoa === undefined ? '' : str(req.query.TuKhoa, 120);
    const status = req.query.TrangThai === undefined ? null : oneOf(req.query.TrangThai, ['Hoạt động', 'Bị khóa']);
    const filter = `${accountBase} WHERE (@st IS NULL OR a.TrangThai=@st)
        AND (CHARINDEX(@kw,a.TenDangNhap)>0 OR CHARINDEX(@kw,CONCAT(n.Ho,N' ',n.TenGoi))>0)`;
    const result = page(await query(null, `SELECT COUNT(*) Total ${filter};
        SELECT ${accountFields} ${filter} ORDER BY a.TenDangNhap,a.MaTaiKhoan ${offset}`, { ...p, kw: keyword, st: status }), p);
    result.DanhSach = result.DanhSach.map(publicAccount);
    res.json(result);
}));
router.patch('/admin/tai-khoan/:ma/trang-thai', guard('QuanTriVien'), route(async (req, res) => {
    const ma = str(req.params.ma, 20), st = oneOf(req.body?.TrangThai, ['Hoạt động', 'Bị khóa']);
    if (ma.toUpperCase() === req.accountId.toUpperCase() && st === 'Bị khóa') fail(57007, 'Bạn không thể khóa tài khoản đang đăng nhập.');
    const result = await transaction(async tx => {
        if (!(await query(tx, 'UPDATE dbo.TAI_KHOAN SET TrangThai=@st WHERE MaTaiKhoan=@ma', { ma, st })).rowsAffected[0]) fail(57005);
        return account(tx, 'a.MaTaiKhoan=@ma', { ma });
    });
    if (st === 'Bị khóa') for (const [key, s] of sessions) if (s.accountId === result.MaTaiKhoan) sessions.delete(key);
    res.json(publicAccount(result));
}));
module.exports = { router, guard, csrf, hashPassword, getSession, signedInAccount };
