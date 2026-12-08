import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import * as React from 'react';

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
import { SqlApiError } from '../../../types/api';
import type { TrangThaiTaiKhoan } from '../../../types/auth.types';
import {
  getAdminAccounts,
  updateAdminAccountStatus,
} from '../api/admin-catalog-api';

export function AdminAccountsPage() {
  const queryClient = useQueryClient();
  const [tuKhoa, setTuKhoa] = React.useState('');
  const [trangThai, setTrangThai] = React.useState<'' | TrangThaiTaiKhoan>('');
  const [trang, setTrang] = React.useState(1);
  const kichThuoc = 20;

  const query = useQuery({
    queryKey: ['admin-accounts', tuKhoa, trangThai, trang],
    queryFn: () =>
      getAdminAccounts({
        TuKhoa: tuKhoa || undefined,
        TrangThai: trangThai,
        Trang: trang,
        KichThuoc: kichThuoc,
      }),
  });

  const toggleMutation = useMutation({
    mutationFn: ({
      maTaiKhoan,
      nextStatus,
    }: {
      maTaiKhoan: string;
      nextStatus: TrangThaiTaiKhoan;
    }) => updateAdminAccountStatus(maTaiKhoan, nextStatus),
    onSuccess: () => {
      queryClient.invalidateQueries({ queryKey: ['admin-accounts'] });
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
        <h1 className="text-2xl font-semibold tracking-tight">Quản lý tài khoản</h1>
        <p className="text-sm text-[var(--text-secondary)]">
          Khóa tài khoản sẽ thu hồi ngay mọi phiên đăng nhập hiện có. Mở khóa không tự cấp lại quyền quản trị đã ngừng hiệu lực.
        </p>
      </div>

      <div className="grid grid-cols-1 gap-3 rounded-lg border border-[var(--border-subtle)] bg-[var(--bg-card)] p-4 sm:grid-cols-3">
        <div className="space-y-1">
          <label className="text-xs text-[var(--text-secondary)]">
            Tìm tên đăng nhập / họ tên
          </label>
          <Input
            value={tuKhoa}
            onChange={(e) => {
              setTuKhoa(e.target.value);
              setTrang(1);
            }}
            placeholder="demo_nd001..."
          />
        </div>
        <div className="space-y-1">
          <label className="text-xs text-[var(--text-secondary)]">Trạng thái</label>
          <select
            value={trangThai}
            onChange={(e) => {
              setTrangThai(e.target.value as '' | TrangThaiTaiKhoan);
              setTrang(1);
            }}
            className="h-9 w-full rounded-md border border-[var(--border-subtle)] bg-[var(--bg-surface)] px-2.5 text-sm"
          >
            <option value="">Tất cả</option>
            <option value="Hoạt động">Hoạt động</option>
            <option value="Bị khóa">Bị khóa</option>
          </select>
        </div>
        <div className="flex items-end">
          <Button
            variant="outline"
            className="w-full"
            onClick={() => {
              setTuKhoa('');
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
              <TableHead>Mã TK</TableHead>
              <TableHead>Tên đăng nhập</TableHead>
              <TableHead>Họ tên</TableHead>
              <TableHead>Vai trò</TableHead>
              <TableHead>Trạng thái</TableHead>
              <TableHead className="text-right">Thao tác</TableHead>
            </TableRow>
          </TableHeader>
          <TableBody>
            {list.map((acc) => (
              <TableRow key={acc.MaTaiKhoan}>
                <TableCell className="font-mono text-xs">{acc.MaTaiKhoan}</TableCell>
                <TableCell className="font-mono">{acc.TenDangNhap}</TableCell>
                <TableCell>
                  {acc.Ho} {acc.TenGoi}{' '}
                  <span className="font-mono text-xs text-[var(--text-secondary)]">
                    ({acc.MaNguoiDung})
                  </span>
                </TableCell>
                <TableCell className="text-xs">
                  {acc.VaiTro.length > 0 ? acc.VaiTro.join(', ') : 'Không còn quyền'}
                </TableCell>
                <TableCell>
                  <Badge
                    variant={
                      acc.TrangThai === 'Hoạt động' ? 'default' : 'destructive'
                    }
                  >
                    {acc.TrangThai}
                  </Badge>
                </TableCell>
                <TableCell className="text-right">
                  <Button
                    variant={
                      acc.TrangThai === 'Hoạt động' ? 'destructive' : 'outline'
                    }
                    size="sm"
                    disabled={toggleMutation.isPending}
                    onClick={() =>
                      toggleMutation.mutate({
                        maTaiKhoan: acc.MaTaiKhoan,
                        nextStatus:
                          acc.TrangThai === 'Hoạt động'
                            ? 'Bị khóa'
                            : 'Hoạt động',
                      })
                    }
                  >
                    {acc.TrangThai === 'Hoạt động' ? 'Khóa' : 'Mở khóa'}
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
