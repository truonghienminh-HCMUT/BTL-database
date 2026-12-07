import { api } from '../../../lib/api-client';
import type {
  BestSellerItem,
  BestSellersParams,
  CustomerRankResponse,
  KhachHang,
  RefundCheckResponse,
} from '../../../types/report.types';

export function getCustomers(): Promise<KhachHang[]> {
  return api.get('/khach-hang');
}

export function getBestSellers(
  params: BestSellersParams,
): Promise<BestSellerItem[]> {
  const query: Record<string, string> = {};

  if (params.TuNgay) query.TuNgay = params.TuNgay;
  if (params.DenNgay) query.DenNgay = params.DenNgay;
  if (params.MaDanhMuc) query.MaDanhMuc = params.MaDanhMuc;
  if (params.SoLuongToiThieu !== undefined && params.SoLuongToiThieu !== '') {
    query.SoLuongToiThieu = params.SoLuongToiThieu;
  }

  return api.get('/thong-ke/ban-chay', { params: query });
}

export function getCustomerRank(
  maKhachHang: string,
  nam: number,
): Promise<CustomerRankResponse> {
  return api.get(`/khach-hang/${encodeURIComponent(maKhachHang)}/xep-hang`, {
    params: { Nam: nam },
  });
}

export function getOrderRefund(
  maDonHang: string,
): Promise<RefundCheckResponse> {
  return api.get(`/don-hang/${encodeURIComponent(maDonHang)}/so-tien-hoan`);
}
