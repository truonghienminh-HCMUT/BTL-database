export type VaiTro = 'KhachHang' | 'QuanTriVien';

export type TrangThaiTaiKhoan = 'Hoạt động' | 'Bị khóa';

export interface HoSo {
  MaNguoiDung: string;
  Ho: string;
  TenGoi: string;
  SoDienThoai: string;
  Email: string | null;
  VaiTro: VaiTro[];
}

export interface DangNhapPayload {
  TenDangNhap: string;
  MatKhau: string;
}

export interface DangKyPayload {
  TenDangNhap: string;
  MatKhau: string;
  Ho: string;
  TenGoi: string;
  SoDienThoai: string;
  Email?: string | null;
}

export interface PhienResponse {
  NguoiDung: HoSo;
  CsrfToken: string;
}

export interface SuaHoSoPayload {
  Ho?: string;
  TenGoi?: string;
  SoDienThoai?: string;
  Email?: string | null;
}

export interface DiaChiPayload {
  NhanDiaChi: string;
  TenNguoiNhan: string;
  SDTNhanHang: string;
  SoNhaViTri: string;
  Duong: string;
  PhuongXa: string;
  TinhThanhPho: string;
}

export interface DiaChi extends DiaChiPayload {
  MaDiaChi: string;
}

export interface TaiKhoanQuanTri {
  MaTaiKhoan: string;
  TenDangNhap: string;
  MaNguoiDung: string;
  Ho: string;
  TenGoi: string;
  VaiTro: VaiTro[];
  TrangThai: TrangThaiTaiKhoan;
}
