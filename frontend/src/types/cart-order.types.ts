export type PhuongThucTT = 'COD' | 'Trực tuyến';

export type TrangThaiDon =
  | 'Chờ xác nhận'
  | 'Đã xác nhận'
  | 'Đang chuẩn bị'
  | 'Đang giao'
  | 'Hoàn tất'
  | 'Đã hủy';

export interface ToppingNhap {
  MaPhienBan: string;
  SoLuong: number;
}

export interface DongGioNhap {
  MaGioHang?: string;
  MaPhienBan: string;
  SoLuong: number;
  GhiChuTuyChinh?: string | null;
  Topping?: ToppingNhap[];
}

export interface SuaDongGio {
  MaGioHang: string;
  SoLuong?: number;
  GhiChuTuyChinh?: string | null;
  Topping?: ToppingNhap[];
}

export interface DongHang {
  STTDong: number;
  STTDongMuaKem: number | null;
  MaPhienBan: string;
  TenSanPham: string;
  TenPhienBan: string;
  SoLuong: number;
  GhiChuTuyChinh: string | null;
}

export interface DongGio extends DongHang {
  GiaBanHienTai: number;
  ThanhTien: number;
  CoTheDat: boolean;
}

export interface GioHang {
  MaGioHang: string | null;
  DanhSach: DongGio[];
  TongTienHang: number;
}

export interface TienDon {
  TongTienHang: number;
  SoTienGiamGia: number;
  TienMonSauGiam: number;
  PhiGiaoHang: number;
  TongTienPhaiTra: number;
}

export interface TinhTruocPayload {
  MaGioHang: string;
  MaDiaChi: string;
  PhuongThucTT: PhuongThucTT;
  ChuoiMaSuDung?: string | null;
}

export interface BaoGia extends TienDon {
  MaXacNhanGia: string;
  HetHanLuc: string;
  DanhSach: DongGio[];
}

export interface TaoDonPayload {
  MaGioHang: string;
  MaXacNhanGia: string;
  GhiChuChung?: string | null;
}

export interface DonTomTat extends TienDon {
  MaDonHang: string;
  ThoiDiemDat: string;
  TrangThaiHienTai: TrangThaiDon;
  PhuongThucTT: PhuongThucTT | 'Tiền mặt';
  HinhThucNhan: 'Giao hàng' | 'Tại quán';
  YeuCauHoanTienLuc?: string | null;
  TuChoiHoanTienLuc?: string | null;
  LyDoYeuCauHoanTien?: string | null;
  TrangThaiHoanTien?: 'Đang chờ' | 'Thành công' | 'Thất bại' | null;
}

export interface BuocDon {
  STTTrongDon: number;
  TrangThaiTruoc: TrangThaiDon | null;
  TrangThaiSau: TrangThaiDon;
  ThoiDiemThayDoi: string;
  GhiChu: string | null;
}

export type HanhDongKhach =
  | 'HuyDon'
  | 'BatDauThanhToan'
  | 'ThuLaiThanhToan'
  | 'YeuCauHoanTien';

export type HanhDongQTV =
  | 'XacNhanDon'
  | 'HuyDon'
  | 'BatDauChuanBi'
  | 'PhanCongGiao'
  | 'GhiUngCOD'
  | 'BanGiao'
  | 'HoanTat'
  | 'GiaoThatBai'
  | 'TaoHoanTien'
  | 'TuChoiHoanTien';

export type HanhDongDon = HanhDongKhach | HanhDongQTV;

export interface DongChiTietDon extends DongHang {
  DonGiaLucDat: number;
  ThanhTien: number;
  MaDanhGia?: string | null;
  SoSaoDanhGia?: number | null;
  NoiDungDanhGia?: string | null;
}

export interface ChiTietDon extends DonTomTat {
  MaGioHang: string;
  GhiChuChung: string | null;
  LyDoHuy: string | null;
  MaGiamGia: string | null;
  MaDonVi: string | null;
  MaVanDon: string | null;
  TenNguoiNhan: string | null;
  SDTNguoiNhan: string | null;
  SoNhaViTriNhan: string | null;
  DuongNhan: string | null;
  PhuongXaNhan: string | null;
  TinhThanhPhoNhan: string | null;
  ViTriTaiQuan: string | null;
  ChiTiet: DongChiTietDon[];
  LichSu: BuocDon[];
  HanhDongChoPhep: HanhDongDon[];
}

export interface ChiTietDonQuanTri extends ChiTietDon {
  TienUngCOD: number | null;
}

export interface GiaoDich {
  MaGiaoDich: string;
  MaDonHang: string;
  MaGiaoDichGoc: string | null;
  LoaiGiaoDich: 'Thu tiền' | 'Hoàn tiền';
  PhuongThuc: DonTomTat['PhuongThucTT'];
  SoTien: number;
  TrangThai: 'Đang chờ' | 'Thành công' | 'Thất bại';
  ThoiDiemKhoiTao: string;
  ThoiDiemHoanTat: string | null;
  CoTheXacNhanKetQuaDemo: boolean;
}

export interface ThanhToanKhachResponse {
  ThuTien: GiaoDich | null;
  HoanTien: GiaoDich | null;
}

export interface ChuyenTrangThaiPayload {
  TrangThaiDuKien: TrangThaiDon;
  TrangThaiSau: TrangThaiDon;
  LyDoHuy?: string;
  GhiChu?: string | null;
  DaTraTienChoTaiXe?: boolean;
  DaThuTienTaiQuan?: boolean;
}
