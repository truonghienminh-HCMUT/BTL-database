import { ShieldAlert } from 'lucide-react';
import { Link } from 'react-router-dom';

import { Button } from '../../../components/ui/button';

export function ForbiddenPage() {
  return (
    <div className="mx-auto flex min-h-[60vh] max-w-md flex-col items-center justify-center gap-4 px-4 text-center">
      <div className="flex h-12 w-12 items-center justify-center rounded-full bg-[var(--danger)]/10 text-[var(--danger)]">
        <ShieldAlert className="h-6 w-6" />
      </div>
      <h1 className="text-2xl font-semibold tracking-tight">403 — Không có quyền truy cập</h1>
      <p className="text-sm text-[var(--text-secondary)]">
        Tài khoản hiện tại không có quyền vào trang này hoặc đã bị khóa.
      </p>
      <div className="flex gap-3">
        <Button asChild variant="outline">
          <Link to="/">Về trang chủ</Link>
        </Button>
        <Button asChild>
          <Link to="/login">Đăng nhập tài khoản khác</Link>
        </Button>
      </div>
    </div>
  );
}
