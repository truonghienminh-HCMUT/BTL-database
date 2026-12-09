import { useQueryClient } from '@tanstack/react-query';
import { useEffect } from 'react';

import { apiBaseUrl, sessionTab } from '../../../lib/api-client';

export function useOrderEvents({ scope, maDonHang, enabled = true }: {
  scope: 'customer' | 'admin';
  maDonHang?: string;
  enabled?: boolean;
}) {
  const queryClient = useQueryClient();

  useEffect(() => {
    if (!enabled) return;

    const prefixes = scope === 'admin'
      ? ['admin-orders', 'admin-order-detail', 'admin-order-tx']
      : ['my-orders', 'my-order-detail', 'my-order-payment'];
    function refresh(orderId?: string) {
      void queryClient.invalidateQueries({ queryKey: [prefixes[0]] });
      if (orderId) {
        for (const prefix of prefixes.slice(1)) {
          void queryClient.invalidateQueries({ queryKey: [prefix, orderId] });
        }
      }
      if (scope === 'customer') void queryClient.invalidateQueries({ queryKey: ['vouchers'] });
    }

    let active = true;
    let source: EventSource | undefined;
    if (typeof EventSource !== 'undefined') {
      void sessionTab.then((tab) => {
        if (!active) return;
        source = new EventSource(`${apiBaseUrl}/ban-hang/don-hang/su-kien?tab=${tab}`, {
          withCredentials: true,
        });
        source.onopen = () => refresh(maDonHang);
        source.addEventListener('order', (event: MessageEvent<string>) => {
          const data = JSON.parse(event.data) as { MaDonHang: string };
          refresh(data.MaDonHang);
        });
      }).catch(() => {});
    }
    const fallback = window.setInterval(() => {
      if ((!source || source.readyState !== EventSource.OPEN) && document.visibilityState === 'visible') refresh(maDonHang);
    }, 15_000);

    return () => {
      active = false;
      source?.close();
      window.clearInterval(fallback);
    };
  }, [enabled, maDonHang, queryClient, scope]);
}
