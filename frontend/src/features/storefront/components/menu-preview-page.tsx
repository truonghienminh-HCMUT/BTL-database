import './menu-preview-page.css';

import { useQuery } from '@tanstack/react-query';
import { ArrowRight, ChevronDown, Coffee, List } from 'lucide-react';
import * as React from 'react';
import { Link, useLocation, useSearchParams } from 'react-router-dom';

import { Button } from '../../../components/ui/button';
import { ErrorBanner } from '../../../components/ui/error-banner';
import { formatVnd } from '../../../lib/api-client';
import { SqlApiError } from '../../../types/api';
import type { DanhMucBanHang, LoaiSanPhamBanHang, Mon } from '../../../types/storefront.types';
import { getPublicCategories, getPublicMenu } from '../api/storefront-api';
import { ProductImage } from './product-image';
import { StorefrontHero } from './storefront-hero';
import { StorefrontVouchers } from './storefront-vouchers';

const pageSize = 12;

function getRootCategory(id: string, categories: Map<string, DanhMucBanHang>) {
  let category = categories.get(id);
  for (let depth = 0; category?.MaDanhMucCha && depth < categories.size; depth++) {
    const parent = categories.get(category.MaDanhMucCha);
    if (!parent) break;
    category = parent;
  }
  return category;
}

export function MenuPreviewPage() {
  const [searchParams, setSearchParams] = useSearchParams();
  const keyword = (searchParams.get('q') ?? '').trim().slice(0, 120);

  return (
    <MenuPreviewContent
      key={keyword}
      keyword={keyword}
      clearKeyword={() => {
        if (!searchParams.has('q')) return;
        const next = new URLSearchParams(searchParams);
        next.delete('q');
        setSearchParams(next, { replace: true });
      }}
    />
  );
}

function MenuPreviewContent({ keyword, clearKeyword }: { keyword: string; clearKeyword: () => void }) {
  const [selectedCategory, setSelectedCategory] = React.useState('');
  const [loaiSanPham, setLoaiSanPham] = React.useState<'' | LoaiSanPhamBanHang>('');
  const [trang, setTrang] = React.useState(1);
  const [categoriesOpen, setCategoriesOpen] = React.useState(false);
  const menuHeading = React.useRef<HTMLHeadingElement>(null);
  const categoryPanelId = React.useId();
  const location = useLocation();

  const categoriesQuery = useQuery({
    queryKey: ['public-categories'],
    queryFn: getPublicCategories,
  });
  const previewMenuQuery = useQuery({
    queryKey: ['public-menu', '', '', '', 1],
    queryFn: () => getPublicMenu({ Trang: 1, KichThuoc: pageSize }),
  });
  const menuQuery = useQuery({
    queryKey: ['public-menu', keyword, selectedCategory, loaiSanPham, trang],
    queryFn: () =>
      getPublicMenu({
        TuKhoa: keyword || undefined,
        MaDanhMuc: selectedCategory || undefined,
        LoaiSanPham: loaiSanPham || undefined,
        Trang: trang,
        KichThuoc: pageSize,
      }),
  });

  const categories = categoriesQuery.data ?? [];
  const categoryMap = new Map(categories.map((category) => [category.MaDanhMuc, category]));
  const rootCategories = categories.filter((category) => category.MaDanhMucCha === null);
  const categoryPreviews = new Map<string, Mon>();
  for (const product of previewMenuQuery.data?.DanhSach ?? []) {
    const root = getRootCategory(product.MaDanhMuc, categoryMap);
    if (root && product.HinhAnh.length && !categoryPreviews.has(root.MaDanhMuc)) {
      categoryPreviews.set(root.MaDanhMuc, product);
    }
  }
  const items = menuQuery.data?.DanhSach ?? [];
  const tongSo = menuQuery.data?.TongSo ?? 0;
  const totalPages = Math.max(1, Math.ceil(tongSo / pageSize));
  const filterActive = Boolean(selectedCategory || keyword || loaiSanPham);

  React.useEffect(() => {
    if (location.hash === '#thuc-don') {
      menuHeading.current?.focus({ preventScroll: true });
      menuHeading.current?.scrollIntoView({ block: 'start' });
    }
  }, [location.hash, location.key]);

  function chooseCategory(category: string) {
    setSelectedCategory(category);
    setTrang(1);
  }

  function clearFilters() {
    clearKeyword();
    setLoaiSanPham('');
    chooseCategory('');
  }

  function openCategory(category: string) {
    chooseCategory(category);
    setCategoriesOpen(false);
    requestAnimationFrame(() => {
      menuHeading.current?.focus({ preventScroll: true });
      menuHeading.current?.scrollIntoView({ block: 'start' });
    });
  }

  return (
    <div className="coffee-menu">
      <nav className="coffee-category-sidebar" aria-label="Danh mục sản phẩm">
        <div className="coffee-category-heading">
          <List size={19} aria-hidden="true" /> Danh mục sản phẩm
        </div>
        <button
          type="button"
          className="coffee-category-toggle"
          aria-controls={categoryPanelId}
          aria-expanded={categoriesOpen}
          onClick={() => setCategoriesOpen((open) => !open)}
        >
          <List size={19} aria-hidden="true" />
          <span>Danh mục sản phẩm</span>
          <ChevronDown size={18} aria-hidden="true" className="coffee-category-chevron" />
        </button>
        <div id={categoryPanelId} className="coffee-category-panel" data-open={categoriesOpen}>
          <ul className="coffee-category-list">
            <li>
              <button type="button" aria-pressed={!selectedCategory} onClick={() => openCategory('')}>
                <span className="coffee-category-thumbnail"><List size={15} aria-hidden="true" /></span>
                Tất cả món
              </button>
            </li>
            {rootCategories.map((category) => {
              const preview = categoryPreviews.get(category.MaDanhMuc);
              return (
                <li key={category.MaDanhMuc}>
                  <button
                    type="button"
                    aria-pressed={selectedCategory === category.MaDanhMuc}
                    onClick={() => openCategory(category.MaDanhMuc)}
                  >
                    {preview ? (
                      <ProductImage mon={preview} className="coffee-category-thumbnail" alt="" />
                    ) : (
                      <span className="coffee-category-thumbnail"><Coffee size={15} aria-hidden="true" /></span>
                    )}
                    {category.TenDanhMuc}
                  </button>
                </li>
              );
            })}
          </ul>
          {categoriesQuery.isPending && <p className="coffee-category-status" role="status">Đang tải danh mục...</p>}
          <ErrorBanner
            message={categoriesQuery.error?.message}
            code={categoriesQuery.error instanceof SqlApiError ? categoriesQuery.error.code : undefined}
          />
        </div>
      </nav>

      <StorefrontHero />
      <StorefrontVouchers />

      <section id="thuc-don" className="coffee-catalog" aria-labelledby="coffee-menu-title">
        <div className="coffee-catalog-heading">
          <div>
            <h2 id="coffee-menu-title" tabIndex={-1} ref={menuHeading}>
              {categoryMap.get(selectedCategory)?.TenDanhMuc ?? 'Thực đơn'}
            </h2>
            <p aria-live="polite" className="coffee-result-count">
              {menuQuery.isSuccess && (keyword ? `${tongSo} kết quả cho “${keyword}”` : `${tongSo} món`)}
            </p>
          </div>
          <div className="coffee-filters">
            {filterActive && <Button type="button" variant="ghost" onClick={clearFilters}>Xóa bộ lọc</Button>}
            <select
              className="coffee-type-select"
              aria-label="Loại sản phẩm"
              value={loaiSanPham}
              onChange={(event) => {
                setLoaiSanPham(event.target.value as '' | LoaiSanPhamBanHang);
                setTrang(1);
              }}
            >
              <option value="">Tất cả loại</option>
              <option value="Đồ uống">Đồ uống</option>
              <option value="Topping">Topping</option>
            </select>
          </div>
        </div>

        <ErrorBanner
          message={menuQuery.error?.message}
          code={menuQuery.error instanceof SqlApiError ? menuQuery.error.code : undefined}
        />

        {menuQuery.isPending ? (
          <p className="coffee-empty" role="status">Đang tải thực đơn...</p>
        ) : menuQuery.isSuccess && items.length === 0 ? (
          <div className="coffee-empty">
            <p>{filterActive ? 'Không tìm thấy món phù hợp.' : 'Hiện chưa có món nào trong thực đơn.'}</p>
          </div>
        ) : (
          <div className="coffee-product-grid">
            {items.map((mon) => {
              const availableVariants = mon.PhienBan.filter(
                (variant) => variant.TrangThaiKhaDung === 'Đang bán',
              );
              const minPrice = availableVariants.length > 0
                ? Math.min(...availableVariants.map((variant) => variant.GiaBanHienTai))
                : null;
              const href = `/products/${encodeURIComponent(mon.MaSanPham)}`;

              return (
                <article key={mon.MaSanPham} className="coffee-product-card">
                  <Link to={href} className="coffee-product-link" aria-label={`Xem ${mon.TenSanPham}`}>
                    <ProductImage mon={mon} className="coffee-product-image" />
                    <div className="coffee-product-copy">
                      <p className="coffee-product-category">{getRootCategory(mon.MaDanhMuc, categoryMap)?.TenDanhMuc ?? mon.LoaiSanPham}</p>
                      <h3>{mon.TenSanPham}</h3>
                      {mon.MoTa && <p className="coffee-product-description">{mon.MoTa}</p>}
                      <div className="coffee-product-action">
                        <span>
                          {minPrice === null
                            ? 'Chưa có phiên bản đang bán'
                            : `${availableVariants.length > 1 ? 'Từ ' : ''}${formatVnd(minPrice)}`}
                        </span>
                        <span className="coffee-product-arrow" aria-hidden="true">
                          <span>{minPrice === null ? 'Xem món' : 'Chọn món'}</span>
                          <ArrowRight size={16} />
                        </span>
                      </div>
                    </div>
                  </Link>
                </article>
              );
            })}
          </div>
        )}

        {totalPages > 1 && (
          <nav className="coffee-pagination" aria-label="Phân trang thực đơn">
            <Button variant="outline" disabled={trang <= 1} onClick={() => setTrang(trang - 1)}>
              Trang trước
            </Button>
            <span>Trang {trang} / {totalPages}</span>
            <Button variant="outline" disabled={trang >= totalPages} onClick={() => setTrang(trang + 1)}>
              Trang sau
            </Button>
          </nav>
        )}
      </section>
    </div>
  );
}
