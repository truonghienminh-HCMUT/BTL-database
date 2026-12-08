import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { Coffee, Pencil, Plus } from 'lucide-react';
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
import type { SanPhamNhap, SanPhamQuanTri } from '../../../types/admin.types';
import { SqlApiError } from '../../../types/api';
import {
  createAdminProduct,
  getAdminCategories,
  getAdminProducts,
  updateAdminProduct,
} from '../api/admin-catalog-api';

export function AdminProductsPage() {
  const queryClient = useQueryClient();
  const [editing, setEditing] = React.useState<SanPhamQuanTri | null>(null);
  const [showForm, setShowForm] = React.useState(false);

  const [tenSanPham, setTenSanPham] = React.useState('');
  const [maDanhMuc, setMaDanhMuc] = React.useState('');
  const [loaiSanPham, setLoaiSanPham] = React.useState<'Đồ uống' | 'Topping'>(
    'Đồ uống',
  );
  const [trangThai, setTrangThai] = React.useState<
    'Đang kinh doanh' | 'Ngừng kinh doanh'
  >('Đang kinh doanh');
  const [moTa, setMoTa] = React.useState('');
  const [hinhThucPhucVu, setHinhThucPhucVu] = React.useState('Đá / Nóng');
  const [thoiGianChuanBi, setThoiGianChuanBi] = React.useState('5');
  const [hinhAnhText, setHinhAnhText] = React.useState('');

  const [trang, setTrang] = React.useState(1);
  const kichThuoc = 20;

  const productsQuery = useQuery({
    queryKey: ['admin-products', trang],
    queryFn: () => getAdminProducts(trang, kichThuoc),
  });

  const categoriesQuery = useQuery({
    queryKey: ['admin-categories'],
    queryFn: () => getAdminCategories(1, 100),
  });

  const saveMutation = useMutation({
    mutationFn: () => {
      const images = hinhAnhText
        .split('\n')
        .map((s) => s.trim())
        .filter(Boolean);

      const base = {
        TenSanPham: tenSanPham.trim(),
        MoTa: moTa.trim() || null,
        MaDanhMuc: maDanhMuc,
        TrangThaiKinhDoanh: trangThai,
        HinhAnh: images,
      };

      const payload: SanPhamNhap =
        loaiSanPham === 'Đồ uống'
          ? {
              ...base,
              LoaiSanPham: 'Đồ uống',
              HinhThucPhucVu: hinhThucPhucVu.trim(),
              ThoiGianChuanBi: Number(thoiGianChuanBi) || 1,
            }
          : {
              ...base,
              LoaiSanPham: 'Topping',
            };

      return editing
        ? updateAdminProduct(editing.MaSanPham, payload)
        : createAdminProduct(payload);
    },
    onSuccess: () => {
      queryClient.invalidateQueries({ queryKey: ['admin-products'] });
      queryClient.invalidateQueries({ queryKey: ['products'] });
      setShowForm(false);
      setEditing(null);
    },
  });

  const list = productsQuery.data?.DanhSach ?? [];
  const totalPages = Math.max(
    1,
    Math.ceil((productsQuery.data?.TongSo ?? 0) / kichThuoc),
  );
  const categories = categoriesQuery.data?.DanhSach ?? [];
  const categoryMap = React.useMemo(
    () => new Map(categories.map((c) => [c.MaDanhMuc, c.TenDanhMuc])),
    [categories],
  );

  function openCreate() {
    setEditing(null);
    setTenSanPham('');
    setMaDanhMuc(categories[0]?.MaDanhMuc ?? '');
    setLoaiSanPham('Đồ uống');
    setTrangThai('Đang kinh doanh');
    setMoTa('');
    setHinhThucPhucVu('Đá / Nóng');
    setThoiGianChuanBi('5');
    setHinhAnhText('');
    setShowForm(true);
  }

  function openEdit(item: SanPhamQuanTri) {
    setEditing(item);
    setTenSanPham(item.TenSanPham);
    setMaDanhMuc(item.MaDanhMuc);
    setLoaiSanPham(item.LoaiSanPham);
    setTrangThai(item.TrangThaiKinhDoanh);
    setMoTa(item.MoTa ?? '');
    if (item.LoaiSanPham === 'Đồ uống') {
      setHinhThucPhucVu(item.HinhThucPhucVu);
      setThoiGianChuanBi(String(item.ThoiGianChuanBi));
    }
    setHinhAnhText(item.HinhAnh.join('\n'));
    setShowForm(true);
  }

  const err =
    (saveMutation.error instanceof SqlApiError ? saveMutation.error : null) ??
    (productsQuery.error instanceof SqlApiError ? productsQuery.error : null);

  return (
    <div className="space-y-6">
      <div className="flex flex-wrap items-center justify-between gap-3">
        <div>
          <h1 className="text-2xl font-semibold tracking-tight">Quản lý sản phẩm</h1>
          <p className="text-sm text-[var(--text-secondary)]">
            Quản lý đồ uống pha chế, topping, hình ảnh và trạng thái kinh doanh.
          </p>
        </div>
        <Button size="sm" onClick={openCreate}>
          <Plus className="h-4 w-4" />
          Thêm sản phẩm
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
            {editing ? `Sửa sản phẩm ${editing.MaSanPham}` : 'Thêm sản phẩm mới'}
          </h2>
          <div className="grid grid-cols-1 gap-3 sm:grid-cols-2 lg:grid-cols-3">
            <div className="space-y-1">
              <label className="text-xs text-[var(--text-secondary)]">Tên sản phẩm</label>
              <Input
                value={tenSanPham}
                onChange={(e) => setTenSanPham(e.target.value)}
                required
              />
            </div>
            <div className="space-y-1">
              <label className="text-xs text-[var(--text-secondary)]">Danh mục</label>
              <select
                value={maDanhMuc}
                onChange={(e) => setMaDanhMuc(e.target.value)}
                required
                className="h-9 w-full rounded-md border border-[var(--border-subtle)] bg-[var(--bg-surface)] px-2.5 text-sm"
              >
                <option value="">Chọn danh mục</option>
                {categories.map((c) => (
                  <option key={c.MaDanhMuc} value={c.MaDanhMuc}>
                    {c.MaDanhMuc} — {c.TenDanhMuc}
                  </option>
                ))}
              </select>
            </div>
            <div className="space-y-1">
              <label className="text-xs text-[var(--text-secondary)]">Loại sản phẩm</label>
              <select
                value={loaiSanPham}
                onChange={(e) =>
                  setLoaiSanPham(e.target.value as 'Đồ uống' | 'Topping')
                }
                className="h-9 w-full rounded-md border border-[var(--border-subtle)] bg-[var(--bg-surface)] px-2.5 text-sm"
              >
                <option value="Đồ uống">Đồ uống</option>
                <option value="Topping">Topping</option>
              </select>
            </div>
            <div className="space-y-1">
              <label className="text-xs text-[var(--text-secondary)]">
                Trạng thái kinh doanh
              </label>
              <select
                value={trangThai}
                onChange={(e) =>
                  setTrangThai(
                    e.target.value as 'Đang kinh doanh' | 'Ngừng kinh doanh',
                  )
                }
                className="h-9 w-full rounded-md border border-[var(--border-subtle)] bg-[var(--bg-surface)] px-2.5 text-sm"
              >
                <option value="Đang kinh doanh">Đang kinh doanh</option>
                <option value="Ngừng kinh doanh">Ngừng kinh doanh</option>
              </select>
            </div>

            {loaiSanPham === 'Đồ uống' && (
              <>
                <div className="space-y-1">
                  <label className="text-xs text-[var(--text-secondary)]">
                    Hình thức phục vụ
                  </label>
                  <Input
                    value={hinhThucPhucVu}
                    onChange={(e) => setHinhThucPhucVu(e.target.value)}
                    required
                  />
                </div>
                <div className="space-y-1">
                  <label className="text-xs text-[var(--text-secondary)]">
                    Thời gian chuẩn bị (phút)
                  </label>
                  <Input
                    type="number"
                    min={1}
                    value={thoiGianChuanBi}
                    onChange={(e) => setThoiGianChuanBi(e.target.value)}
                    required
                  />
                </div>
              </>
            )}

            <div className="space-y-1 sm:col-span-2 lg:col-span-3">
              <label className="text-xs text-[var(--text-secondary)]">Mô tả</label>
              <Input value={moTa} onChange={(e) => setMoTa(e.target.value)} />
            </div>

            <div className="space-y-1 sm:col-span-2 lg:col-span-3">
              <label className="text-xs text-[var(--text-secondary)]">
                Danh sách URL hình ảnh (mỗi dòng 1 URL)
              </label>
              <textarea
                rows={3}
                value={hinhAnhText}
                onChange={(e) => setHinhAnhText(e.target.value)}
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
              {saveMutation.isPending ? 'Đang lưu...' : 'Lưu sản phẩm'}
            </Button>
          </div>
        </form>
      )}

      <div className="overflow-x-auto rounded-lg border border-[var(--border-subtle)] bg-[var(--bg-card)]">
        <Table>
          <TableHeader>
            <TableRow>
              <TableHead>Ảnh</TableHead>
              <TableHead>Mã</TableHead>
              <TableHead>Tên sản phẩm</TableHead>
              <TableHead>Loại</TableHead>
              <TableHead>Danh mục</TableHead>
              <TableHead>Trạng thái</TableHead>
              <TableHead className="text-right">Thao tác</TableHead>
            </TableRow>
          </TableHeader>
          <TableBody>
            {list.map((p) => (
              <TableRow key={p.MaSanPham}>
                <TableCell>
                  {p.HinhAnh[0] ? (
                    <img
                      src={p.HinhAnh[0]}
                      alt={p.TenSanPham}
                      className="h-10 w-10 rounded object-cover"
                    />
                  ) : (
                    <div className="flex h-10 w-10 items-center justify-center rounded bg-[var(--bg-muted)]">
                      <Coffee className="h-4 w-4 text-[var(--accent-primary)]/60" />
                    </div>
                  )}
                </TableCell>
                <TableCell className="font-mono">{p.MaSanPham}</TableCell>
                <TableCell className="font-medium">{p.TenSanPham}</TableCell>
                <TableCell>{p.LoaiSanPham}</TableCell>
                <TableCell>
                  {categoryMap.get(p.MaDanhMuc) ?? p.MaDanhMuc}
                </TableCell>
                <TableCell>
                  <Badge
                    variant={
                      p.TrangThaiKinhDoanh === 'Đang kinh doanh'
                        ? 'default'
                        : 'secondary'
                    }
                  >
                    {p.TrangThaiKinhDoanh}
                  </Badge>
                </TableCell>
                <TableCell className="text-right">
                  <Button variant="outline" size="sm" onClick={() => openEdit(p)}>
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
