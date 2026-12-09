import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { Pencil, Plus, Trash2, X } from 'lucide-react';
import * as React from 'react';

import { Badge } from '../../../components/ui/badge';
import { Button } from '../../../components/ui/button';
import { ConfirmModal } from '../../../components/ui/confirm-modal';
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
import { ProductImage } from '../../storefront/components/product-image';
import {
  createAdminProduct,
  getAdminCategories,
  getAdminProducts,
  removeAdminProduct,
  updateAdminProduct,
} from '../api/admin-catalog-api';

const imageFormats = ['image/jpeg', 'image/png', 'image/webp'];
const megabyte = 1024 * 1024;
type ProductStatusFilter = SanPhamQuanTri['TrangThaiKinhDoanh'] | '';

function imageKey(file: File) {
  return `${file.name}:${file.size}:${file.lastModified}`;
}

function PreviewPhoto({ file, remove, disabled }: { file: File; remove: () => void; disabled: boolean }) {
  const [src, setSrc] = React.useState('');
  React.useEffect(() => {
    const previewUrl = URL.createObjectURL(file);
    setSrc(previewUrl);
    return () => URL.revokeObjectURL(previewUrl);
  }, [file]);

  return (
    <li className="relative min-w-0 rounded-md border border-[var(--border-subtle)] p-1">
      {src && <img className="aspect-square w-full rounded object-cover" src={src} alt={file.name} />}
      <p className="truncate px-1 py-0.5 text-xs" title={file.name}>{file.name}</p>
      <Button type="button" size="icon" variant="outline" className="absolute top-2 right-2 size-7"
        disabled={disabled} onClick={remove} aria-label={`Bỏ ảnh ${file.name}`}>
        <X aria-hidden="true" />
      </Button>
    </li>
  );
}

export function AdminProductsPage() {
  const queryClient = useQueryClient();
  const [editing, setEditing] = React.useState<SanPhamQuanTri | null>(null);
  const [showForm, setShowForm] = React.useState(false);
  const [removing, setRemoving] = React.useState<SanPhamQuanTri | null>(null);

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
  const [localPhotos, setLocalPhotos] = React.useState<File[]>([]);
  const [photoError, setPhotoError] = React.useState<string>();
  const imageUrls = hinhAnhText.split('\n').map((url) => url.trim()).filter(Boolean);

  const [trang, setTrang] = React.useState(1);
  const [statusFilter, setStatusFilter] = React.useState<ProductStatusFilter>('Đang kinh doanh');
  const kichThuoc = 20;

  const productsQuery = useQuery({
    queryKey: ['admin-products', trang, statusFilter],
    queryFn: () => getAdminProducts(trang, kichThuoc, statusFilter),
  });

  const categoriesQuery = useQuery({
    queryKey: ['admin-categories'],
    queryFn: () => getAdminCategories(1, 100),
  });

  function refreshProductLists() {
    queryClient.invalidateQueries({ queryKey: ['admin-products'] });
    queryClient.invalidateQueries({ queryKey: ['products'] });
    queryClient.invalidateQueries({ queryKey: ['public-menu'] });
    queryClient.invalidateQueries({ queryKey: ['public-product'] });
    queryClient.invalidateQueries({ queryKey: ['counter-menu'] });
    queryClient.invalidateQueries({ queryKey: ['cart'] });
  }

  const saveMutation = useMutation({
    mutationFn: () => {
      const base = {
        TenSanPham: tenSanPham.trim(),
        MoTa: moTa.trim() || null,
        MaDanhMuc: maDanhMuc,
        TrangThaiKinhDoanh: trangThai,
        HinhAnh: imageUrls,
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
        ? updateAdminProduct(editing.MaSanPham, payload, localPhotos)
        : createAdminProduct(payload, localPhotos);
    },
    onSuccess: () => {
      refreshProductLists();
      setLocalPhotos([]);
      setShowForm(false);
      setEditing(null);
    },
  });

  const removeMutation = useMutation({
    mutationFn: removeAdminProduct,
    onSuccess: () => {
      if (statusFilter === 'Đang kinh doanh' && productsQuery.data?.DanhSach.length === 1) {
        setTrang((current) => Math.max(1, current - 1));
      }
      setRemoving(null);
      refreshProductLists();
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
    saveMutation.reset();
    setEditing(null);
    setTenSanPham('');
    setMaDanhMuc(categories[0]?.MaDanhMuc ?? '');
    setLoaiSanPham('Đồ uống');
    setTrangThai('Đang kinh doanh');
    setMoTa('');
    setHinhThucPhucVu('Đá / Nóng');
    setThoiGianChuanBi('5');
    setHinhAnhText('');
    setLocalPhotos([]);
    setPhotoError(undefined);
    setShowForm(true);
  }

  function openEdit(item: SanPhamQuanTri) {
    saveMutation.reset();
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
    setLocalPhotos([]);
    setPhotoError(undefined);
    setShowForm(true);
  }

  function selectPhotos(event: React.ChangeEvent<HTMLInputElement>) {
    const selected = Array.from(event.currentTarget.files ?? []);
    event.currentTarget.value = '';
    if (!selected.length) return;
    setPhotoError(undefined);
    for (const file of selected) {
      if (!imageFormats.includes(file.type) && (file.type || !/\.(jpe?g|png|webp)$/i.test(file.name))) {
        setPhotoError(`“${file.name}” không phải ảnh JPG, PNG hoặc WebP.`);
        return;
      }
      if (!file.size || file.size > 5 * megabyte) {
        setPhotoError(`“${file.name}” phải có dữ liệu và dung lượng tối đa 5 MB.`);
        return;
      }
    }
    const photos = [...new Map([...localPhotos, ...selected].map((file) => [imageKey(file), file])).values()];
    if (photos.length + imageUrls.length > 30) {
      setPhotoError('Mỗi sản phẩm có tối đa 30 ảnh.');
    } else if (photos.reduce((total, file) => total + file.size, 0) > 15 * megabyte) {
      setPhotoError('Tổng dung lượng ảnh tải lên phải từ 15 MB trở xuống.');
    } else {
      setLocalPhotos(photos);
    }
  }

  const err =
    (saveMutation.error instanceof SqlApiError ? saveMutation.error : null) ??
    (productsQuery.error instanceof SqlApiError ? productsQuery.error : null);
  const removeError = removeMutation.error instanceof SqlApiError ? removeMutation.error : null;

  return (
    <div className="space-y-6">
      <div className="flex flex-wrap items-center justify-between gap-3">
        <div>
          <h1 className="text-2xl font-semibold tracking-tight">Quản lý sản phẩm</h1>
          <p className="text-sm text-[var(--text-secondary)]">
            Quản lý đồ uống pha chế, topping, hình ảnh và trạng thái kinh doanh.
          </p>
        </div>
        <div className="flex flex-wrap items-center gap-2">
          <select
            aria-label="Lọc sản phẩm theo trạng thái kinh doanh"
            className="h-9 rounded-md border border-[var(--border-subtle)] bg-[var(--bg-card)] px-3 text-sm"
            value={statusFilter}
            onChange={(event) => {
              setStatusFilter(event.target.value as ProductStatusFilter);
              setTrang(1);
            }}
          >
            <option value="Đang kinh doanh">Đang kinh doanh</option>
            <option value="Ngừng kinh doanh">Ngừng kinh doanh</option>
            <option value="">Tất cả trạng thái</option>
          </select>
          <Button size="sm" onClick={openCreate} disabled={saveMutation.isPending}>
            <Plus className="h-4 w-4" />
            Thêm sản phẩm
          </Button>
        </div>
      </div>

      <ErrorBanner
        message={err?.message ?? saveMutation.error?.message}
        code={err?.code}
      />

      {showForm && (
        <form
          onSubmit={(e) => {
            e.preventDefault();
            if (imageUrls.length + localPhotos.length > 30) {
              setPhotoError('Mỗi sản phẩm có tối đa 30 ảnh.');
              return;
            }
            saveMutation.mutate();
          }}
          className="space-y-4 rounded-lg border border-[var(--border-subtle)] bg-[var(--bg-card)] p-5"
        >
          <h2 className="text-base font-semibold">
            {editing ? `Sửa sản phẩm ${editing.MaSanPham}` : 'Thêm sản phẩm mới'}
          </h2>
          <fieldset disabled={saveMutation.isPending} className="grid grid-cols-1 gap-3 sm:grid-cols-2 lg:grid-cols-3">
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

            <div className="space-y-3 sm:col-span-2 lg:col-span-3">
              <div className="space-y-1">
                <label htmlFor="product-photos" className="text-sm font-medium">Chọn ảnh từ máy</label>
                <Input id="product-photos" type="file" accept={imageFormats.join(',')} multiple
                  onChange={selectPhotos} aria-describedby="product-photo-limit" />
                <p id="product-photo-limit" className="text-xs text-[var(--text-secondary)]">
                  JPG, PNG hoặc WebP. Tối đa 5 MB mỗi ảnh, 15 MB mỗi lần lưu.
                </p>
              </div>
              <ErrorBanner message={photoError} />
              {localPhotos.length > 0 && (
                <ul aria-label="Ảnh mới đã chọn" className="grid max-w-3xl grid-cols-3 gap-2 sm:grid-cols-5">
                  {localPhotos.map((file) => (
                    <PreviewPhoto key={imageKey(file)} file={file} disabled={saveMutation.isPending}
                      remove={() => {
                        setLocalPhotos((photos) => photos.filter((photo) => photo !== file));
                        setPhotoError(undefined);
                      }} />
                  ))}
                </ul>
              )}
              <details className="text-sm">
                <summary className="cursor-pointer text-[var(--text-secondary)]">Ảnh đã lưu và URL ảnh</summary>
                <label className="sr-only" htmlFor="product-photo-urls">Danh sách URL ảnh</label>
                <textarea id="product-photo-urls" rows={3} placeholder="Mỗi dòng một URL ảnh"
                  value={hinhAnhText} onChange={(e) => { setHinhAnhText(e.target.value); setPhotoError(undefined); }}
                  className="mt-2 w-full rounded-md border border-[var(--border-subtle)] bg-[var(--bg-surface)] p-2 text-sm" />
              </details>
            </div>
          </fieldset>

          <div className="flex justify-end gap-2">
            <Button
              type="button"
              variant="outline"
              size="sm"
              disabled={saveMutation.isPending}
              onClick={() => { setShowForm(false); setLocalPhotos([]); }}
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
            {list.length === 0 && !productsQuery.isError && (
              <TableRow>
                <TableCell colSpan={7} className="py-10 text-center text-[var(--text-secondary)]">
                  {productsQuery.isLoading ? 'Đang tải sản phẩm...' : 'Không có sản phẩm ở trạng thái này.'}
                </TableCell>
              </TableRow>
            )}
            {list.map((p) => (
              <TableRow key={p.MaSanPham}>
                <TableCell>
                  <ProductImage
                    mon={p}
                    className="h-10 w-10 rounded object-cover"
                    alt={p.TenSanPham}
                  />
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
                  <div className="inline-flex items-center gap-1.5">
                    <Button variant="outline" size="sm" onClick={() => openEdit(p)} disabled={saveMutation.isPending}>
                      <Pencil className="h-3.5 w-3.5" />
                      Sửa
                    </Button>
                    {p.TrangThaiKinhDoanh === 'Đang kinh doanh' && (
                      <Button
                        variant="destructive"
                        size="sm"
                        disabled={saveMutation.isPending || removeMutation.isPending || (showForm && editing?.MaSanPham === p.MaSanPham)}
                        onClick={() => {
                          removeMutation.reset();
                          setRemoving(p);
                        }}
                      >
                        <Trash2 className="h-3.5 w-3.5" />
                        Xóa món
                      </Button>
                    )}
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

      <ConfirmModal
        open={Boolean(removing)}
        title="Xóa món khỏi thực đơn"
        description={removing
          ? `Món “${removing.TenSanPham}” sẽ chuyển sang Ngừng kinh doanh. Bạn có thể mở bán lại trong danh sách Ngừng kinh doanh.`
          : ''}
        confirmLabel="Xóa món"
        isLoading={removeMutation.isPending}
        errorMessage={removeError?.message ?? removeMutation.error?.message}
        errorCode={removeError?.code}
        onConfirm={() => removing && removeMutation.mutate(removing.MaSanPham)}
        onCancel={() => {
          if (!removeMutation.isPending) setRemoving(null);
        }}
      />
    </div>
  );
}
