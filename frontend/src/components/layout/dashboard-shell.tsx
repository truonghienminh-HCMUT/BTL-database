import {
  BarChart3,
  FolderTree,
  LogOut,
  MessageSquare,
  Package,
  ReceiptText,
  Store,
  Tag,
  Truck,
  Users,
  UtensilsCrossed,
} from 'lucide-react';
import * as React from 'react';
import { Link, NavLink, useNavigate } from 'react-router-dom';

import { useAuth } from '../../features/auth/auth-context';
import { cn } from '../../lib/utils';
import { Button } from '../ui/button';
import { BrandMark } from './brand-mark';

interface DashboardShellProps {
  children: React.ReactNode;
}

const navItems = [
  { to: '/admin/counter', label: 'Đặt món tại quán', icon: UtensilsCrossed },
  { to: '/admin/orders', label: 'Đơn hàng', icon: ReceiptText },
  { to: '/admin/variants', label: 'Phiên bản sản phẩm', icon: Package },
  { to: '/admin/products', label: 'Sản phẩm', icon: Store },
  { to: '/admin/categories', label: 'Danh mục', icon: FolderTree },
  { to: '/admin/discounts', label: 'Mã giảm giá', icon: Tag },
  { to: '/admin/shipping', label: 'Đơn vị giao hàng', icon: Truck },
  { to: '/admin/reviews', label: 'Đánh giá', icon: MessageSquare },
  { to: '/admin/accounts', label: 'Tài khoản', icon: Users },
  { to: '/admin/reports', label: 'Báo cáo & Thống kê', icon: BarChart3 },
];

export function DashboardShell({ children }: DashboardShellProps) {
  const { user, logout } = useAuth();
  const navigate = useNavigate();

  async function handleLogout() {
    await logout();
    navigate('/login', { replace: true });
  }

  return (
    <div className="flex min-h-screen bg-[var(--bg-surface)] text-[var(--text-primary)]">
      <aside className="hidden w-64 shrink-0 border-r border-[var(--border-subtle)] bg-[var(--bg-card)] lg:flex lg:flex-col">
        <div className="flex h-16 items-center gap-2 border-b border-[var(--border-subtle)] px-6 font-semibold">
          <BrandMark className="size-9" />
          <span className="leading-tight">
            <span className="block">Anh Bảy Coffee</span>
            <span className="block text-xs font-normal text-[var(--text-secondary)]">Quản trị</span>
          </span>
        </div>

        <nav className="flex-1 space-y-1 overflow-y-auto p-3">
          {navItems.map((item) => {
            const Icon = item.icon;
            return (
              <NavLink
                key={item.to}
                to={item.to}
                className={({ isActive }) =>
                  cn(
                    'flex items-center gap-3 rounded-md px-3 py-2 text-sm font-medium transition-colors',
                    isActive
                      ? 'bg-[var(--accent-primary)] text-[var(--accent-foreground)]'
                      : 'text-[var(--text-secondary)] hover:bg-[var(--bg-muted)] hover:text-[var(--text-primary)]',
                  )
                }
              >
                <Icon className="h-4 w-4 shrink-0" />
                <span>{item.label}</span>
              </NavLink>
            );
          })}
        </nav>

        <div className="space-y-2 border-t border-[var(--border-subtle)] p-4">
          {user && (
            <div className="rounded-md bg-[var(--bg-muted)] px-3 py-2 text-xs">
              <p className="font-medium text-[var(--text-primary)]">
                {user.Ho} {user.TenGoi}
              </p>
              <p className="text-[var(--text-secondary)]">{user.MaNguoiDung}</p>
            </div>
          )}
          <Button asChild variant="outline" className="w-full justify-start" size="sm">
            <Link to="/">
              <Store className="h-4 w-4" />
              Về cửa hàng
            </Link>
          </Button>
          <Button
            variant="ghost"
            className="w-full justify-start text-[var(--danger)] hover:text-[var(--danger)]"
            size="sm"
            onClick={handleLogout}
          >
            <LogOut className="h-4 w-4" />
            Đăng xuất
          </Button>
        </div>
      </aside>

      <div className="flex min-w-0 flex-1 flex-col">
        <header className="flex h-16 items-center justify-between gap-3 border-b border-[var(--border-subtle)] bg-[var(--bg-card)] px-4 lg:hidden">
          <div className="flex items-center gap-2 font-semibold">
            <BrandMark className="size-7" />
            <span>Quản trị</span>
          </div>
          <div className="flex items-center gap-2 overflow-x-auto">
            {navItems.slice(0, 4).map((item) => (
              <NavLink
                key={item.to}
                to={item.to}
                className={({ isActive }) =>
                  cn(
                    'whitespace-nowrap rounded-md px-2.5 py-1.5 text-xs font-medium',
                    isActive
                      ? 'bg-[var(--accent-primary)] text-[var(--accent-foreground)]'
                      : 'text-[var(--text-secondary)] hover:bg-[var(--bg-muted)]',
                  )
                }
              >
                {item.label}
              </NavLink>
            ))}
            <Button variant="ghost" size="sm" onClick={handleLogout}>
              <LogOut className="h-4 w-4" />
            </Button>
          </div>
        </header>

        <main className="mx-auto w-full max-w-7xl flex-1 p-4 sm:p-6 lg:p-8">
          {children}
        </main>
      </div>
    </div>
  );
}
