import { api } from '../../../lib/api-client';
import type {
  BaoGia,
  DongGioNhap,
  DonTomTat,
  GioHang,
  SuaDongGio,
  TaoDonPayload,
  TinhTruocPayload,
} from '../../../types/cart-order.types';

export function getCart(): Promise<GioHang> {
  return api.get('/ban-hang/gio-hang');
}

export function addCartItem(payload: DongGioNhap): Promise<GioHang> {
  return api.post('/ban-hang/gio-hang/dong', payload);
}

export function updateCartItem(
  sttDong: number,
  payload: SuaDongGio,
): Promise<GioHang> {
  return api.patch(`/ban-hang/gio-hang/dong/${sttDong}`, payload);
}

export function deleteCartItem(
  sttDong: number,
  maGioHang: string,
): Promise<GioHang> {
  return api.delete(`/ban-hang/gio-hang/dong/${sttDong}`, {
    params: { MaGioHang: maGioHang },
  });
}

export function previewOrder(payload: TinhTruocPayload): Promise<BaoGia> {
  return api.post('/ban-hang/don-hang/tinh-truoc', payload);
}

export function createOrder(payload: TaoDonPayload): Promise<DonTomTat> {
  return api.post('/ban-hang/don-hang', payload);
}
