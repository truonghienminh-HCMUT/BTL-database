import { api } from '../../../lib/api-client';
import type { PaginatedResponse } from '../../../types/api';
import type {
  ChiTietDonQuanTri,
  ChuyenTrangThaiPayload,
  DongGioNhap,
  DonTomTat,
  GiaoDich,
  TrangThaiDon,
} from '../../../types/cart-order.types';

export interface CounterCustomer {
  MaNguoiDung: string;
  Ho: string;
  TenGoi: string;
  SoDienThoai: string;
}

export function findCounterCustomers(keyword: string): Promise<CounterCustomer[]> {
  return api.get('/ban-hang/admin/don-hang/tai-quan/khach-hang', { params: { TuKhoa: keyword } });
}

export function createCounterOrder(payload: {
  MaYeuCau: string;
  MaKhachHang?: string;
  TenKhachHang?: string | null;
  ChuoiMaSuDung?: string | null;
  ViTriTaiQuan: string | null;
  GhiChuChung: string | null;
  DanhSach: DongGioNhap[];
}): Promise<DonTomTat> {
  return api.post('/ban-hang/admin/don-hang/tai-quan', payload);
}

export interface AdminOrdersParams {
  MaDonHang?: string;
  TrangThaiHienTai?: TrangThaiDon | '';
  TuNgay?: string;
  DenNgay?: string;
  Trang?: number;
  KichThuoc?: number;
}

export function getAdminOrders(
  params: AdminOrdersParams,
): Promise<PaginatedResponse<DonTomTat>> {
  const query: Record<string, string | number> = {};
  if (params.MaDonHang?.trim()) query.MaDonHang = params.MaDonHang.trim();
  if (params.TrangThaiHienTai) query.TrangThaiHienTai = params.TrangThaiHienTai;
  if (params.TuNgay) query.TuNgay = params.TuNgay;
  if (params.DenNgay) query.DenNgay = params.DenNgay;
  if (params.Trang) query.Trang = params.Trang;
  if (params.KichThuoc) query.KichThuoc = params.KichThuoc;
  return api.get('/ban-hang/admin/don-hang', { params: query });
}

export function getAdminOrderDetail(
  maDonHang: string,
): Promise<ChiTietDonQuanTri> {
  return api.get(`/ban-hang/admin/don-hang/${encodeURIComponent(maDonHang)}`);
}

export function getAdminOrderTransactions(
  maDonHang: string,
): Promise<GiaoDich[]> {
  return api.get(
    `/ban-hang/admin/don-hang/${encodeURIComponent(maDonHang)}/giao-dich`,
  );
}

export function changeAdminOrderStatus(
  maDonHang: string,
  payload: ChuyenTrangThaiPayload,
): Promise<ChiTietDonQuanTri> {
  return api.post(
    `/ban-hang/admin/don-hang/${encodeURIComponent(maDonHang)}/trang-thai`,
    payload,
  );
}

export function assignAdminOrderShipping(
  maDonHang: string,
  payload: { MaDonVi: string; MaVanDon: string | null },
): Promise<ChiTietDonQuanTri> {
  return api.put(
    `/ban-hang/admin/don-hang/${encodeURIComponent(maDonHang)}/giao-hang`,
    payload,
  );
}

export function recordAdminCodAdvance(maDonHang: string): Promise<GiaoDich> {
  return api.post(
    `/ban-hang/admin/don-hang/${encodeURIComponent(maDonHang)}/ung-cod`,
  );
}

export function createAdminRefund(maDonHang: string): Promise<GiaoDich> {
  return api.post(
    `/ban-hang/admin/don-hang/${encodeURIComponent(maDonHang)}/hoan-tien`,
  );
}

export function rejectAdminRefund(maDonHang: string): Promise<ChiTietDonQuanTri> {
  return api.post(`/ban-hang/admin/don-hang/${encodeURIComponent(maDonHang)}/tu-choi-hoan-tien`);
}

export function confirmDemoPaymentResult(
  maDonHang: string,
  maGiaoDich: string,
  ketQua: 'Thành công' | 'Thất bại',
): Promise<GiaoDich> {
  return api.post(
    `/ban-hang/admin/don-hang/${encodeURIComponent(maDonHang)}/giao-dich/${encodeURIComponent(maGiaoDich)}/ket-qua-demo`,
    { KetQua: ketQua },
  );
}
