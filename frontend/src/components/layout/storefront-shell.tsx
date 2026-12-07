import { Coffee, LayoutDashboard } from 'lucide-react';
import * as React from 'react';
import { Link } from 'react-router-dom';

import { Button } from '../ui/button';

interface StorefrontShellProps {
  children: React.ReactNode;
}

export function StorefrontShell({ children }: StorefrontShellProps) {
  return (
    <div className="flex min-h-screen flex-col bg-[var(--bg-surface)] text-[var(--text-primary)]">
      <header className="sticky top-0 z-40 border-b border-[var(--border-subtle)] bg-[var(--bg-card)]/95 backdrop-blur-xs">
        <div className="mx-auto flex h-16 max-w-7xl items-center justify-between px-4 sm:px-6 lg:px-8">
          <Link to="/" className="flex items-center gap-2 font-semibold">
            <Coffee className="h-5 w-5 text-[var(--accent-primary)]" />
            <span>Cà Phê BTL2</span>
          </Link>

          <nav className="flex items-center gap-4">
            <Link
              to="/"
              className="text-sm font-medium text-[var(--text-secondary)] hover:text-[var(--text-primary)]"
            >
              Thực đơn
            </Link>
            <Button asChild variant="outline" size="sm">
              <Link to="/admin/variants">
                <LayoutDashboard className="h-4 w-4" />
                Quản trị
              </Link>
            </Button>
          </nav>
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
