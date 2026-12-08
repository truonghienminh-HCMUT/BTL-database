import { api } from '../../../lib/api-client';
import type {
  DangKyPayload,
  DangNhapPayload,
  HoSo,
  PhienResponse,
  SuaHoSoPayload,
} from '../../../types/auth.types';

export function getMe(): Promise<HoSo> {
  return api.get('/ban-hang/me');
}

export function updateMe(payload: SuaHoSoPayload): Promise<HoSo> {
  return api.patch('/ban-hang/me', payload);
}

export function loginApi(payload: DangNhapPayload): Promise<PhienResponse> {
  return api.post('/ban-hang/auth/dang-nhap', payload);
}

export function registerApi(
  payload: DangKyPayload,
): Promise<{ MaNguoiDung: string }> {
  return api.post('/ban-hang/auth/dang-ky', payload);
}

export function logoutApi(): Promise<void> {
  return api.post('/ban-hang/auth/dang-xuat');
}
