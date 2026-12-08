class ApiError extends Error {
    constructor(status, code, message) {
        super(message);
        this.status = status;
        this.code = code;
    }
}

function xuLyLoi(error, req, res, next) {
    if (res.headersSent) return next(error);

    if (error instanceof ApiError) {
        return res.status(error.status).json({ maLoi: error.code, thongBao: error.message });
    }
    if (error instanceof URIError || error.type === 'entity.parse.failed') {
        return res.status(400).json({ maLoi: 55000, thongBao: 'Dữ liệu yêu cầu không đúng định dạng.' });
    }
    if (error.type === 'entity.too.large') {
        return res.status(413).json({ maLoi: 55000, thongBao: 'Dữ liệu yêu cầu quá lớn.' });
    }

    const code = error.number ?? error.originalError?.info?.number;
    if (code >= 50000 && code <= 59999) {
        return res.status(400).json({ maLoi: code, thongBao: error.message });
    }
    if ([547, 2601, 2627].includes(code)) {
        return res.status(409).json({ maLoi: code, thongBao: 'Dữ liệu vi phạm ràng buộc của CSDL.' });
    }

    console.error(error);
    return res.status(500).json({ maLoi: 0, thongBao: 'Lỗi máy chủ, thử lại sau.' });
}

function batDongBo(handler) {
    return (req, res, next) => handler(req, res).catch(next);
}

module.exports = { ApiError, batDongBo, xuLyLoi };
