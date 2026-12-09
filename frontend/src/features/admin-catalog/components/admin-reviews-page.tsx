import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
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
import { formatDateTime } from '../../../lib/api-client';
import { SqlApiError } from '../../../types/api';
import {
  getAdminReviews,
  updateAdminReviewStatus,
} from '../api/admin-catalog-api';

export function AdminReviewsPage() {
  const queryClient = useQueryClient();
  const [maSanPham, setMaSanPham] = React.useState('');
  const [trangThai, setTrangThai] = React.useState<'' | 'Hiển thị' | 'Bị ẩn'>(
    '',
  );
  const [trang, setTrang] = React.useState(1);
  const kichThuoc = 15;

  const query = useQuery({
    queryKey: ['admin-reviews', maSanPham, trangThai, trang],
    queryFn: () =>
      getAdminReviews({
        MaSanPham: maSanPham.trim() || undefined,
        TrangThai: trangThai,
        Trang: trang,
        KichThuoc: kichThuoc,
      }),
  });

  const toggleMutation = useMutation({
    mutationFn: ({
      maDanhGia,
      nextStatus,
    }: {
      maDanhGia: string;
      nextStatus: 'Hiển thị' | 'Bị ẩn';
    }) => updateAdminReviewStatus(maDanhGia, nextStatus),
    onSuccess: () => {
      queryClient.invalidateQueries({ queryKey: ['admin-reviews'] });
    },
  });

  const list = query.data?.DanhSach ?? [];
  const totalPages = Math.max(
    1,
    Math.ceil((query.data?.TongSo ?? 0) / kichThuoc),
  );
  const err =
    (toggleMutation.error instanceof SqlApiError ? toggleMutation.error : null) ??
    (query.error instanceof SqlApiError ? query.error : null);

  return (
    <div className="space-y-6">
      <div>
        <h1 className="text-2xl font-semibold tracking-tight">Kiểm duyệt đánh giá</h1>
        <p className="text-sm text-[var(--text-secondary)]">
          Ẩn hoặc hiển thị lại đánh giá của khách hàng trên trang chi tiết sản phẩm.
        </p>
      </div>

      <div className="grid grid-cols-1 gap-3 rounded-lg border border-[var(--border-subtle)] bg-[var(--bg-card)] p-4 sm:grid-cols-3">
        <div className="space-y-1">
          <label className="text-xs text-[var(--text-secondary)]">Mã sản phẩm</label>
          <Input
            value={maSanPham}
            onChange={(e) => {
              setMaSanPham(e.target.value);
              setTrang(1);
            }}
            placeholder="SP001..."
          />
        </div>
        <div className="space-y-1">
          <label className="text-xs text-[var(--text-secondary)]">Trạng thái</label>
          <select
            value={trangThai}
            onChange={(e) => {
              setTrangThai(e.target.value as '' | 'Hiển thị' | 'Bị ẩn');
              setTrang(1);
            }}
            className="h-9 w-full rounded-md border border-[var(--border-subtle)] bg-[var(--bg-surface)] px-2.5 text-sm"
          >
            <option value="">Tất cả</option>
            <option value="Hiển thị">Hiển thị</option>
            <option value="Bị ẩn">Bị ẩn</option>
          </select>
        </div>
        <div className="flex items-end">
          <Button
            variant="outline"
            className="w-full"
            onClick={() => {
              setMaSanPham('');
              setTrangThai('');
              setTrang(1);
            }}
          >
            Đặt lại
          </Button>
        </div>
      </div>

      <ErrorBanner
        message={err?.message ?? toggleMutation.error?.message}
        code={err?.code}
      />

      <div className="overflow-x-auto rounded-lg border border-[var(--border-subtle)] bg-[var(--bg-card)]">
        <Table>
          <TableHeader>
            <TableRow>
              <TableHead>Mã</TableHead>
              <TableHead>Đơn / SP</TableHead>
              <TableHead>Sao</TableHead>
              <TableHead>Nội dung</TableHead>
              <TableHead>Thời điểm</TableHead>
              <TableHead>Trạng thái</TableHead>
              <TableHead className="text-right">Thao tác</TableHead>
            </TableRow>
          </TableHeader>
          <TableBody>
            {list.map((r) => (
              <TableRow key={r.MaDanhGia}>
                <TableCell className="font-mono text-xs">{r.MaDanhGia}</TableCell>
                <TableCell className="font-mono text-xs">
                  <Link
                    to={`/admin/orders/${encodeURIComponent(r.MaDonHang)}#dong-${r.STTDong}`}
                    className="font-medium text-[var(--accent-primary)] underline underline-offset-2"
                    aria-label={`Xem đơn ${r.MaDonHang}, dòng ${r.STTDong}`}
                  >
                    {r.MaDonHang}
                  </Link>{' '}(#{r.STTDong}) / {r.MaSanPham}
                </TableCell>
                <TableCell>{r.SoSao}/5</TableCell>
                <TableCell className="max-w-xs truncate">
                  {r.NoiDung ?? '—'}
                </TableCell>
                <TableCell className="text-xs">
                  {formatDateTime(r.ThoiDiemTao)}
                </TableCell>
                <TableCell>
                  <Badge
                    variant={r.TrangThai === 'Hiển thị' ? 'default' : 'secondary'}
                  >
                    {r.TrangThai}
                  </Badge>
                </TableCell>
                <TableCell className="text-right">
                  <Button
                    variant="outline"
                    size="sm"
                    disabled={toggleMutation.isPending}
                    onClick={() =>
                      toggleMutation.mutate({
                        maDanhGia: r.MaDanhGia,
                        nextStatus:
                          r.TrangThai === 'Hiển thị' ? 'Bị ẩn' : 'Hiển thị',
                      })
                    }
                  >
                    {r.TrangThai === 'Hiển thị' ? 'Ẩn' : 'Hiển thị'}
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
  );
}
