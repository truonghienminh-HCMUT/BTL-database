import { useQuery } from '@tanstack/react-query';
import {
  Coffee,
  LayoutDashboard,
  LogOut,
  MapPin,
  ReceiptText,
  ShoppingCart,
  User,
} from 'lucide-react';
import * as React from 'react';
import { Link, NavLink, useNavigate } from 'react-router-dom';

import { useAuth } from '../../features/auth/auth-context';
import { getCart } from '../../features/cart/api/cart-api';
import { cn } from '../../lib/utils';
import { Button } from '../ui/button';

interface StorefrontShellProps {
  children: React.ReactNode;
}

export function StorefrontShell({ children }: StorefrontShellProps) {
  const { user, isCustomer, isAdmin, logout } = useAuth();
  const navigate = useNavigate();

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

  return (
    <div className="flex min-h-screen flex-col bg-[var(--bg-surface)] text-[var(--text-primary)]">
      <header className="sticky top-0 z-40 border-b border-[var(--border-subtle)] bg-[var(--bg-card)]/95 backdrop-blur-xs">
        <div className="mx-auto flex h-16 max-w-7xl items-center justify-between gap-4 px-4 sm:px-6 lg:px-8">
          <div className="flex items-center gap-6">
            <Link to="/" className="flex items-center gap-2 font-semibold">
              <Coffee className="h-5 w-5 text-[var(--accent-primary)]" />
              <span>Cà Phê BTL2</span>
            </Link>

            <nav className="hidden items-center gap-4 md:flex">
              <NavLink
                to="/"
                end
                className={({ isActive }) =>
                  cn(
                    'text-sm font-medium transition-colors',
                    isActive
                      ? 'text-[var(--accent-primary)]'
                      : 'text-[var(--text-secondary)] hover:text-[var(--text-primary)]',
                  )
                }
              >
                Thực đơn
              </NavLink>
              {isCustomer && (
                <>
                  <NavLink
                    to="/orders"
                    className={({ isActive }) =>
                      cn(
                        'flex items-center gap-1.5 text-sm font-medium transition-colors',
                        isActive
                          ? 'text-[var(--accent-primary)]'
                          : 'text-[var(--text-secondary)] hover:text-[var(--text-primary)]',
                      )
                    }
                  >
                    <ReceiptText className="h-4 w-4" />
                    Đơn của tôi
                  </NavLink>
                  <NavLink
                    to="/addresses"
                    className={({ isActive }) =>
                      cn(
                        'flex items-center gap-1.5 text-sm font-medium transition-colors',
                        isActive
                          ? 'text-[var(--accent-primary)]'
                          : 'text-[var(--text-secondary)] hover:text-[var(--text-primary)]',
                      )
                    }
                  >
                    <MapPin className="h-4 w-4" />
                    Sổ địa chỉ
                  </NavLink>
                </>
              )}
            </nav>
          </div>

          <div className="flex items-center gap-2">
            {isCustomer && (
              <Button asChild variant="outline" size="sm">
                <Link to="/cart" className="relative">
                  <ShoppingCart className="h-4 w-4" />
                  <span className="hidden sm:inline">Giỏ hàng</span>
                  {cartItemCount > 0 && (
                    <span className="ml-1 inline-flex h-5 min-w-5 items-center justify-center rounded-full bg-[var(--accent-primary)] px-1.5 text-xs font-medium text-[var(--accent-foreground)]">
                      {cartItemCount}
                    </span>
                  )}
                </Link>
              </Button>
            )}

            {user ? (
              <>
                {isCustomer && (
                  <Button asChild variant="ghost" size="sm">
                    <Link to="/profile">
                      <User className="h-4 w-4" />
                      <span className="hidden sm:inline">
                        {user.Ho} {user.TenGoi}
                      </span>
                    </Link>
                  </Button>
                )}
                {isAdmin && (
                  <Button asChild variant="outline" size="sm">
                    <Link to="/admin/variants">
                      <LayoutDashboard className="h-4 w-4" />
                      <span className="hidden sm:inline">Quản trị</span>
                    </Link>
                  </Button>
                )}
                <Button variant="ghost" size="sm" onClick={handleLogout} title="Đăng xuất">
                  <LogOut className="h-4 w-4" />
                </Button>
              </>
            ) : (
              <>
                <Button asChild variant="ghost" size="sm">
                  <Link to="/login">Đăng nhập</Link>
                </Button>
                <Button asChild size="sm">
                  <Link to="/register">Đăng ký</Link>
                </Button>
              </>
            )}
          </div>
        </div>
      </header>

      <main className="mx-auto w-full max-w-7xl flex-1 px-4 py-8 sm:px-6 lg:px-8">
        {children}
      </main>

      <footer className="border-t border-[var(--border-subtle)] bg-[var(--bg-card)] py-6">
        <div className="mx-auto max-w-7xl px-4 text-sm text-[var(--text-secondary)] sm:px-6 lg:px-8">
          Hệ thống quản lý quán cà phê — CO2013
        </div>
      </footer>
    </div>
  );
}
