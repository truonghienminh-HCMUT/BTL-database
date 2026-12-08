export type TrangThaiKhaDung = 'Đang bán' | 'Tạm hết' | 'Không khả dụng';

export type LoaiSanPham = 'Đồ uống' | 'Topping';

export type VariantSortColumn = 'Ten' | 'Gia' | 'DanhMuc';

export type SortDirection = 'ASC' | 'DESC';

export interface DanhMuc {
  MaDanhMuc: string;
  TenDanhMuc: string;
  MaDanhMucCha: string | null;
}

export interface SanPham {
  MaSanPham: string;
  TenSanPham: string;
  LoaiSanPham: LoaiSanPham | string;
  TrangThaiKinhDoanh: string;
  MaDanhMuc?: string;
}

export interface PhienBanItem {
  MaPhienBan: string;
  MaSanPham: string;
  TenSanPham: string;
  TenPhienBan: string;
  MaDanhMuc: string;
  TenDanhMuc: string;
  GiaBanHienTai: number;
  TrangThaiKhaDung: TrangThaiKhaDung;
  DungTichMl: number | null;
  KhoiLuongG: number | null;
  LoaiSanPham?: LoaiSanPham | string;
  CoTheXoa: boolean | number;
}

export interface VariantFilterParams {
  TuKhoa?: string;
  MaDanhMuc?: string;
  GiaTu?: string;
  GiaDen?: string;
  TrangThaiKhaDung?: string;
  SapXepTheo?: VariantSortColumn;
  Chieu?: SortDirection;
}

export interface VariantFormPayload {
  MaPhienBan: string;
  MaSanPham: string;
  TenPhienBan: string;
  GiaBanHienTai: number;
  TrangThaiKhaDung: TrangThaiKhaDung;
  DungTichMl: number | null;
  KhoiLuongG: number | null;
}
