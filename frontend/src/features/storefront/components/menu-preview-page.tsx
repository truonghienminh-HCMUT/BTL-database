import { useQuery } from '@tanstack/react-query';
import { Coffee } from 'lucide-react';
import * as React from 'react';

import { Badge } from '../../../components/ui/badge';
import { Button } from '../../../components/ui/button';
import { ErrorBanner } from '../../../components/ui/error-banner';
import { formatVnd } from '../../../lib/api-client';
import { SqlApiError } from '../../../types/api';
import { getCategories, getVariants } from '../../variants/api/variants-api';

export function MenuPreviewPage() {
  const [selectedCategory, setSelectedCategory] = React.useState('');

  const categoriesQuery = useQuery({
    queryKey: ['categories'],
    queryFn: getCategories,
  });

  const menuQuery = useQuery({
    queryKey: ['storefront-menu', selectedCategory],
    queryFn: () =>
      getVariants({
        MaDanhMuc: selectedCategory || undefined,
        TrangThaiKhaDung: 'Đang bán',
        SapXepTheo: 'Ten',
        Chieu: 'ASC',
      }),
  });

  const apiError = menuQuery.error instanceof SqlApiError ? menuQuery.error : null;
  const items = menuQuery.data ?? [];

  return (
    <div className="space-y-8">
      <section className="space-y-2 border-b border-[var(--border-subtle)] pb-6">
        <h1 className="text-3xl font-semibold tracking-tight">
          Thực đơn cà phê
        </h1>
        <p className="max-w-2xl text-sm text-[var(--text-secondary)]">
          Danh sách các phiên bản đồ uống và topping đang mở bán, đồng bộ trực tiếp từ cơ sở dữ liệu SQL Server.
        </p>
      </section>

      <div className="flex flex-wrap items-center gap-2">
        <Button
          type="button"
          size="sm"
          variant={selectedCategory === '' ? 'default' : 'outline'}
          onClick={() => setSelectedCategory('')}
        >
          Tất cả
        </Button>
        {(categoriesQuery.data ?? []).map((cat) => (
          <Button
            key={cat.MaDanhMuc}
            type="button"
            size="sm"
            variant={selectedCategory === cat.MaDanhMuc ? 'default' : 'outline'}
            onClick={() => setSelectedCategory(cat.MaDanhMuc)}
          >
            {cat.TenDanhMuc}
          </Button>
        ))}
      </div>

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
          Không có phiên bản nào đang mở bán trong danh mục này.
        </p>
      ) : (
        <div className="grid grid-cols-1 gap-4 sm:grid-cols-2 lg:grid-cols-3">
          {items.map((item) => (
            <article
              key={item.MaPhienBan}
              className="flex flex-col justify-between gap-4 rounded-lg border border-[var(--border-subtle)] bg-[var(--bg-card)] p-5"
            >
              <div className="space-y-2">
                <div className="flex items-start justify-between gap-2">
                  <div className="flex items-center gap-2">
                    <Coffee className="h-4 w-4 shrink-0 text-[var(--accent-primary)]" />
                    <h2 className="font-semibold leading-snug">
                      {item.TenSanPham}
                    </h2>
                  </div>
                  <Badge variant="secondary">{item.TenDanhMuc}</Badge>
                </div>

                <p className="text-sm text-[var(--text-secondary)]">
                  Phiên bản: {item.TenPhienBan}
                  {item.DungTichMl !== null ? ` (${item.DungTichMl} ml)` : ''}
                  {item.KhoiLuongG !== null ? ` (${item.KhoiLuongG} g)` : ''}
                </p>
              </div>

              <div className="flex items-center justify-between border-t border-[var(--border-subtle)] pt-3">
                <span className="font-mono text-xs text-[var(--text-secondary)]">
                  {item.MaPhienBan}
                </span>
                <span className="text-base font-semibold tabular-nums text-[var(--accent-primary)]">
                  {formatVnd(item.GiaBanHienTai)}
                </span>
              </div>
            </article>
          ))}
        </div>
      )}
    </div>
  );
}
