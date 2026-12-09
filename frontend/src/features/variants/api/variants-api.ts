import { api } from '../../../lib/api-client';
import type {
  DanhMuc,
  PhienBanItem,
  SanPham,
  VariantFilterParams,
  VariantFormPayload,
} from '../../../types/variant.types';

export function getCategories(): Promise<DanhMuc[]> {
  return api.get('/danh-muc');
}

export function getProducts(): Promise<SanPham[]> {
  return api.get('/san-pham');
}

export function getVariants(
  params: VariantFilterParams,
): Promise<PhienBanItem[]> {
  const query: Record<string, string> = {};

  if (params.TuKhoa?.trim()) query.TuKhoa = params.TuKhoa.trim();
  if (params.MaDanhMuc) query.MaDanhMuc = params.MaDanhMuc;
  if (params.GiaTu?.trim()) query.GiaTu = params.GiaTu.trim();
  if (params.GiaDen?.trim()) query.GiaDen = params.GiaDen.trim();
  if (params.TrangThaiKhaDung) query.TrangThaiKhaDung = params.TrangThaiKhaDung;
  if (params.SapXepTheo) query.SapXepTheo = params.SapXepTheo;
  if (params.Chieu) query.Chieu = params.Chieu;

  return api.get('/phien-ban', { params: query });
}

export function createVariant(
  payload: VariantFormPayload,
): Promise<{ MaPhienBan: string }> {
  return api.post('/phien-ban', payload);
}

export function updateVariant(
  maPhienBan: string,
  payload: Omit<VariantFormPayload, 'MaPhienBan'>,
): Promise<{ MaPhienBan: string }> {
  return api.put(`/phien-ban/${encodeURIComponent(maPhienBan)}`, payload);
}

export function deleteVariant(
  maPhienBan: string,
  xacNhan: string,
): Promise<void> {
  return api.delete(`/phien-ban/${encodeURIComponent(maPhienBan)}`, {
    data: { XacNhan: xacNhan },
  });
}
