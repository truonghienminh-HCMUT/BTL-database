import { Coffee, LogIn } from 'lucide-react';
import * as React from 'react';
import { Link, useLocation, useNavigate, useSearchParams } from 'react-router-dom';

import { Button } from '../../../components/ui/button';
import { ErrorBanner } from '../../../components/ui/error-banner';
import { Input } from '../../../components/ui/input';
import { SqlApiError } from '../../../types/api';
import { useAuth } from '../auth-context';

interface LocationState {
  from?: { pathname: string; search?: string };
  registeredMessage?: string;
}

const DEMO_HINTS = [
  { username: 'demo_nd001', label: 'Khách hàng (demo_nd001)' },
  { username: 'demo_nd010', label: 'Quản trị viên (demo_nd010)' },
  { username: 'demo_nd009', label: 'Kiêm 2 vai trò (demo_nd009)' },
];

export function LoginPage() {
  const { login } = useAuth();
  const navigate = useNavigate();
  const location = useLocation();
  const [searchParams] = useSearchParams();
  const state = (location.state as LocationState | null) ?? null;

  const [tenDangNhap, setTenDangNhap] = React.useState('');
  const [matKhau, setMatKhau] = React.useState('');
  const [isSubmitting, setIsSubmitting] = React.useState(false);
  const [error, setError] = React.useState<{
    message: string;
    code?: number | string;
  } | null>(null);

  const redirectQuery = searchParams.get('redirect');
  const fromPath = state?.from
    ? `${state.from.pathname}${state.from.search ?? ''}`
    : redirectQuery;

  async function handleSubmit(e: React.FormEvent) {
    e.preventDefault();
    setError(null);

    if (!tenDangNhap.trim() || !matKhau) {
      setError({ message: 'Vui lòng nhập đầy đủ tên đăng nhập và mật khẩu.' });
      return;
    }

    setIsSubmitting(true);
    try {
      const profile = await login({
        TenDangNhap: tenDangNhap.trim(),
        MatKhau: matKhau,
      });

      if (fromPath && fromPath.startsWith('/') && !fromPath.startsWith('/login')) {
        navigate(fromPath, { replace: true });
      } else if (
        profile.VaiTro.includes('QuanTriVien') &&
        !profile.VaiTro.includes('KhachHang')
      ) {
        navigate('/admin/variants', { replace: true });
      } else {
        navigate('/', { replace: true });
      }
    } catch (err) {
      if (err instanceof SqlApiError) {
        setError({ message: err.message, code: err.code });
      } else if (err instanceof Error) {
        setError({ message: err.message });
      } else {
        setError({ message: 'Đăng nhập thất bại.' });
      }
    } finally {
      setIsSubmitting(false);
    }
  }

  return (
    <div className="mx-auto flex max-w-md flex-col gap-6 py-8">
      <div className="space-y-2 text-center">
        <div className="mx-auto flex h-11 w-11 items-center justify-center rounded-full bg-[var(--bg-muted)]">
          <Coffee className="h-5 w-5 text-[var(--accent-primary)]" />
        </div>
        <h1 className="text-2xl font-semibold tracking-tight">Đăng nhập</h1>
        <p className="text-sm text-[var(--text-secondary)]">
          Đăng nhập để đặt hàng, theo dõi đơn hoặc truy cập khu vực quản trị.
        </p>
      </div>

      <div className="rounded-lg border border-[var(--border-subtle)] bg-[var(--bg-card)] p-6">
        {state?.registeredMessage && (
          <div className="mb-4 rounded-md border border-[var(--accent-primary)]/40 bg-[var(--bg-muted)] px-3.5 py-2.5 text-sm text-[var(--text-primary)]">
            {state.registeredMessage}
          </div>
        )}

        <form onSubmit={handleSubmit} className="space-y-4">
          <ErrorBanner message={error?.message} code={error?.code} />

          <div className="space-y-1">
            <label htmlFor="login-username" className="text-xs font-medium text-[var(--text-secondary)]">
              Tên đăng nhập
            </label>
            <Input
              id="login-username"
              autoComplete="username"
              value={tenDangNhap}
              onChange={(e) => setTenDangNhap(e.target.value)}
              placeholder="Ví dụ: demo_nd001"
              required
            />
          </div>

          <div className="space-y-1">
            <label htmlFor="login-password" className="text-xs font-medium text-[var(--text-secondary)]">
              Mật khẩu
            </label>
            <Input
              id="login-password"
              type="password"
              autoComplete="current-password"
              value={matKhau}
              onChange={(e) => setMatKhau(e.target.value)}
              placeholder="Nhập mật khẩu"
              required
            />
          </div>

          <Button type="submit" className="w-full" disabled={isSubmitting}>
            <LogIn className="h-4 w-4" />
            {isSubmitting ? 'Đang đăng nhập...' : 'Đăng nhập'}
          </Button>
        </form>

        {import.meta.env.DEV && (
          <div className="mt-5 border-t border-[var(--border-subtle)] pt-4">
            <p className="mb-2 text-xs text-[var(--text-secondary)]">
              Điền nhanh tên đăng nhập mẫu (dùng mật khẩu đã seed):
            </p>
            <div className="flex flex-wrap gap-2">
              {DEMO_HINTS.map((hint) => (
                <button
                  key={hint.username}
                  type="button"
                  onClick={() => setTenDangNhap(hint.username)}
                  className="rounded-md border border-[var(--border-subtle)] bg-[var(--bg-surface)] px-2.5 py-1 text-xs text-[var(--text-primary)] hover:bg-[var(--bg-muted)]"
                >
                  {hint.label}
                </button>
              ))}
            </div>
          </div>
        )}

        <p className="mt-5 text-center text-sm text-[var(--text-secondary)]">
          Chưa có tài khoản?{' '}
          <Link to="/register" className="font-medium text-[var(--accent-primary)] hover:underline">
            Đăng ký ngay
          </Link>
        </p>
      </div>
    </div>
  );
}
