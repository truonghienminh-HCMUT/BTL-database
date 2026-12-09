const { hashPassword } = require('../src/ban-hang/auth');
const { query, rows, transaction } = require('../src/ban-hang/common');
const db = require('../src/db');

const demoPassword = process.env.DEMO_SEED_PASSWORD || 'Demo123@';
const offers = [
    { id: 'GG_DEMO_01', code: 'BAYCHAO10', title: 'Ưu đãi chào bạn', rate: 10, cap: 20000, min: 40000 },
    { id: 'GG_DEMO_02', code: 'BAYCAFE12', title: 'Giờ cà phê', rate: 12, cap: 30000, min: 60000 },
    { id: 'GG_DEMO_03', code: 'BAYHEN15', title: 'Hẹn bạn tại Anh Bảy', rate: 15, cap: 40000, min: 80000 },
    { id: 'GG_DEMO_04', code: 'BAYDEAL20', title: 'Rủ bạn, thêm ưu đãi', rate: 20, cap: 60000, min: 100000 },
];

async function seed() {
    if (process.env.PAYMENT_DEMO !== 'true')
        throw new Error('Cần PAYMENT_DEMO=true cho database demo.');
    const accounts = await rows(null, `SELECT MaTaiKhoan FROM dbo.TAI_KHOAN
        WHERE MaNguoiDung IN (N'ND001',N'ND002',N'ND003',N'ND004',N'ND005',N'ND006',N'ND007',
            N'ND008',N'ND009',N'ND010',N'ND011',N'ND012',N'ND013')
          AND TenDangNhap=CONCAT(N'demo_',LOWER(MaNguoiDung))`);
    const passwords = new Map();
    for (const { MaTaiKhoan } of accounts) passwords.set(MaTaiKhoan, await hashPassword(demoPassword));
    await transaction(async tx => {
        for (const [ma, hash] of passwords) await query(tx, `UPDATE dbo.TAI_KHOAN SET MatKhauHash=@hash
            WHERE MaTaiKhoan=@ma AND TenDangNhap=CONCAT(N'demo_',LOWER(MaNguoiDung))`, { ma, hash });
        for (const offer of offers) await query(tx, `
            IF NOT EXISTS (SELECT 1 FROM dbo.MA_GIAM_GIA WITH (UPDLOCK,HOLDLOCK) WHERE MaDinhDanh=@id)
            BEGIN
                DECLARE @stamp datetime2(0)=DATEADD(HOUR,7,SYSUTCDATETIME());
                INSERT dbo.MA_GIAM_GIA(MaDinhDanh,ChuoiMaSuDung,TenChuongTrinh,ThoiDiemBatDau,ThoiDiemKetThuc,
                    TrangThai,LoaiGiam,GiaTriGiam,MucGiamToiDa,GiaTriDonToiThieu,GioiHanLuotDung)
                VALUES(@id,@code,@title,DATEADD(DAY,-1,@stamp),DATEADD(YEAR,1,@stamp),N'Hoạt động',N'Phần trăm',@rate,@cap,@min,100);
                INSERT dbo.AP_DUNG_MA_GIAM_GIA(MaDinhDanh,MaSanPham) SELECT @id,MaSanPham FROM dbo.SAN_PHAM;
            END;`, offer);
    });
    console.log(`Đã cập nhật mật khẩu cho ${passwords.size} tài khoản demo và chuẩn bị voucher mẫu.`);
}
seed().catch(error => { console.error(error.message); process.exitCode = 1; })
    .finally(async () => { try { await (await db.pool()).close(); } catch {} });
