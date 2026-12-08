import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { Pencil, Plus } from 'lucide-react';
import * as React from 'react';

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
import type { DanhMucBanHang } from '../../../types/storefront.types';
import {
  createAdminCategory,
  getAdminCategories,
  updateAdminCategory,
} from '../api/admin-catalog-api';

export function AdminCategoriesPage() {
  const queryClient = useQueryClient();
  const [editing, setEditing] = React.useState<DanhMucBanHang | null>(null);
  const [showForm, setShowForm] = React.useState(false);
  const [tenDanhMuc, setTenDanhMuc] = React.useState('');
  const [maDanhMucCha, setMaDanhMucCha] = React.useState('');
  const [moTa, setMoTa] = React.useState('');

  const [trang, setTrang] = React.useState(1);
  const kichThuoc = 20;

  const query = useQuery({
    queryKey: ['admin-categories', trang],
    queryFn: () => getAdminCategories(trang, kichThuoc),
  });

  const saveMutation = useMutation({
    mutationFn: () => {
      const payload = {
        TenDanhMuc: tenDanhMuc.trim(),
        MaDanhMucCha: maDanhMucCha || null,
        MoTa: moTa.trim() || null,
      };
      return editing
        ? updateAdminCategory(editing.MaDanhMuc, payload)
        : createAdminCategory(payload);
    },
    onSuccess: () => {
      queryClient.invalidateQueries({ queryKey: ['admin-categories'] });
      queryClient.invalidateQueries({ queryKey: ['public-categories'] });
      setShowForm(false);
      setEditing(null);
    },
  });

  const list = query.data?.DanhSach ?? [];
  const totalPages = Math.max(
    1,
    Math.ceil((query.data?.TongSo ?? 0) / kichThuoc),
  );
  const nameMap = React.useMemo(
    () => new Map(list.map((c) => [c.MaDanhMuc, c.TenDanhMuc])),
    [list],
  );

  function openCreate() {
    setEditing(null);
    setTenDanhMuc('');
    setMaDanhMucCha('');
    setMoTa('');
    setShowForm(true);
  }

  function openEdit(item: DanhMucBanHang) {
    setEditing(item);
    setTenDanhMuc(item.TenDanhMuc);
    setMaDanhMucCha(item.MaDanhMucCha ?? '');
    setMoTa(item.MoTa ?? '');
    setShowForm(true);
  }

  const err =
    (saveMutation.error instanceof SqlApiError ? saveMutation.error : null) ??
    (query.error instanceof SqlApiError ? query.error : null);

  return (
    <div className="space-y-6">
      <div className="flex flex-wrap items-center justify-between gap-3">
        <div>
          <h1 className="text-2xl font-semibold tracking-tight">Quản lý danh mục</h1>
          <p className="text-sm text-[var(--text-secondary)]">
            Tổ chức danh mục cha – con cho thực đơn.
          </p>
        </div>
        <Button size="sm" onClick={openCreate}>
          <Plus className="h-4 w-4" />
          Thêm danh mục
        </Button>
      </div>

      <ErrorBanner
        message={err?.message ?? saveMutation.error?.message ?? query.error?.message}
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
            {editing ? `Sửa danh mục ${editing.MaDanhMuc}` : 'Thêm danh mục mới'}
          </h2>
          <div className="grid grid-cols-1 gap-3 sm:grid-cols-3">
            <div className="space-y-1">
              <label className="text-xs text-[var(--text-secondary)]">Tên danh mục</label>
              <Input
                value={tenDanhMuc}
                onChange={(e) => setTenDanhMuc(e.target.value)}
                required
              />
            </div>
            <div className="space-y-1">
              <label className="text-xs text-[var(--text-secondary)]">Danh mục cha</label>
              <select
                value={maDanhMucCha}
                onChange={(e) => setMaDanhMucCha(e.target.value)}
                className="h-9 w-full rounded-md border border-[var(--border-subtle)] bg-[var(--bg-surface)] px-2.5 text-sm"
              >
                <option value="">(Danh mục gốc)</option>
                {list
                  .filter((c) => c.MaDanhMuc !== editing?.MaDanhMuc)
                  .map((c) => (
                    <option key={c.MaDanhMuc} value={c.MaDanhMuc}>
                      {c.MaDanhMuc} — {c.TenDanhMuc}
                    </option>
                  ))}
              </select>
            </div>
            <div className="space-y-1">
              <label className="text-xs text-[var(--text-secondary)]">Mô tả</label>
              <Input value={moTa} onChange={(e) => setMoTa(e.target.value)} />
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
              <TableHead>Tên danh mục</TableHead>
              <TableHead>Danh mục cha</TableHead>
              <TableHead>Mô tả</TableHead>
              <TableHead className="text-right">Thao tác</TableHead>
            </TableRow>
          </TableHeader>
          <TableBody>
            {list.map((c) => (
              <TableRow key={c.MaDanhMuc}>
                <TableCell className="font-mono">{c.MaDanhMuc}</TableCell>
                <TableCell className="font-medium">{c.TenDanhMuc}</TableCell>
                <TableCell>
                  {c.MaDanhMucCha
                    ? `${c.MaDanhMucCha} (${nameMap.get(c.MaDanhMucCha) ?? ''})`
                    : '—'}
                </TableCell>
                <TableCell className="text-sm text-[var(--text-secondary)]">
                  {c.MoTa ?? '—'}
                </TableCell>
                <TableCell className="text-right">
                  <Button variant="outline" size="sm" onClick={() => openEdit(c)}>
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
