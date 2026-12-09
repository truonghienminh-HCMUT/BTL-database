export type TrangThaiBan = 'Đang bán' | 'Tạm hết' | 'Không khả dụng';

export type LoaiSanPhamBanHang = 'Đồ uống' | 'Topping';

export interface DanhMucBanHang {
  MaDanhMuc: string;
  TenDanhMuc: string;
  MaDanhMucCha: string | null;
  MoTa: string | null;
}

export interface PhienBanMua {
  MaPhienBan: string;
  TenPhienBan: string;
  GiaBanHienTai: number;
  TrangThaiKhaDung: TrangThaiBan;
  DungTichMl: number | null;
  KhoiLuongG: number | null;
}

export interface Mon {
  MaSanPham: string;
  TenSanPham: string;
  MoTa: string | null;
  MaDanhMuc: string;
  LoaiSanPham: LoaiSanPhamBanHang;
  HinhAnh: string[];
  PhienBan: PhienBanMua[];
}

export interface DanhGiaCongKhai {
  MaDanhGia: string;
  SoSao: number;
  NoiDung: string | null;
  ThoiDiemTao: string;
  DonHangCuaBan: string | null;
}

export interface DanhGiaQuanTri extends Omit<DanhGiaCongKhai, 'DonHangCuaBan'> {
  MaDonHang: string;
  STTDong: number;
  MaSanPham: string;
  TrangThai: 'Hiển thị' | 'Bị ẩn';
}

export interface DonCoTheDanhGia {
  MaDonHang: string;
  ThoiDiemDat: string;
  STTDong: number;
  SoLuong: number;
  TenPhienBan: string;
}
