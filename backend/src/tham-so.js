const { ApiError } = require('./loi');

function khongHopLe(message) {
    return new ApiError(400, 55000, message);
}

function chuoi(value, name, maxLength = Infinity) {
    if (value == null) return null;
    if (typeof value !== 'string') throw khongHopLe(`${name} phải là chuỗi.`);

    const text = value.trim();
    if (text.length > maxLength) throw khongHopLe(`${name} không được vượt quá ${maxLength} ký tự.`);
    return text || null;
}

function soNguyen(value, name, max = Number.MAX_SAFE_INTEGER, min = -max) {
    if (value == null || (typeof value === 'string' && !value.trim())) return null;
    const number = typeof value === 'string' && /^[+-]?\d+$/.test(value.trim()) ? Number(value) : value;
    if (!Number.isSafeInteger(number) || number < min || number > max) {
        throw khongHopLe(`${name} phải là số nguyên trong khoảng ${min} đến ${max}.`);
    }
    return number;
}

function quyCach(value, name) {
    if (value == null || (typeof value === 'string' && !value.trim())) return null;
    if (typeof value !== 'number' || !Number.isFinite(value)
        || Math.abs(value) > 9999999.99 || Number(value.toFixed(2)) !== value) {
        throw khongHopLe(`${name} phải là số có tối đa 7 chữ số phần nguyên và 2 chữ số thập phân.`);
    }
    return value;
}

function ngay(value, name) {
    const text = chuoi(value, name);
    if (text === null) return null;
    const date = new Date(`${text}T00:00:00Z`);
    if (!/^\d{4}-\d{2}-\d{2}$/.test(text) || text.startsWith('0000-')
        || Number.isNaN(date.getTime()) || date.toISOString().slice(0, 10) !== text) {
        throw khongHopLe(`${name} phải là ngày hợp lệ theo định dạng YYYY-MM-DD.`);
    }
    return date;
}

function soNguyenTuSql(value) {
    if (value == null || !Number.isSafeInteger(Number(value))) {
        throw new RangeError('Kết quả SQL vượt giới hạn số nguyên có thể biểu diễn chính xác trong JSON của API.');
    }
    return Number(value);
}

module.exports = { chuoi, soNguyen, quyCach, ngay, soNguyenTuSql, khongHopLe };
