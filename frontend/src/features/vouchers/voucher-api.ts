import { useQuery } from '@tanstack/react-query';

import { api } from '../../lib/api-client';

interface Voucher {
  MaDinhDanh: string;
  TenChuongTrinh: string;
  LoaiGiam: 'Số tiền' | 'Phần trăm';
  GiaTriGiam: number;
  MucGiamToiDa: number | null;
  GiaTriDonToiThieu: number;
  ThoiDiemKetThuc: string;
  ChuoiMaSuDung: string;
  SanPhamApDung: string | null;
}

export function useVouchers() {
  return useQuery({
    queryKey: ['vouchers'],
    queryFn: (): Promise<{ DanhSach: Voucher[] }> => api.get('/ban-hang/voucher'),
    refetchOnWindowFocus: true,
  });
}

