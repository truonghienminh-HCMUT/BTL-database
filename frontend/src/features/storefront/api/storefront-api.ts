import { api } from '../../../lib/api-client';
import type { PaginatedResponse } from '../../../types/api';
import type {
  DanhGiaCongKhai,
  DanhMucBanHang,
  DonCoTheDanhGia,
  LoaiSanPhamBanHang,
  Mon,
} from '../../../types/storefront.types';

export interface MenuQueryParams {
  TuKhoa?: string;
  MaDanhMuc?: string;
  LoaiSanPham?: LoaiSanPhamBanHang;
  Trang?: number;
  KichThuoc?: number;
}

export function getPublicCategories(): Promise<DanhMucBanHang[]> {
  return api.get('/ban-hang/danh-muc');
}

export function getPublicMenu(
  params: MenuQueryParams,
): Promise<PaginatedResponse<Mon>> {
  const query: Record<string, string | number> = {};
  if (params.TuKhoa?.trim()) query.TuKhoa = params.TuKhoa.trim();
  if (params.MaDanhMuc) query.MaDanhMuc = params.MaDanhMuc;
  if (params.LoaiSanPham) query.LoaiSanPham = params.LoaiSanPham;
  if (params.Trang) query.Trang = params.Trang;
  if (params.KichThuoc) query.KichThuoc = params.KichThuoc;
  return api.get('/ban-hang/thuc-don', { params: query });
}

export function getPublicProduct(maSanPham: string): Promise<Mon> {
  return api.get(`/ban-hang/san-pham/${encodeURIComponent(maSanPham)}`);
}

export function getPublicProductReviews(
  maSanPham: string,
  trang = 1,
  kichThuoc = 10,
): Promise<PaginatedResponse<DanhGiaCongKhai>> {
  return api.get(
    `/ban-hang/san-pham/${encodeURIComponent(maSanPham)}/danh-gia`,
    { params: { Trang: trang, KichThuoc: kichThuoc } },
  );
}

export function getProductReviewableOrders(
  maSanPham: string,
): Promise<{ DanhSach: DonCoTheDanhGia[] }> {
  return api.get(
    `/ban-hang/san-pham/${encodeURIComponent(maSanPham)}/don-co-the-danh-gia`,
  );
}
