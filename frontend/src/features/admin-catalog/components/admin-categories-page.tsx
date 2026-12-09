import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { Pencil, Plus, Trash2 } from 'lucide-react';
import * as React from 'react';

import { Button } from '../../../components/ui/button';
import { Dialog, DialogContent, DialogHeader, DialogTitle } from '../../../components/ui/dialog';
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
  deleteAdminCategory,
  getAdminCategories,
  updateAdminCategory,
} from '../api/admin-catalog-api';

function removeVietnameseTones(value: string): string {
  return value
    .normalize('NFD')
    .replace(/[\u0300-\u036f]/g, '')
    .replace(/đ/g, 'd')
    .replace(/Đ/g, 'D')
    .trim()
    .replace(/\s+/g, ' ')
    .toLowerCase();
}

function getDeleteCommand(tenDanhMuc: string): string {
  return `sudo dellete ${removeVietnameseTones(tenDanhMuc)}`;
}

export function AdminCategoriesPage() {
  const queryClient = useQueryClient();
  const [editing, setEditing] = React.useState<DanhMucBanHang | null>(null);
  const [deleting, setDeleting] = React.useState<DanhMucBanHang | null>(null);
  const [deleteConfirmText, setDeleteConfirmText] = React.useState('');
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
      queryClient.invalidateQueries({ queryKey: ['categories'] });
      setShowForm(false);
      setEditing(null);
    },
  });

  const deleteMutation = useMutation({
    mutationFn: ({ maDanhMuc, xacNhan }: { maDanhMuc: string; xacNhan: string }) =>
      deleteAdminCategory(maDanhMuc, xacNhan),
    onSuccess: () => {
      setDeleting(null);
      setDeleteConfirmText('');
      queryClient.invalidateQueries({ queryKey: ['admin-categories'] });
      queryClient.invalidateQueries({ queryKey: ['public-categories'] });
      queryClient.invalidateQueries({ queryKey: ['categories'] });
      queryClient.invalidateQueries({ queryKey: ['admin-products'] });
      queryClient.invalidateQueries({ queryKey: ['public-menu'] });
      queryClient.invalidateQueries({ queryKey: ['variants'] });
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
  const deleteError =
    deleteMutation.error instanceof SqlApiError ? deleteMutation.error : null;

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
                  <div className="inline-flex items-center gap-1.5">
                    <Button variant="outline" size="sm" onClick={() => openEdit(c)}>
                      <Pencil className="h-3.5 w-3.5" />
                      Sửa
                    </Button>
                    <Button
                      variant="destructive"
                      size="sm"
                      onClick={() => {
                        deleteMutation.reset();
                        setDeleteConfirmText('');
                        setDeleting(c);
                      }}
                    >
                      <Trash2 className="h-3.5 w-3.5" />
                      Xóa
                    </Button>
                  </div>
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
      <Dialog
        open={Boolean(deleting)}
        onOpenChange={(nextOpen) => {
          if (!nextOpen && !deleteMutation.isPending) {
            deleteMutation.reset();
            setDeleteConfirmText('');
            setDeleting(null);
          }
        }}
      >
        <DialogContent>
          <DialogHeader>
            <DialogTitle>Xác nhận xóa danh mục</DialogTitle>
          </DialogHeader>
          {deleting && (() => {
            const expectedCommand = getDeleteCommand(deleting.TenDanhMuc);
            const commandMatched =
              deleteConfirmText.trim().replace(/\s+/g, ' ').toLowerCase() === expectedCommand;
            return (
              <form
                className="space-y-4"
                onSubmit={(event) => {
                  event.preventDefault();
                  if (!commandMatched || deleteMutation.isPending) return;
                  deleteMutation.mutate({
                    maDanhMuc: deleting.MaDanhMuc,
                    xacNhan: deleteConfirmText.trim(),
                  });
                }}
              >
                <p className="text-sm text-[var(--text-secondary)]">
                  Bạn sắp xóa danh mục <strong>“{deleting.TenDanhMuc}”</strong> (
                  <span className="font-mono">{deleting.MaDanhMuc}</span>). Nếu danh mục đang có danh mục con hoặc sản phẩm, các mục liên quan sẽ được ẩn/ngừng bán nhưng vẫn giữ lịch sử đơn hàng.
                </p>
                <div className="space-y-1.5 text-sm">
                  <label htmlFor="category-delete-command" className="block text-[var(--text-secondary)]">
                    Nhập chính xác lệnh sau để xác nhận:
                  </label>
                  <code className="block rounded-md border border-[var(--border-subtle)] bg-[var(--bg-muted)] px-3 py-2 font-mono text-xs select-all">
                    {expectedCommand}
                  </code>
                  <Input
                    id="category-delete-command"
                    autoComplete="off"
                    value={deleteConfirmText}
                    disabled={deleteMutation.isPending}
                    placeholder={expectedCommand}
                    onChange={(event) => setDeleteConfirmText(event.target.value)}
                  />
                </div>
                <ErrorBanner
                  message={deleteError?.message ?? deleteMutation.error?.message}
                  code={deleteError?.code}
                />
                <div className="flex justify-end gap-2 pt-1">
                  <Button
                    type="button"
                    variant="outline"
                    disabled={deleteMutation.isPending}
                    onClick={() => {
                      deleteMutation.reset();
                      setDeleteConfirmText('');
                      setDeleting(null);
                    }}
                  >
                    Hủy
                  </Button>
                  <Button
                    type="submit"
                    variant="destructive"
                    disabled={!commandMatched || deleteMutation.isPending}
                  >
                    {deleteMutation.isPending ? 'Đang xóa...' : 'Xóa danh mục'}
                  </Button>
                </div>
              </form>
            );
          })()}
        </DialogContent>
      </Dialog>
    </div>
  );
}
