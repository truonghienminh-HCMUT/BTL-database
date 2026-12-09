const { getSession, signedInAccount } = require('./auth');
const clients = new Set();

function subscribe(req, res) {
    res.setHeader('Content-Type', 'text/event-stream; charset=utf-8');
    res.setHeader('Cache-Control', 'no-cache, no-transform');
    res.setHeader('Connection', 'keep-alive');
    res.setHeader('X-Accel-Buffering', 'no');
    res.flushHeaders?.();
    res.write(': connected\n\n');

    const session = getSession(req);
    const client = {
        res,
        userId: req.user.MaNguoiDung,
        isAdmin: req.user.VaiTro.includes('QuanTriVien'),
        active: () => getSession(req) === session && Boolean(session),
        close
    };
    clients.add(client);

    const ping = setInterval(async () => {
        try {
            const account = await signedInAccount(req);
            if (!client.active() || !account ||
                (client.isAdmin && account.TrangThaiQuyen !== 'Còn hiệu lực') ||
                (!client.isAdmin && !account.IsCustomer)) return close();
            if (!res.write(': ping\n\n')) close();
        } catch {
            close();
        }
    }, 25000);
    ping.unref?.();

    function cleanup() {
        clearInterval(ping);
        clients.delete(client);
    }

    function close() {
        cleanup();
        res.end();
    }
    res.on('close', cleanup);
    res.on('error', cleanup);
}

function emitOrderEvent({ MaDonHang, MaKhachHang = null, Loai = 'CapNhat' }) {
    if (!clients.size) return;
    const payload = `event: order\ndata: ${JSON.stringify({
        MaDonHang,
        Loai,
        ThoiDiem: new Date().toISOString()
    })}\n\n`;

    for (const client of clients) {
        if (!client.active()) {
            client.close();
            continue;
        }
        if (!client.isAdmin && (!MaKhachHang || client.userId !== MaKhachHang)) continue;
        try {
            if (!client.res.write(payload)) client.close();
        } catch {
            client.close();
        }
    }
}

module.exports = { subscribe, emitOrderEvent };
