import { useQuery } from '@tanstack/react-query';
import * as React from 'react';
import { Link } from 'react-router-dom';

import { Badge } from '../../../components/ui/badge';
import { Button } from '../../../components/ui/button';
import { ErrorBanner } from '../../../components/ui/error-banner';
import { Input } from '../../../components/ui/input';
import {
  Table,
  TableBody,
  TableCell,
  TableHead,
  TableHeader,
  TableRow,
} from '../../../components/ui/table';
import { formatDateTime, formatVnd } from '../../../lib/api-client';
import { SqlApiError } from '../../../types/api';
import type { TrangThaiDon } from '../../../types/cart-order.types';
import { useOrderEvents } from '../../orders/hooks/use-order-events';
import { getAdminOrders } from '../api/admin-orders-api';

const ORDER_STATUSES: ('' | TrangThaiDon)[] = [
  '',
  'Chờ xác nhận',
  'Đã xác nhận',
  'Đang chuẩn bị',
  'Đang giao',
  'Hoàn tất',
  'Đã hủy',
];

export function AdminOrdersPage() {
  const [maDonHang, setMaDonHang] = React.useState('');
  const [status, setStatus] = React.useState<'' | TrangThaiDon>('');
  const [tuNgay, setTuNgay] = React.useState('');
  const [denNgay, setDenNgay] = React.useState('');
  const [trang, setTrang] = React.useState(1);
  const kichThuoc = 15;

  useOrderEvents({ scope: 'admin' });

  const ordersQuery = useQuery({
    queryKey: ['admin-orders', maDonHang, status, tuNgay, denNgay, trang],
    queryFn: () =>
      getAdminOrders({
        MaDonHang: maDonHang || undefined,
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
      <div className="flex flex-wrap items-center justify-between gap-3">
        <h1 className="text-2xl font-semibold tracking-tight">Quản lý đơn hàng</h1>
        <Button asChild><Link to="/admin/counter">Đặt món tại quán</Link></Button>
      </div>


      <div className="grid grid-cols-1 gap-3 rounded-lg border border-[var(--border-subtle)] bg-[var(--bg-card)] p-4 sm:grid-cols-2 lg:grid-cols-5">
        <div className="space-y-1">
          <label className="text-xs text-[var(--text-secondary)]">Mã đơn</label>
          <Input
            value={maDonHang}
            onChange={(e) => {
              setMaDonHang(e.target.value);
              setTrang(1);
            }}
            placeholder="DH0001..."
          />
        </div>

        <div className="space-y-1">
          <label className="text-xs text-[var(--text-secondary)]">Trạng thái</label>
          <select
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
          <label className="text-xs text-[var(--text-secondary)]">Từ ngày đặt</label>
          <Input
            type="date"
            value={tuNgay}
            onChange={(e) => {
              setTuNgay(e.target.value);
              setTrang(1);
            }}
          />
        </div>

        <div className="space-y-1">
          <label className="text-xs text-[var(--text-secondary)]">Đến ngày đặt</label>
          <Input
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
            variant="outline"
            className="w-full"
            onClick={() => {
              setMaDonHang('');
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
      ) : list.length === 0 ? (
        <p className="py-10 text-center text-sm text-[var(--text-secondary)]">
          Không có đơn hàng nào khớp bộ lọc.
        </p>
      ) : (
        <div className="space-y-4">
          <div className="overflow-x-auto rounded-lg border border-[var(--border-subtle)] bg-[var(--bg-card)]">
            <Table>
              <TableHeader>
                <TableRow>
                  <TableHead>Mã đơn</TableHead>
                  <TableHead>Thời điểm đặt</TableHead>
                  <TableHead>Hình thức</TableHead>
                  <TableHead>Phương thức</TableHead>
                  <TableHead>Trạng thái</TableHead>
                  <TableHead className="text-right">Tiền món sau giảm</TableHead>
                  <TableHead className="text-right">Tổng phải trả</TableHead>
                  <TableHead className="text-right">Thao tác</TableHead>
                </TableRow>
              </TableHeader>
              <TableBody>
                {list.map((order) => (
                  <TableRow key={order.MaDonHang}>
                    <TableCell className="font-mono font-medium">
                      {order.MaDonHang}
                    </TableCell>
                    <TableCell>{formatDateTime(order.ThoiDiemDat)}</TableCell>
                    <TableCell>{order.HinhThucNhan}</TableCell>
                    <TableCell>{order.PhuongThucTT}</TableCell>
                    <TableCell>
                      <div className="flex flex-wrap items-center gap-1.5">
                        <Badge
                          variant={
                            order.TrangThaiHienTai === 'Đã hủy'
                              ? 'destructive'
                              : order.TrangThaiHienTai === 'Hoàn tất'
                                ? 'default'
                                : 'secondary'
                          }
                        >
                          {order.TrangThaiHienTai}
                        </Badge>
                        {order.TrangThaiHoanTien === 'Thành công' ? (
                          <Badge variant="outline">Đã hoàn tiền</Badge>
                        ) : order.TrangThaiHoanTien === 'Đang chờ' ? (
                          <Badge variant="secondary">Chờ hoàn tiền</Badge>
                        ) : order.YeuCauHoanTienLuc && !order.TuChoiHoanTienLuc && order.TrangThaiHienTai !== 'Hoàn tất' ? (
                          <Badge variant="destructive">Yêu cầu hoàn tiền</Badge>
                        ) : null}
                      </div>
                    </TableCell>
                    <TableCell className="text-right tabular-nums">
                      {formatVnd(order.TienMonSauGiam)}
                    </TableCell>
                    <TableCell className="text-right font-semibold tabular-nums">
                      {formatVnd(order.TongTienPhaiTra)}
                    </TableCell>
                    <TableCell className="text-right">
                      <Button asChild size="sm" variant="outline">
                        <Link
                          to={`/admin/orders/${encodeURIComponent(order.MaDonHang)}`}
                        >
                          Xử lý
                        </Link>
                      </Button>
                    </TableCell>
                  </TableRow>
                ))}
              </TableBody>
            </Table>
          </div>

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
