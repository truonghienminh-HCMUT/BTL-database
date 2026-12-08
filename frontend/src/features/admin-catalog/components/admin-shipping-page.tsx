import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { Pencil, Plus } from 'lucide-react';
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
import type { DonViGiaoHang, HoatDong } from '../../../types/admin.types';
import { SqlApiError } from '../../../types/api';
import {
  createAdminShipping,
  getAdminShipping,
  updateAdminShipping,
} from '../api/admin-catalog-api';

export function AdminShippingPage() {
  const queryClient = useQueryClient();
  const [editing, setEditing] = React.useState<DonViGiaoHang | null>(null);
  const [showForm, setShowForm] = React.useState(false);

  const [tenDonVi, setTenDonVi] = React.useState('');
  const [email, setEmail] = React.useState('');
  const [trangThai, setTrangThai] = React.useState<HoatDong>('Hoạt động');
  const [phonesText, setPhonesText] = React.useState('');

  const [trang, setTrang] = React.useState(1);
  const kichThuoc = 20;

  const query = useQuery({
    queryKey: ['admin-shipping', trang],
    queryFn: () => getAdminShipping({ Trang: trang, KichThuoc: kichThuoc }),
  });

  const saveMutation = useMutation({
    mutationFn: () => {
      const phones = phonesText
        .split(/[\n,]/)
        .map((s) => s.trim())
        .filter(Boolean);

      const payload = {
        TenDonVi: tenDonVi.trim(),
        Email: email.trim() || null,
        TrangThai: trangThai,
        SoDienThoai: phones,
      };
      return editing
        ? updateAdminShipping(editing.MaDonVi, payload)
        : createAdminShipping(payload);
    },
    onSuccess: () => {
      queryClient.invalidateQueries({ queryKey: ['admin-shipping'] });
      queryClient.invalidateQueries({ queryKey: ['admin-shipping-active'] });
      setShowForm(false);
      setEditing(null);
    },
  });

  const list = query.data?.DanhSach ?? [];
  const totalPages = Math.max(
    1,
    Math.ceil((query.data?.TongSo ?? 0) / kichThuoc),
  );

  function openCreate() {
    setEditing(null);
    setTenDonVi('');
    setEmail('');
    setTrangThai('Hoạt động');
    setPhonesText('');
    setShowForm(true);
  }

  function openEdit(item: DonViGiaoHang) {
    setEditing(item);
    setTenDonVi(item.TenDonVi);
    setEmail(item.Email ?? '');
    setTrangThai(item.TrangThai);
    setPhonesText(item.SoDienThoai.join('\n'));
    setShowForm(true);
  }

  const err =
    (saveMutation.error instanceof SqlApiError ? saveMutation.error : null) ??
    (query.error instanceof SqlApiError ? query.error : null);

  return (
    <div className="space-y-6">
      <div className="flex flex-wrap items-center justify-between gap-3">
        <div>
          <h1 className="text-2xl font-semibold tracking-tight">
            Quản lý đơn vị giao hàng
          </h1>
          <p className="text-sm text-[var(--text-secondary)]">
            Cập nhật đối tác giao hàng, số điện thoại liên hệ và trạng thái hoạt động.
          </p>
        </div>
        <Button size="sm" onClick={openCreate}>
          <Plus className="h-4 w-4" />
          Thêm đơn vị
        </Button>
      </div>

      <ErrorBanner
        message={err?.message ?? saveMutation.error?.message}
        code={err?.code}
      />

      {showForm && (
        <form
          onSubmit={(e) => {
            e.preventDefault();
            saveMutation.mutate();
          }}
          className="space-y-4 rounded-lg border border-[var(--border-subtle)] bg-[var(--bg-card)] p-5"
        >
          <h2 className="text-base font-semibold">
            {editing ? `Sửa đơn vị ${editing.MaDonVi}` : 'Thêm đơn vị giao hàng'}
          </h2>
          <div className="grid grid-cols-1 gap-3 sm:grid-cols-3">
            <div className="space-y-1">
              <label className="text-xs text-[var(--text-secondary)]">Tên đơn vị</label>
              <Input
                value={tenDonVi}
                onChange={(e) => setTenDonVi(e.target.value)}
                required
              />
            </div>
            <div className="space-y-1">
              <label className="text-xs text-[var(--text-secondary)]">Email</label>
              <Input
                type="email"
                value={email}
                onChange={(e) => setEmail(e.target.value)}
              />
            </div>
            <div className="space-y-1">
              <label className="text-xs text-[var(--text-secondary)]">Trạng thái</label>
              <select
                value={trangThai}
                onChange={(e) => setTrangThai(e.target.value as HoatDong)}
                className="h-9 w-full rounded-md border border-[var(--border-subtle)] bg-[var(--bg-surface)] px-2.5 text-sm"
              >
                <option value="Hoạt động">Hoạt động</option>
                <option value="Ngừng hoạt động">Ngừng hoạt động</option>
              </select>
            </div>
            <div className="space-y-1 sm:col-span-3">
              <label className="text-xs text-[var(--text-secondary)]">
                Số điện thoại liên hệ (mỗi dòng hoặc cách nhau dấu phẩy)
              </label>
              <textarea
                rows={2}
                value={phonesText}
                onChange={(e) => setPhonesText(e.target.value)}
                className="w-full rounded-md border border-[var(--border-subtle)] bg-[var(--bg-surface)] p-2 text-sm"
              />
            </div>
          </div>
          <div className="flex justify-end gap-2">
            <Button
              type="button"
              variant="outline"
              size="sm"
              onClick={() => setShowForm(false)}
            >
              Hủy
            </Button>
            <Button type="submit" size="sm" disabled={saveMutation.isPending}>
              {saveMutation.isPending ? 'Đang lưu...' : 'Lưu'}
            </Button>
          </div>
        </form>
      )}

      <div className="overflow-x-auto rounded-lg border border-[var(--border-subtle)] bg-[var(--bg-card)]">
        <Table>
          <TableHeader>
            <TableRow>
              <TableHead>Mã</TableHead>
              <TableHead>Tên đơn vị</TableHead>
              <TableHead>Email</TableHead>
              <TableHead>Số điện thoại</TableHead>
              <TableHead>Trạng thái</TableHead>
              <TableHead className="text-right">Thao tác</TableHead>
            </TableRow>
          </TableHeader>
          <TableBody>
            {list.map((d) => (
              <TableRow key={d.MaDonVi}>
                <TableCell className="font-mono">{d.MaDonVi}</TableCell>
                <TableCell className="font-medium">{d.TenDonVi}</TableCell>
                <TableCell>{d.Email ?? '—'}</TableCell>
                <TableCell className="text-xs">
                  {d.SoDienThoai.join(', ') || '—'}
                </TableCell>
                <TableCell>
                  <Badge
                    variant={d.TrangThai === 'Hoạt động' ? 'default' : 'secondary'}
                  >
                    {d.TrangThai}
                  </Badge>
                </TableCell>
                <TableCell className="text-right">
                  <Button variant="outline" size="sm" onClick={() => openEdit(d)}>
                    <Pencil className="h-3.5 w-3.5" />
                    Sửa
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
