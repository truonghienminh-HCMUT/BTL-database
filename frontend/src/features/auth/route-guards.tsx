import * as React from 'react';
import { Navigate, useLocation } from 'react-router-dom';

import type { VaiTro } from '../../types/auth.types';
import { useAuth } from './auth-context';
import { ForbiddenPage } from './components/forbidden-page';

export function RequireAuth({ children }: { children: React.ReactNode }) {
  const { user, isLoading } = useAuth();
  const location = useLocation();

  if (isLoading) {
    return (
      <div className="flex min-h-[50vh] items-center justify-center text-sm text-[var(--text-secondary)]">
        Đang kiểm tra phiên đăng nhập...
      </div>
    );
  }

  if (!user) {
    return <Navigate to="/login" state={{ from: location }} replace />;
  }

  return <>{children}</>;
}

export function RequireRole({
  role,
  children,
}: {
  role: VaiTro;
  children: React.ReactNode;
}) {
  const { user, isLoading } = useAuth();
  const location = useLocation();

  if (isLoading) {
    return (
      <div className="flex min-h-[50vh] items-center justify-center text-sm text-[var(--text-secondary)]">
        Đang kiểm tra quyền truy cập...
      </div>
    );
  }

  if (!user) {
    return <Navigate to="/login" state={{ from: location }} replace />;
  }

  if (!user.VaiTro.includes(role)) {
    return <ForbiddenPage />;
  }

  return <>{children}</>;
}
