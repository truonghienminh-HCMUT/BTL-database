import { useQuery } from '@tanstack/react-query';
import { ArrowRight, ReceiptText, Star } from 'lucide-react';
import * as React from 'react';
import { Link } from 'react-router-dom';

import { StorefrontAccountNav } from '../../../components/layout/storefront-account-nav';
import { StorefrontPageHeader } from '../../../components/layout/storefront-page-header';
import { Badge } from '../../../components/ui/badge';
import { Button } from '../../../components/ui/button';
import { ErrorBanner } from '../../../components/ui/error-banner';
import { Input } from '../../../components/ui/input';
import { formatDateTime, formatVnd } from '../../../lib/api-client';
import { SqlApiError } from '../../../types/api';
import type { TrangThaiDon } from '../../../types/cart-order.types';
import { getMyOrders } from '../api/orders-api';
import { useOrderEvents } from '../hooks/use-order-events';

const ORDER_STATUSES: ('' | TrangThaiDon)[] = [
  '',
  'Chờ xác nhận',
  'Đã xác nhận',
  'Đang chuẩn bị',
  'Đang giao',
  'Hoàn tất',
  'Đã hủy',
];

export function MyOrdersPage() {
  const [status, setStatus] = React.useState<'' | TrangThaiDon>('');
  const [tuNgay, setTuNgay] = React.useState('');
  const [denNgay, setDenNgay] = React.useState('');
  const [trang, setTrang] = React.useState(1);
  const kichThuoc = 10;

  useOrderEvents({ scope: 'customer' });

  const ordersQuery = useQuery({
    queryKey: ['my-orders', status, tuNgay, denNgay, trang],
    queryFn: () =>
      getMyOrders({
        TrangThaiHienTai: status,
        TuNgay: tuNgay || undefined,
        DenNgay: denNgay || undefined,
        Trang: trang,
        KichThuoc: kichThuoc,
      }),
    refetchOnWindowFocus: true,
  });

  const apiError =
    ordersQuery.error instanceof SqlApiError ? ordersQuery.error : null;
  const list = ordersQuery.data?.DanhSach ?? [];
  const totalPages = Math.max(
    1,
    Math.ceil((ordersQuery.data?.TongSo ?? 0) / kichThuoc),
  );

  return (
    <div className="space-y-6">
      <StorefrontPageHeader title="Đơn hàng của tôi" description="Theo dõi quá trình giao hàng và xem lại các đơn đã đặt." />
      <StorefrontAccountNav />

      <div className="storefront-panel grid gap-3 sm:grid-cols-2 lg:grid-cols-4">
        <div className="space-y-1">
          <label htmlFor="my-orders-status" className="text-xs text-[var(--text-secondary)]">Trạng thái</label>
          <select
            id="my-orders-status"
            value={status}
            onChange={(e) => {
              setStatus(e.target.value as '' | TrangThaiDon);
              setTrang(1);
            }}
            className="h-9 w-full rounded-md border border-[var(--border-subtle)] bg-[var(--bg-surface)] px-2.5 text-sm"
          >
            {ORDER_STATUSES.map((s) => (
              <option key={s || 'all'} value={s}>
                {s || 'Tất cả trạng thái'}
              </option>
            ))}
          </select>
        </div>

        <div className="space-y-1">
          <label htmlFor="my-orders-from" className="text-xs text-[var(--text-secondary)]">Từ ngày</label>
          <Input
            id="my-orders-from"
            type="date"
            value={tuNgay}
            onChange={(e) => {
              setTuNgay(e.target.value);
              setTrang(1);
            }}
          />
        </div>

        <div className="space-y-1">
          <label htmlFor="my-orders-to" className="text-xs text-[var(--text-secondary)]">Đến ngày</label>
          <Input
            id="my-orders-to"
            type="date"
            value={denNgay}
            onChange={(e) => {
              setDenNgay(e.target.value);
              setTrang(1);
            }}
          />
        </div>

        <div className="flex items-end">
          <Button
            type="button"
            variant="outline"
            className="w-full"
            onClick={() => {
              setStatus('');
              setTuNgay('');
              setDenNgay('');
              setTrang(1);
            }}
          >
            Đặt lại
          </Button>
        </div>
      </div>

      <ErrorBanner
        message={apiError?.message ?? ordersQuery.error?.message}
        code={apiError?.code}
      />

      {ordersQuery.isLoading ? (
        <p className="py-10 text-center text-sm text-[var(--text-secondary)]">
          Đang tải danh sách đơn hàng...
        </p>
      ) : ordersQuery.isError ? null : list.length === 0 ? (
        <div className="storefront-panel flex flex-col items-center gap-3 py-12 text-center">
          <ReceiptText size={28} aria-hidden="true" className="text-[var(--accent-primary)]" />
          <p className="text-sm text-[var(--text-secondary)]">
            {status || tuNgay || denNgay ? 'Chưa có đơn hàng nào khớp bộ lọc.' : 'Bạn chưa có đơn hàng nào.'}
          </p>
          {!status && !tuNgay && !denNgay && <Button asChild><Link to="/">Xem thực đơn</Link></Button>}
        </div>
      ) : (
        <div className="space-y-4">
          <ul className="grid gap-4 lg:grid-cols-2">
            {list.map((order) => (
              <li key={order.MaDonHang} className="storefront-panel min-w-0 space-y-3">
                <div className="flex flex-wrap items-start justify-between gap-2">
                  <div className="min-w-0">
                    <h2 className="break-all text-base font-bold">Đơn {order.MaDonHang}</h2>
                    <time className="text-sm text-[var(--text-secondary)]" dateTime={order.ThoiDiemDat}>
                      {formatDateTime(order.ThoiDiemDat)}
                    </time>
                  </div>
                  <Badge variant={order.TrangThaiHienTai === 'Đã hủy' ? 'destructive' : order.TrangThaiHienTai === 'Hoàn tất' ? 'default' : 'secondary'}>
                    {order.TrangThaiHienTai}
                  </Badge>
                </div>
                <div className="flex flex-wrap items-center justify-between gap-3 border-t border-[var(--border-subtle)] pt-3">
                  <div className="space-y-0.5">
                    <p className="text-xs text-[var(--text-secondary)]">{order.HinhThucNhan} · {order.PhuongThucTT === 'COD' ? 'Tiền mặt khi nhận hàng' : order.PhuongThucTT}</p>
                    <p className="font-bold tabular-nums text-[var(--accent-primary)]">{formatVnd(order.TongTienPhaiTra)}</p>
                  </div>
                  <div className="flex flex-wrap items-center gap-2">
                    {order.TrangThaiHienTai === 'Hoàn tất' && (
                      <Button asChild size="sm" className="rounded-full">
                        <Link to={`/orders/${encodeURIComponent(order.MaDonHang)}#danh-gia`}>
                          <Star size={14} aria-hidden="true" />
                          Tạo đánh giá
                        </Link>
                      </Button>
                    )}
                    <Button asChild variant="outline" className="rounded-full">
                      <Link to={`/orders/${encodeURIComponent(order.MaDonHang)}`}>
                        Xem chi tiết <ArrowRight size={16} aria-hidden="true" />
                      </Link>
                    </Button>
                  </div>
                </div>
              </li>
            ))}
          </ul>

          {totalPages > 1 && (
            <div className="flex items-center justify-center gap-3">
              <Button
                variant="outline"
                size="sm"
                disabled={trang <= 1}
                onClick={() => setTrang((p) => Math.max(1, p - 1))}
              >
                Trang trước
              </Button>
              <span className="text-sm text-[var(--text-secondary)]">
                Trang {trang} / {totalPages}
              </span>
              <Button
                variant="outline"
                size="sm"
                disabled={trang >= totalPages}
                onClick={() => setTrang((p) => Math.min(totalPages, p + 1))}
              >
                Trang sau
              </Button>
            </div>
          )}
        </div>
      )}
    </div>
  );
}
