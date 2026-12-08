const express = require('express');
const { ApiError, xuLyLoi } = require('./loi');
const traCuu = require('./routes/tra-cuu');
const phienBan = require('./routes/phien-ban');
const baoCao = require('./routes/bao-cao');

const banHang = require('./ban-hang');
const { guard, csrf } = require('./ban-hang/auth');

function createApp({ legacyPublic = process.env.LEGACY_PUBLIC_API === 'true' && process.env.NODE_ENV !== 'production' } = {}) {
    const app = express();
    app.disable('x-powered-by');
    app.set('query parser', 'simple');
    app.use(express.json());
    app.use('/api/ban-hang', banHang);
    if (!legacyPublic) app.use(['/api/san-pham','/api/khach-hang','/api/phien-ban','/api/thong-ke','/api/don-hang'], guard('QuanTriVien'), csrf);
    app.use('/api', traCuu);
    app.use('/api/phien-ban', phienBan);
    app.use('/api', baoCao);
    app.use((req, res, next) => next(new ApiError(404, 0, 'Không tìm thấy API.')));
    app.use(xuLyLoi);
    return app;
}

const app = createApp();

if (require.main === module) {
    const port = Number(process.env.PORT || 3001);
    app.listen(port, 'localhost', () => console.log(`BE BTL2 đang chạy tại http://localhost:${port}`));
}

module.exports = app;
module.exports.createApp = createApp;
