import { api } from '../../../lib/api-client';
import type {
  BaoCaoBanHang,
  ChiSoBaoCao,
  ChiTietBaoCao,
} from '../../../types/admin.types';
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

export function getSalesReport(
  tuNgay: string,
  denNgay: string,
): Promise<BaoCaoBanHang> {
  return api.get('/ban-hang/admin/bao-cao/ban-hang', {
    params: { TuNgay: tuNgay, DenNgay: denNgay },
  });
}

export function getSalesReportDetail(params: {
  TuNgay: string;
  DenNgay: string;
  ChiSo: ChiSoBaoCao;
  Trang?: number;
  KichThuoc?: number;
}): Promise<ChiTietBaoCao> {
  return api.get('/ban-hang/admin/bao-cao/ban-hang/chi-tiet', {
    params: {
      TuNgay: params.TuNgay,
      DenNgay: params.DenNgay,
      ChiSo: params.ChiSo,
      Trang: params.Trang ?? 1,
      KichThuoc: params.KichThuoc ?? 10,
    },
  });
}
