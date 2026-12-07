import { BarChart3, Coffee, Package, Store } from 'lucide-react';
import * as React from 'react';
import { Link, NavLink } from 'react-router-dom';

import { cn } from '../../lib/utils';
import { Button } from '../ui/button';

interface DashboardShellProps {
  children: React.ReactNode;
}

const navItems = [
  {
    to: '/admin/variants',
    label: 'Phiên bản sản phẩm',
    icon: Package,
  },
  {
    to: '/admin/reports',
    label: 'Thống kê & Xếp hạng',
    icon: BarChart3,
  },
];

export function DashboardShell({ children }: DashboardShellProps) {
  return (
    <div className="flex min-h-screen bg-[var(--bg-surface)] text-[var(--text-primary)]">
      <aside className="hidden w-64 shrink-0 border-r border-[var(--border-subtle)] bg-[var(--bg-card)] md:flex md:flex-col">
        <div className="flex h-16 items-center gap-2 border-b border-[var(--border-subtle)] px-6 font-semibold">
          <Coffee className="h-5 w-5 text-[var(--accent-primary)]" />
          <span>Quản trị Cà Phê</span>
        </div>

        <nav className="flex-1 space-y-1 p-4">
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
                <Icon className="h-4 w-4" />
                <span>{item.label}</span>
              </NavLink>
            );
          })}
        </nav>

        <div className="border-t border-[var(--border-subtle)] p-4">
          <Button asChild variant="outline" className="w-full justify-start">
            <Link to="/">
              <Store className="h-4 w-4" />
              Về trang bán hàng
            </Link>
          </Button>
        </div>
      </aside>

      <div className="flex min-w-0 flex-1 flex-col">
        <header className="flex h-16 items-center justify-between border-b border-[var(--border-subtle)] bg-[var(--bg-card)] px-6 md:hidden">
          <Link to="/" className="flex items-center gap-2 font-semibold">
            <Coffee className="h-5 w-5 text-[var(--accent-primary)]" />
            <span>Quản trị</span>
          </Link>
          <Button asChild variant="outline" size="sm">
            <Link to="/">Cửa hàng</Link>
          </Button>
        </header>

        <main className="mx-auto w-full max-w-7xl flex-1 p-6">{children}</main>
      </div>
    </div>
  );
}
