import { api } from '../../../lib/api-client';
import type {
  DanhMucNhap,
  DonViGiaoHang,
  DonViGiaoHangNhap,
  HoatDong,
  MaGiamGia,
  MaGiamGiaNhap,
  SanPhamNhap,
  SanPhamQuanTri,
} from '../../../types/admin.types';
import type { PaginatedResponse } from '../../../types/api';
import type { TaiKhoanQuanTri, TrangThaiTaiKhoan } from '../../../types/auth.types';
import type { DanhGiaQuanTri, DanhMucBanHang } from '../../../types/storefront.types';

export function getAdminCategories(
  trang = 1,
  kichThuoc = 50,
): Promise<PaginatedResponse<DanhMucBanHang>> {
  return api.get('/ban-hang/admin/danh-muc', {
    params: { Trang: trang, KichThuoc: kichThuoc },
  });
}

export function createAdminCategory(
  payload: DanhMucNhap,
): Promise<DanhMucBanHang> {
  return api.post('/ban-hang/admin/danh-muc', payload);
}

export function updateAdminCategory(
  maDanhMuc: string,
  payload: DanhMucNhap,
): Promise<DanhMucBanHang> {
  return api.put(
    `/ban-hang/admin/danh-muc/${encodeURIComponent(maDanhMuc)}`,
    payload,
  );
}

export function deleteAdminCategory(
  maDanhMuc: string,
  xacNhan: string,
): Promise<void> {
  return api.delete(`/ban-hang/admin/danh-muc/${encodeURIComponent(maDanhMuc)}`, {
    data: { XacNhan: xacNhan },
  });
}

export function getAdminProducts(
  trang = 1,
  kichThuoc = 50,
  trangThai: SanPhamQuanTri['TrangThaiKinhDoanh'] | '' = '',
): Promise<PaginatedResponse<SanPhamQuanTri>> {
  return api.get('/ban-hang/admin/san-pham', {
    params: { Trang: trang, KichThuoc: kichThuoc, TrangThai: trangThai || undefined },
  });
}

export function createAdminProduct(
  payload: SanPhamNhap,
  photos: File[] = [],
): Promise<SanPhamQuanTri> {
  return api.post('/ban-hang/admin/san-pham', productBody(payload, photos));
}

export function updateAdminProduct(
  maSanPham: string,
  payload: SanPhamNhap,
  photos: File[] = [],
): Promise<SanPhamQuanTri> {
  return api.put(
    `/ban-hang/admin/san-pham/${encodeURIComponent(maSanPham)}`,
    productBody(payload, photos),
  );
}

export function removeAdminProduct(maSanPham: string): Promise<void> {
  return api.delete(`/ban-hang/admin/san-pham/${encodeURIComponent(maSanPham)}`);
}

function productBody(payload: SanPhamNhap, photos: File[]) {
  if (!photos.length) return payload;
  const form = new FormData();
  form.append('sanPham', JSON.stringify(payload));
  photos.forEach((photo) => form.append('anh', photo));
  return form;
}

export function getAdminDiscounts(
  trang = 1,
  kichThuoc = 50,
): Promise<PaginatedResponse<MaGiamGia>> {
  return api.get('/ban-hang/admin/ma-giam-gia', {
    params: { Trang: trang, KichThuoc: kichThuoc },
  });
}

export function createAdminDiscount(
  payload: MaGiamGiaNhap,
): Promise<MaGiamGia> {
  return api.post('/ban-hang/admin/ma-giam-gia', payload);
}

export function updateAdminDiscount(
  maDinhDanh: string,
  payload: MaGiamGiaNhap,
): Promise<MaGiamGia> {
  return api.put(
    `/ban-hang/admin/ma-giam-gia/${encodeURIComponent(maDinhDanh)}`,
    payload,
  );
}

export function getAdminShipping(params?: {
  TrangThai?: HoatDong;
  Trang?: number;
  KichThuoc?: number;
}): Promise<PaginatedResponse<DonViGiaoHang>> {
  return api.get('/ban-hang/admin/don-vi-giao-hang', {
    params: {
      TrangThai: params?.TrangThai || undefined,
      Trang: params?.Trang ?? 1,
      KichThuoc: params?.KichThuoc ?? 50,
    },
  });
}

export function createAdminShipping(
  payload: DonViGiaoHangNhap,
): Promise<DonViGiaoHang> {
  return api.post('/ban-hang/admin/don-vi-giao-hang', payload);
}

export function updateAdminShipping(
  maDonVi: string,
  payload: DonViGiaoHangNhap,
): Promise<DonViGiaoHang> {
  return api.put(
    `/ban-hang/admin/don-vi-giao-hang/${encodeURIComponent(maDonVi)}`,
    payload,
  );
}

export function getAdminReviews(params?: {
  MaSanPham?: string;
  TrangThai?: 'Hiển thị' | 'Bị ẩn' | '';
  Trang?: number;
  KichThuoc?: number;
}): Promise<PaginatedResponse<DanhGiaQuanTri>> {
  return api.get('/ban-hang/admin/danh-gia', {
    params: {
      MaSanPham: params?.MaSanPham || undefined,
      TrangThai: params?.TrangThai || undefined,
      Trang: params?.Trang ?? 1,
      KichThuoc: params?.KichThuoc ?? 20,
    },
  });
}

export function updateAdminReviewStatus(
  maDanhGia: string,
  trangThai: 'Hiển thị' | 'Bị ẩn',
): Promise<DanhGiaQuanTri> {
  return api.patch(
    `/ban-hang/admin/danh-gia/${encodeURIComponent(maDanhGia)}`,
    { TrangThai: trangThai },
  );
}

export function getAdminAccounts(params?: {
  TuKhoa?: string;
  TrangThai?: TrangThaiTaiKhoan | '';
  Trang?: number;
  KichThuoc?: number;
}): Promise<PaginatedResponse<TaiKhoanQuanTri>> {
  return api.get('/ban-hang/admin/tai-khoan', {
    params: {
      TuKhoa: params?.TuKhoa?.trim() || undefined,
      TrangThai: params?.TrangThai || undefined,
      Trang: params?.Trang ?? 1,
      KichThuoc: params?.KichThuoc ?? 20,
    },
  });
}

export function updateAdminAccountStatus(
  maTaiKhoan: string,
  trangThai: TrangThaiTaiKhoan,
): Promise<TaiKhoanQuanTri> {
  return api.patch(
    `/ban-hang/admin/tai-khoan/${encodeURIComponent(maTaiKhoan)}/trang-thai`,
    { TrangThai: trangThai },
  );
}
