import { api } from '../../../lib/api-client';
import type { PaginatedResponse } from '../../../types/api';
import type {
  ChiTietDon,
  DonTomTat,
  GiaoDich,
  ThanhToanKhachResponse,
  TrangThaiDon,
} from '../../../types/cart-order.types';
import type { DanhGiaQuanTri } from '../../../types/storefront.types';

export interface MyOrdersParams {
  TrangThaiHienTai?: TrangThaiDon | '';
  TuNgay?: string;
  DenNgay?: string;
  Trang?: number;
  KichThuoc?: number;
}

export function getMyOrders(
  params: MyOrdersParams,
): Promise<PaginatedResponse<DonTomTat>> {
  const query: Record<string, string | number> = {};
  if (params.TrangThaiHienTai) query.TrangThaiHienTai = params.TrangThaiHienTai;
  if (params.TuNgay) query.TuNgay = params.TuNgay;
  if (params.DenNgay) query.DenNgay = params.DenNgay;
  if (params.Trang) query.Trang = params.Trang;
  if (params.KichThuoc) query.KichThuoc = params.KichThuoc;
  return api.get('/ban-hang/don-hang', { params: query });
}

export function getMyOrderDetail(maDonHang: string): Promise<ChiTietDon> {
  return api.get(`/ban-hang/don-hang/${encodeURIComponent(maDonHang)}`);
}

export function cancelMyOrder(
  maDonHang: string,
  lyDoHuy: string,
): Promise<ChiTietDon> {
  return api.post(`/ban-hang/don-hang/${encodeURIComponent(maDonHang)}/huy`, {
    LyDoHuy: lyDoHuy,
  });
}

export function requestMyOrderRefund(
  maDonHang: string,
  lyDoYeuCauHoanTien: string,
): Promise<ChiTietDon> {
  return api.post(
    `/ban-hang/don-hang/${encodeURIComponent(maDonHang)}/yeu-cau-hoan-tien`,
    { LyDoYeuCauHoanTien: lyDoYeuCauHoanTien },
  );
}

export function getMyOrderPayment(
  maDonHang: string,
): Promise<ThanhToanKhachResponse> {
  return api.get(
    `/ban-hang/don-hang/${encodeURIComponent(maDonHang)}/thanh-toan`,
  );
}

export function startMyOrderPayment(maDonHang: string): Promise<GiaoDich> {
  return api.post(
    `/ban-hang/don-hang/${encodeURIComponent(maDonHang)}/thanh-toan`,
  );
}

export function submitOrderReview(
  maDonHang: string,
  payload: { STTDong: number; SoSao: number; NoiDung?: string | null },
): Promise<DanhGiaQuanTri> {
  return api.post(
    `/ban-hang/don-hang/${encodeURIComponent(maDonHang)}/danh-gia`,
    payload,
  );
}
