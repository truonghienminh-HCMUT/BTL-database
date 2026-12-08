import { api } from '../../../lib/api-client';
import type { DiaChi, DiaChiPayload } from '../../../types/auth.types';

export function getAddresses(): Promise<DiaChi[]> {
  return api.get('/ban-hang/dia-chi');
}

export function createAddress(payload: DiaChiPayload): Promise<DiaChi> {
  return api.post('/ban-hang/dia-chi', payload);
}

export function updateAddress(
  maDiaChi: string,
  payload: DiaChiPayload,
): Promise<DiaChi> {
  return api.put(`/ban-hang/dia-chi/${encodeURIComponent(maDiaChi)}`, payload);
}

export function deleteAddress(maDiaChi: string): Promise<void> {
  return api.delete(`/ban-hang/dia-chi/${encodeURIComponent(maDiaChi)}`);
}
