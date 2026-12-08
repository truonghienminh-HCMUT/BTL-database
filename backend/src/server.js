const express = require('express');
const { ApiError, xuLyLoi } = require('./loi');
const traCuu = require('./routes/tra-cuu');
const phienBan = require('./routes/phien-ban');
const baoCao = require('./routes/bao-cao');

const app = express();
app.disable('x-powered-by');
app.set('query parser', 'simple');
app.use(express.json());

app.use('/api', traCuu);
app.use('/api/phien-ban', phienBan);
app.use('/api', baoCao);
app.use((req, res, next) => next(new ApiError(404, 0, 'Không tìm thấy API.')));
app.use(xuLyLoi);

if (require.main === module) {
    const port = Number(process.env.PORT || 3001);
    app.listen(port, 'localhost', () => console.log(`BE BTL2 đang chạy tại http://localhost:${port}`));
}

module.exports = app;
