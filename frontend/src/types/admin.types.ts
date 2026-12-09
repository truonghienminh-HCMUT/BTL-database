import type { PaginatedResponse } from './api';
import type { DonTomTat, GiaoDich } from './cart-order.types';

export type HoatDong = 'Hoạt động' | 'Ngừng hoạt động';

export interface DanhMucNhap {
  TenDanhMuc: string;
  MaDanhMucCha: string | null;
  MoTa: string | null;
}

export interface SanPhamQuanTriBase {
  TenSanPham: string;
  MoTa: string | null;
  MaDanhMuc: string;
  TrangThaiKinhDoanh: 'Đang kinh doanh' | 'Ngừng kinh doanh';
  HinhAnh: string[];
}

export type SanPhamNhap = SanPhamQuanTriBase &
  (
    | {
        LoaiSanPham: 'Đồ uống';
        HinhThucPhucVu: string;
        ThoiGianChuanBi: number;
      }
    | {
        LoaiSanPham: 'Topping';
        HinhThucPhucVu?: never;
        ThoiGianChuanBi?: never;
      }
  );

export type SanPhamQuanTri = SanPhamNhap & { MaSanPham: string };

export interface MaGiamGiaNhap {
  ChuoiMaSuDung: string;
  TenChuongTrinh: string;
  ThoiDiemBatDau: string;
  ThoiDiemKetThuc: string;
  TrangThai: HoatDong;
  LoaiGiam: 'Số tiền' | 'Phần trăm';
  GiaTriGiam: number;
  MucGiamToiDa: number | null;
  GiaTriDonToiThieu: number;
  GioiHanLuotDung: number;
  MaSanPhamApDung: string[];
}

export interface MaGiamGia extends MaGiamGiaNhap {
  MaDinhDanh: string;
}

export interface DonViGiaoHangNhap {
  TenDonVi: string;
  Email: string | null;
  TrangThai: HoatDong;
  SoDienThoai: string[];
}

export interface DonViGiaoHang extends DonViGiaoHangNhap {
  MaDonVi: string;
}

export interface BaoCaoBanHang {
  SoDonHoanTat: number;
  DoanhThuTienMon: number;
  PhiGiaoKhachTra: number;
  TongKhachTra: number;
  TongUngCODDaNhan: number;
  TongTienMatTaiQuan: number;
  TongThuTrucTuyenMoPhong: number;
  TongHoanTrucTuyenMoPhong: number;
  SoDonDaHuy: number;
}

export type ChiSoTheoDon =
  | 'SoDonHoanTat'
  | 'DoanhThuTienMon'
  | 'PhiGiaoKhachTra'
  | 'TongKhachTra'
  | 'SoDonDaHuy';

export type ChiSoTheoGiaoDich =
  | 'TongUngCODDaNhan'
  | 'TongTienMatTaiQuan'
  | 'TongThuTrucTuyenMoPhong'
  | 'TongHoanTrucTuyenMoPhong';

export type ChiSoBaoCao = ChiSoTheoDon | ChiSoTheoGiaoDich;

export interface DongBaoCaoTheoDon extends DonTomTat {
  ThoiDiem: string;
}

export interface DongBaoCaoTheoGiaoDich extends GiaoDich {
  ThoiDiem: string;
}

export type ChiTietBaoCao =
  | (PaginatedResponse<DongBaoCaoTheoDon> & { ChiSo: ChiSoTheoDon })
  | (PaginatedResponse<DongBaoCaoTheoGiaoDich> & { ChiSo: ChiSoTheoGiaoDich });
