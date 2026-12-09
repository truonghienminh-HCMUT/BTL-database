import { useQueryClient } from '@tanstack/react-query';
import * as React from 'react';

interface UseOrderEventsOptions {
  scope: 'customer' | 'admin';
  maDonHang?: string;
  enabled?: boolean;
}

interface OrderEventPayload {
  MaDonHang?: string;
  Loai?: string;
  ThoiDiem?: string;
}

export function useOrderEvents({
  scope,
  maDonHang,
  enabled = true,
}: UseOrderEventsOptions): void {
  const queryClient = useQueryClient();

  React.useEffect(() => {
    if (!enabled || typeof EventSource === 'undefined') {
      return;
    }

    const baseUrl = import.meta.env.VITE_API_BASE_URL || '/api';
    const source = new EventSource(`${baseUrl}/ban-hang/don-hang/su-kien`, {
      withCredentials: true,
    });

    const handleOrderEvent = (event: MessageEvent<string>) => {
      let data: OrderEventPayload | null = null;
      try {
        data = JSON.parse(event.data) as OrderEventPayload;
      } catch {
        data = null;
      }

      if (maDonHang && data?.MaDonHang && data.MaDonHang !== maDonHang) {
        return;
      }

      if (scope === 'customer') {
        queryClient.invalidateQueries({ queryKey: ['my-orders'] });
        if (maDonHang) {
          queryClient.invalidateQueries({
            queryKey: ['my-order-detail', maDonHang],
          });
          queryClient.invalidateQueries({
            queryKey: ['my-order-payment', maDonHang],
          });
        }
      } else {
        queryClient.invalidateQueries({ queryKey: ['admin-orders'] });
        if (maDonHang) {
          queryClient.invalidateQueries({
            queryKey: ['admin-order-detail', maDonHang],
          });
          queryClient.invalidateQueries({
            queryKey: ['admin-order-tx', maDonHang],
          });
        }
      }
    };

    source.addEventListener('order', handleOrderEvent as EventListener);

    return () => {
      source.removeEventListener('order', handleOrderEvent as EventListener);
      source.close();
    };
  }, [enabled, maDonHang, queryClient, scope]);
}
