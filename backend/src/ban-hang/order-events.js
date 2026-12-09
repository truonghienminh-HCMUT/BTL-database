const clients = new Set();

function subscribe(req, res) {
    res.setHeader('Content-Type', 'text/event-stream; charset=utf-8');
    res.setHeader('Cache-Control', 'no-cache, no-transform');
    res.setHeader('Connection', 'keep-alive');
    res.setHeader('X-Accel-Buffering', 'no');
    res.flushHeaders?.();
    res.write(': connected\n\n');

    const client = {
        res,
        userId: req.user.MaNguoiDung,
        isAdmin: Array.isArray(req.user.VaiTro) && req.user.VaiTro.includes('QuanTriVien')
    };
    clients.add(client);

    const ping = setInterval(() => {
        try {
            res.write(': ping\n\n');
        } catch {
            cleanup();
        }
    }, 25000);
    ping.unref?.();

    function cleanup() {
        clearInterval(ping);
        clients.delete(client);
    }

    req.on('close', cleanup);
    req.on('error', cleanup);
}

function emitOrderEvent({ MaDonHang, MaKhachHang = null, Loai = 'CapNhat' }) {
    if (!clients.size) return;
    const payload = `event: order\ndata: ${JSON.stringify({
        MaDonHang,
        Loai,
        ThoiDiem: new Date().toISOString()
    })}\n\n`;

    for (const client of clients) {
        if (!client.isAdmin && (!MaKhachHang || client.userId !== MaKhachHang)) continue;
        try {
            client.res.write(payload);
        } catch {
            clients.delete(client);
        }
    }
}

module.exports = { subscribe, emitOrderEvent };
