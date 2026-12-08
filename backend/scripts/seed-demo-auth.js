const { hashPassword } = require('../src/ban-hang/auth');
const { query, rows, transaction } = require('../src/ban-hang/common');
const db = require('../src/db');

async function seed() {
    if (process.env.PAYMENT_DEMO !== 'true' || !process.env.DEMO_SEED_PASSWORD)
        throw new Error('Cần PAYMENT_DEMO=true và DEMO_SEED_PASSWORD cho database demo.');
    const count = await transaction(async tx => {
        const accounts = await rows(tx, `SELECT MaTaiKhoan FROM dbo.TAI_KHOAN WITH (UPDLOCK,HOLDLOCK)
          WHERE MatKhauHash=CONCAT(N'DEMO-ONLY-',MaNguoiDung) AND TenDangNhap=CONCAT(N'demo_',LOWER(MaNguoiDung))`);
        for (const entry of accounts) await query(tx, 'UPDATE dbo.TAI_KHOAN SET MatKhauHash=@hash WHERE MaTaiKhoan=@ma',
            { ma: entry.MaTaiKhoan, hash: await hashPassword(process.env.DEMO_SEED_PASSWORD) });
        return accounts.length;
    });
    console.log(`Đã cài mật khẩu cho ${count} tài khoản demo còn dùng dữ liệu đánh dấu.`);
}
seed().catch(error => { console.error(error.message); process.exitCode = 1; })
    .finally(async () => { try { await (await db.pool()).close(); } catch {} });
