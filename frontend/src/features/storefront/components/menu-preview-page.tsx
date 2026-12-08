import { useQuery } from '@tanstack/react-query';
import { Coffee, Search } from 'lucide-react';
import * as React from 'react';
import { Link } from 'react-router-dom';

import { Badge } from '../../../components/ui/badge';
import { Button } from '../../../components/ui/button';
import { ErrorBanner } from '../../../components/ui/error-banner';
import { Input } from '../../../components/ui/input';
import { formatVnd } from '../../../lib/api-client';
import { SqlApiError } from '../../../types/api';
import type { LoaiSanPhamBanHang, Mon } from '../../../types/storefront.types';
import { getPublicCategories, getPublicMenu } from '../api/storefront-api';

function ProductThumbnail({ mon }: { mon: Mon }) {
  const [imgError, setImgError] = React.useState(false);
  const src = mon.HinhAnh[0];

  if (!src || imgError) {
    return (
      <div className="flex h-40 w-full items-center justify-center rounded-md bg-[var(--bg-muted)]">
        <Coffee className="h-10 w-10 text-[var(--accent-primary)]/60" />
      </div>
    );
  }

  return (
    <img
      src={src}
      alt={mon.TenSanPham}
      onError={() => setImgError(true)}
      className="h-40 w-full rounded-md object-cover"
    />
  );
}

export function MenuPreviewPage() {
  const [searchInput, setSearchInput] = React.useState('');
  const [tuKhoa, setTuKhoa] = React.useState('');
  const [selectedCategory, setSelectedCategory] = React.useState('');
  const [loaiSanPham, setLoaiSanPham] = React.useState<'' | LoaiSanPhamBanHang>(
    '',
  );
  const [trang, setTrang] = React.useState(1);
  const kichThuoc = 12;

  const categoriesQuery = useQuery({
    queryKey: ['public-categories'],
    queryFn: getPublicCategories,
  });

  const menuQuery = useQuery({
    queryKey: ['public-menu', tuKhoa, selectedCategory, loaiSanPham, trang],
    queryFn: () =>
      getPublicMenu({
        TuKhoa: tuKhoa || undefined,
        MaDanhMuc: selectedCategory || undefined,
        LoaiSanPham: loaiSanPham || undefined,
        Trang: trang,
        KichThuoc: kichThuoc,
      }),
  });

  const categories = categoriesQuery.data ?? [];
  const categoryMap = React.useMemo(
    () => new Map(categories.map((c) => [c.MaDanhMuc, c.TenDanhMuc])),
    [categories],
  );

  const apiError = menuQuery.error instanceof SqlApiError ? menuQuery.error : null;
  const items = menuQuery.data?.DanhSach ?? [];
  const tongSo = menuQuery.data?.TongSo ?? 0;
  const totalPages = Math.max(1, Math.ceil(tongSo / kichThuoc));

  function handleSearchSubmit(e: React.FormEvent) {
    e.preventDefault();
    setTuKhoa(searchInput.trim());
    setTrang(1);
  }

  return (
    <div className="space-y-8">
      <section className="space-y-2 border-b border-[var(--border-subtle)] pb-6">
        <h1 className="text-3xl font-semibold tracking-tight">
          Thực đơn cà phê
        </h1>
        <p className="text-sm text-[var(--text-secondary)]">
          Chọn đồ uống và topping yêu thích. Giao hàng nội thành TP. Hồ Chí Minh với phí cố định 15.000 đ.
        </p>
      </section>

      <section className="space-y-4">
        <form
          onSubmit={handleSearchSubmit}
          className="flex flex-col gap-3 sm:flex-row"
        >
          <div className="relative flex-1">
            <Search className="pointer-events-none absolute left-3 top-1/2 h-4 w-4 -translate-y-1/2 text-[var(--text-secondary)]" />
            <Input
              value={searchInput}
              onChange={(e) => setSearchInput(e.target.value)}
              placeholder="Tìm theo tên món hoặc tên phiên bản..."
              className="pl-9"
            />
          </div>
          <div className="flex flex-wrap gap-2">
            {(['', 'Đồ uống', 'Topping'] as const).map((type) => (
              <Button
                key={type || 'all'}
                type="button"
                variant={loaiSanPham === type ? 'default' : 'outline'}
                size="sm"
                onClick={() => {
                  setLoaiSanPham(type);
                  setTrang(1);
                }}
              >
                {type || 'Tất cả loại'}
              </Button>
            ))}
            <Button type="submit" size="sm">
              Tìm kiếm
            </Button>
          </div>
        </form>

        <div className="flex flex-wrap gap-2">
          <Button
            type="button"
            size="sm"
            variant={selectedCategory === '' ? 'default' : 'outline'}
            onClick={() => {
              setSelectedCategory('');
              setTrang(1);
            }}
          >
            Tất cả danh mục
          </Button>
          {categories.map((cat) => (
            <Button
              key={cat.MaDanhMuc}
              type="button"
              size="sm"
              variant={selectedCategory === cat.MaDanhMuc ? 'default' : 'outline'}
              onClick={() => {
                setSelectedCategory(cat.MaDanhMuc);
                setTrang(1);
              }}
            >
              {cat.TenDanhMuc}
            </Button>
          ))}
        </div>
      </section>

      <ErrorBanner
        message={apiError?.message ?? menuQuery.error?.message}
        code={apiError?.code}
      />

      {menuQuery.isLoading ? (
        <p className="py-12 text-center text-sm text-[var(--text-secondary)]">
          Đang tải thực đơn từ máy chủ...
        </p>
      ) : items.length === 0 ? (
        <p className="py-12 text-center text-sm text-[var(--text-secondary)]">
          Không có sản phẩm nào khớp bộ lọc.
        </p>
      ) : (
        <>
          <div className="grid grid-cols-1 gap-5 sm:grid-cols-2 lg:grid-cols-3">
            {items.map((mon) => {
              const availableVariants = mon.PhienBan.filter(
                (v) => v.TrangThaiKhaDung === 'Đang bán',
              );
              const pricePool =
                availableVariants.length > 0 ? availableVariants : mon.PhienBan;
              const minPrice =
                pricePool.length > 0
                  ? Math.min(...pricePool.map((v) => v.GiaBanHienTai))
                  : null;

              return (
                <article
                  key={mon.MaSanPham}
                  className="flex flex-col justify-between gap-4 rounded-lg border border-[var(--border-subtle)] bg-[var(--bg-card)] p-4"
                >
                  <div className="space-y-3">
                    <ProductThumbnail mon={mon} />
                    <div className="flex items-start justify-between gap-2">
                      <h2 className="min-w-0 font-semibold leading-snug">
                        {mon.TenSanPham}
                      </h2>
                      <Badge variant="secondary">
                        {categoryMap.get(mon.MaDanhMuc) ?? mon.MaDanhMuc}
                      </Badge>
                    </div>
                    {mon.MoTa && (
                      <p className="line-clamp-2 text-sm text-[var(--text-secondary)]">
                        {mon.MoTa}
                      </p>
                    )}
                    <div className="flex items-center gap-2 text-xs text-[var(--text-secondary)]">
                      <span>{mon.LoaiSanPham}</span>
                      <span>({mon.PhienBan.length} phiên bản)</span>
                    </div>
                  </div>

                  <div className="flex items-center justify-between border-t border-[var(--border-subtle)] pt-3">
                    <div className="text-base font-semibold tabular-nums text-[var(--accent-primary)]">
                      {minPrice !== null ? `Từ ${formatVnd(minPrice)}` : 'Liên hệ'}
                    </div>
                    <Button asChild size="sm">
                      <Link to={`/products/${encodeURIComponent(mon.MaSanPham)}`}>
                        Chọn món
                      </Link>
                    </Button>
                  </div>
                </article>
              );
            })}
          </div>

          {totalPages > 1 && (
            <div className="flex items-center justify-center gap-3 pt-4">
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
        </>
      )}
    </div>
  );
}
