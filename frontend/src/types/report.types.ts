export interface BestSellersParams {
  TuNgay?: string;
  DenNgay?: string;
  MaDanhMuc?: string;
  SoLuongToiThieu?: string;
}

export interface BestSellerItem {
  XepHang: number;
  MaSanPham: string;
  TenSanPham: string;
  TenDanhMuc: string;
  LoaiSanPham: string;
  SoDon: number;
  TongSoLuong: number;
  DoanhThu: number;
  DonGiaBinhQuan: number;
}

export interface RefundCheckResponse {
  SoTienConPhaiHoan: number;
  ThongBao?: string | null;
}
