import { useQuery } from '@tanstack/react-query';
import {
  Coffee,
  LayoutDashboard,
  LogOut,
  MapPin,
  ReceiptText,
  Search,
  ShoppingCart,
  Truck,
  User,
} from 'lucide-react';
import * as React from 'react';
import { Link, NavLink, useNavigate, useSearchParams } from 'react-router-dom';

import { useAuth } from '../../features/auth/auth-context';
import { getCart } from '../../features/cart/api/cart-api';
import { cn } from '../../lib/utils';
import { Button } from '../ui/button';

interface StorefrontShellProps {
  children: React.ReactNode;
  home?: boolean;
}

export function StorefrontShell({ children, home = false }: StorefrontShellProps) {
  const { user, isCustomer, isAdmin, logout } = useAuth();
  const navigate = useNavigate();
  const [searchParams] = useSearchParams();
  const keyword = home ? searchParams.get('q') ?? '' : '';

  const cartQuery = useQuery({
    queryKey: ['cart'],
    queryFn: getCart,
    enabled: isCustomer,
  });

  const cartItemCount = React.useMemo(() => {
    const items = cartQuery.data?.DanhSach ?? [];
    return items
      .filter((item) => item.STTDongMuaKem === null)
      .reduce((sum, item) => sum + item.SoLuong, 0);
  }, [cartQuery.data]);

  async function handleLogout() {
    await logout();
    navigate('/', { replace: true });
  }

  function handleSearch(event: React.FormEvent<HTMLFormElement>) {
    event.preventDefault();
    const term = String(new FormData(event.currentTarget).get('q') ?? '').trim();
    const params = new URLSearchParams();
    if (term) params.set('q', term);
    navigate({ pathname: '/', search: params.toString(), hash: '#thuc-don' });
  }

  return (
    <div className="storefront-theme flex min-h-screen flex-col bg-[var(--bg-surface)] text-[var(--text-primary)]">
      <header className="sticky top-0 z-40 border-b border-[var(--border-subtle)] bg-[var(--bg-card)]">
        <div className="storefront-masthead mx-auto max-w-[94rem] px-4 sm:px-6 lg:px-8">
          <Link to="/" aria-label="Anh Bảy Coffee, trang chủ" className="flex w-fit items-center gap-2 text-[var(--storefront-espresso)] sm:gap-3">
            <span className="storefront-brand-mark grid size-10 shrink-0 place-items-center rounded-xl bg-[var(--bg-muted)] text-[var(--accent-primary)] sm:size-12">
              <Coffee className="size-[18px]" aria-hidden="true" />
            </span>
            <span className="storefront-wordmark font-[family-name:var(--storefront-display)] text-lg font-bold tracking-tight sm:text-2xl">
              Anh Bảy <span>Coffee</span>
            </span>
          </Link>

          <form key={keyword} role="search" className="storefront-masthead-search" onSubmit={handleSearch}>
            <input
              type="search"
              name="q"
              aria-label="Tìm theo tên món hoặc phiên bản"
              maxLength={120}
              defaultValue={keyword}
              placeholder="Tìm món hoặc size"
            />
            <button type="submit" aria-label="Tìm món">
              <Search size={19} aria-hidden="true" />
            </button>
          </form>

          <div className="storefront-masthead-actions flex shrink-0 items-center justify-self-end gap-1 sm:gap-2">
            {(isCustomer || !user) && (
              <Button asChild className="storefront-cart-button h-10 rounded-full px-2.5 sm:px-4">
                <Link
                  to="/cart"
                  aria-label={cartItemCount > 0 ? `Giỏ hàng, ${cartItemCount} món` : 'Giỏ hàng'}
                >
                  <ShoppingCart className="h-4 w-4" aria-hidden="true" />
                  <span className="hidden sm:inline">Giỏ hàng</span>
                  {cartItemCount > 0 && (
                    <span className="inline-flex h-5 min-w-5 items-center justify-center rounded-full bg-[var(--storefront-cart-badge)] px-1 text-xs font-bold text-[var(--storefront-espresso)]">
                      {cartItemCount}
                    </span>
                  )}
                </Link>
              </Button>
            )}

            {user ? (
              <>
                {isCustomer && (
                  <Button asChild variant="ghost" size="sm" className="storefront-header-button">
                    <Link to="/profile" aria-label="Hồ sơ">
                      <User className="h-4 w-4" />
                      <span className="hidden max-w-[10rem] truncate lg:inline">
                        {user.Ho} {user.TenGoi}
                      </span>
                    </Link>
                  </Button>
                )}
                {isAdmin && (
                  <Button asChild variant="outline" size="sm" className="storefront-header-button">
                    <Link to="/admin/variants" aria-label="Quản trị">
                      <LayoutDashboard className="h-4 w-4" />
                      <span className="hidden lg:inline">Quản trị</span>
                    </Link>
                  </Button>
                )}
                <Button variant="ghost" size="sm" className="storefront-header-button" onClick={handleLogout} aria-label="Đăng xuất">
                  <LogOut className="h-4 w-4" />
                </Button>
              </>
            ) : (
              <>
                <Button asChild variant="ghost" size="sm" className="storefront-header-button">
                  <Link to="/login" aria-label="Đăng nhập">
                    <User className="size-4 sm:hidden" aria-hidden="true" />
                    <span className="hidden sm:inline">Đăng nhập</span>
                  </Link>
                </Button>
                <Button asChild variant="outline" size="sm" className="storefront-header-button hidden sm:inline-flex">
                  <Link to="/register">Đăng ký</Link>
                </Button>
              </>
            )}
          </div>
        </div>
      </header>

      <div className="storefront-service-strip">
        <div className="mx-auto flex max-w-[94rem] flex-wrap items-center justify-between gap-x-6 gap-y-2 px-4 py-2 sm:px-6 lg:px-8">
          <nav aria-label="Điều hướng chính" className="storefront-top-links">
            <Link to="/#thuc-don"><Coffee size={16} aria-hidden="true" /> Thực đơn</Link>
            {isCustomer && (
              <>
                <NavLink to="/orders"><ReceiptText size={16} aria-hidden="true" /> Đơn của tôi</NavLink>
                <NavLink to="/addresses"><MapPin size={16} aria-hidden="true" /> Sổ địa chỉ</NavLink>
              </>
            )}
          </nav>
          <span className="storefront-service-delivery">
            <Truck size={17} aria-hidden="true" /> Giao hàng tại TP. Hồ Chí Minh
          </span>
        </div>
      </div>

      <main className={cn('mx-auto w-full flex-1 px-4 sm:px-6 lg:px-8', home ? 'max-w-[94rem] pb-10' : 'max-w-7xl py-8')}>
        {children}
      </main>

      <footer className="border-t border-[var(--storefront-header-line)] bg-[var(--storefront-espresso)] py-6 text-[var(--storefront-cream)]">
        <div className="mx-auto flex max-w-7xl flex-wrap items-center justify-between gap-4 px-4 sm:px-6 lg:px-8">
          <Link to="/" className="font-[family-name:var(--storefront-display)] text-xl font-bold">Anh Bảy Coffee</Link>
          <nav aria-label="Liên kết cuối trang" className="flex gap-5 text-sm text-[var(--storefront-header-muted)]">
            <Link to="/" className="hover:text-[var(--storefront-cream)]">Thực đơn</Link>
            {isCustomer && <Link to="/orders" className="hover:text-[var(--storefront-cream)]">Đơn của tôi</Link>}
            {(isCustomer || !user) && <Link to="/cart" className="hover:text-[var(--storefront-cream)]">Giỏ hàng</Link>}
          </nav>
        </div>
      </footer>
    </div>
  );
}
