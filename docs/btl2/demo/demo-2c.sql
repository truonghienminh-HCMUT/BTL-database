-- Đọc seed 1A. Năm 2026 có trong seed; năm hiện tại của SQL Server phải >= 2026.
SELECT v.MaKhachHang, 2026 AS Nam, v.MongDoi,
       dbo.fn_XepHangKhachHang(v.MaKhachHang,2026) AS ThucTe
FROM (VALUES (N'ND001',N'Vàng'),(N'ND002',N'Bạc'),(N'ND003',N'Đồng'),
             (N'ND004',N'Bạc'),(N'ND008',N'Chưa có đơn')) v(MaKhachHang,MongDoi);
SELECT dbo.fn_XepHangKhachHang(N'KHONG_TON_TAI',2026) AS ViDuLoi;
GO
