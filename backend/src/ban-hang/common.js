const crypto = require('node:crypto');
const sql = require('mssql');
const db = require('../db');
const { ApiError, batDongBo } = require('../loi');

const messages = {
    57000: 'Dữ liệu yêu cầu không hợp lệ.',
    57001: 'Mã giảm giá không hợp lệ hoặc đã hết lượt.',
    57002: 'Topping kèm phải đúng loại và đúng tỷ lệ.',
    57003: 'Vui lòng đăng nhập để tiếp tục.',
    57004: 'Bạn không có quyền thực hiện thao tác này.',
    57005: 'Không tìm thấy dữ liệu.',
    57006: 'Giỏ hoặc báo giá đã thay đổi. Vui lòng tính lại.',
    57007: 'Thao tác không phù hợp với trạng thái hiện tại.',
    57008: 'Dữ liệu đã tồn tại.',
    57009: 'Dữ liệu đang được tham chiếu hoặc không thể thay đổi.',
    57010: 'Dịch vụ chưa sẵn sàng.',
    57011: 'Demo chỉ giao tại TP. Hồ Chí Minh.',
    57012: 'Đơn không có tiền món cần ứng. Vui lòng chọn Trực tuyến.',
    57013: 'Tên đăng nhập hoặc mật khẩu không đúng.',
    57014: 'Tài khoản đã bị khóa.',
    57015: 'Phiên xác thực biểu mẫu không hợp lệ. Vui lòng thử lại.',
    57016: 'Bạn đã thử đăng nhập quá nhiều lần.'
};
const statuses = [400, 400, 400, 401, 403, 404, 409, 409, 409, 409, 503, 400, 400, 401, 403, 403, 429];
function fail(code, message = messages[code]) { throw new ApiError(statuses[code - 57000], code, message); }
function route(handler) {
    return batDongBo(async (req, res) => {
        try { await handler(req, res); }
        catch (error) {
            const n = error.number;
            if (n === 2601 || n === 2627) fail(57008);
            if (n === 51608) fail(57001);
            if (n === 51609) fail(57007);
            if (n === 547) fail(57009);
            if (n >= 53001 && n <= 53005) fail(57002);
            throw error;
        }
    });
}
function str(value, max, nullable = false) {
    if (value === null && nullable) return null;
    if (typeof value !== 'string' || !value.trim() || value.trim().length > max) fail(57000);
    return value.trim();
}
function integer(value, min = 1, max = 2147483647) {
    if (typeof value === 'string' && /^\d+$/.test(value)) value = Number(value);
    if (!Number.isSafeInteger(value) || value < min || value > max) fail(57000);
    return value;
}
function oneOf(value, options) {
    if (!options.includes(value)) fail(57000);
    return value;
}
function token() { return crypto.randomBytes(32).toString('base64url'); }
function id(prefix) { return prefix + crypto.randomBytes(8).toString('hex').toUpperCase(); }
function time(date) { return date?.toISOString().replace(/\.\d{3}Z$/, '+07:00') ?? null; }
const now = 'DATEADD(HOUR, 7, SYSUTCDATETIME())';
function day(value) {
    if (typeof value !== 'string' || !/^\d{4}-\d{2}-\d{2}$/.test(value)) fail(57000);
    const date = new Date(value + 'T00:00:00Z');
    if (!Number.isFinite(+date) || date.toISOString().slice(0, 10) !== value || value === '9999-12-31') fail(57000);
    return date;
}
function range(query, required = false) {
    const from = required || query.TuNgay !== undefined ? day(query.TuNgay) : null;
    const to = required || query.DenNgay !== undefined ? day(query.DenNgay) : null;
    if (from && to && from > to) fail(57000);
    if (to) to.setUTCDate(to.getUTCDate() + 1);
    return { from, to };
}
function paging(query) {
    const Trang = integer(query.Trang ?? 1);
    const KichThuoc = integer(query.KichThuoc ?? 20, 1, 100);
    return { Trang, KichThuoc, skip: (Trang - 1) * KichThuoc };
}
function page(result, p) {
    return { DanhSach: result.recordsets[1], Trang: p.Trang, KichThuoc: p.KichThuoc,
        TongSo: Number(result.recordsets[0][0].Total) };
}
const offset = 'OFFSET @skip ROWS FETCH NEXT @KichThuoc ROWS ONLY';
async function query(tx, statement, params = {}) {
    const request = tx ? new sql.Request(tx) : await db.request();
    for (const [name, value] of Object.entries(params)) {
        if (typeof value === 'number' && Number.isInteger(value) && Math.abs(value) > 2147483647)
            request.input(name, sql.Decimal(19, 0), value);
        else if (value instanceof Date) request.input(name, sql.DateTime2, value);
        else request.input(name, value);
    }
    return request.query(statement);
}
async function rows(tx, statement, params) { return (await query(tx, statement, params)).recordset; }
async function row(tx, statement, params) { return (await rows(tx, statement, params))[0]; }
async function transaction(work) {
    for (let attempt = 0; ; attempt++) {
        const tx = new sql.Transaction(await db.pool());
        await tx.begin(sql.ISOLATION_LEVEL.SERIALIZABLE);
        try {
            const result = await work(tx);
            await tx.commit();
            return result;
        } catch (error) {
            await tx.rollback().catch(() => {});
            if (error.number !== 1205 || attempt >= 2) throw error;
        }
    }
}
module.exports = { fail, route, str, integer, oneOf, token, id, time, now, day, range, paging, page, offset,
    query, rows, row, transaction };
