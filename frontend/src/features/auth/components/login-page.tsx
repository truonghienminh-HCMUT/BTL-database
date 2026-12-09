import { LogIn } from 'lucide-react';
import * as React from 'react';
import { Link, useLocation, useNavigate, useSearchParams } from 'react-router-dom';

import { Button } from '../../../components/ui/button';
import { ErrorBanner } from '../../../components/ui/error-banner';
import { Input } from '../../../components/ui/input';
import { SqlApiError } from '../../../types/api';
import { useAuth } from '../auth-context';
import { StorefrontAuthLayout } from './storefront-auth-layout';

interface LocationState {
  from?: { pathname: string; search?: string };
  registeredMessage?: string;
  sessionExpired?: boolean;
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
  const [error, setError] = React.useState<string | null>(null);

  const redirectQuery = searchParams.get('redirect');
  const fromPath = state?.from
    ? `${state.from.pathname}${state.from.search ?? ''}`
    : redirectQuery;

  async function handleSubmit(e: React.FormEvent) {
    e.preventDefault();
    setError(null);

    if (!tenDangNhap.trim()) {
      setError('Vui lòng nhập tên đăng nhập.');
      return;
    }
    if (!matKhau) {
      setError('Vui lòng nhập mật khẩu.');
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
      setError(err instanceof SqlApiError ? err.message : 'Không thể đăng nhập lúc này. Vui lòng thử lại.');
    } finally {
      setIsSubmitting(false);
    }
  }

  return (
    <StorefrontAuthLayout title="Đăng nhập" description="Đăng nhập để đặt món và theo dõi đơn hàng.">
      <div>
        {state?.registeredMessage && (
          <div className="mb-4 rounded-md border border-[var(--accent-primary)]/40 bg-[var(--bg-muted)] px-3.5 py-2.5 text-sm text-[var(--text-primary)]">
            {state.registeredMessage}
          </div>
        )}

        <form noValidate onSubmit={handleSubmit} className="space-y-4">
          <ErrorBanner message={error ?? (state?.sessionExpired ? 'Phiên đăng nhập đã hết hiệu lực. Vui lòng đăng nhập lại.' : null)} />

          <div className="space-y-1">
            <label htmlFor="login-username" className="text-xs font-medium text-[var(--text-secondary)]">
              Tên đăng nhập
            </label>
            <Input
              id="login-username"
              autoComplete="username"
              value={tenDangNhap}
              onChange={(e) => { setTenDangNhap(e.target.value); setError(null); }}
              placeholder="Nhập tên đăng nhập"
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
              onChange={(e) => { setMatKhau(e.target.value); setError(null); }}
              placeholder="Nhập mật khẩu"
              required
            />
          </div>

          <Button type="submit" size="lg" className="w-full rounded-full" disabled={isSubmitting}>
            <LogIn className="h-4 w-4" />
            {isSubmitting ? 'Đang đăng nhập...' : 'Đăng nhập'}
          </Button>
        </form>

        {import.meta.env.DEV && (
          <details className="mt-5 border-t border-[var(--border-subtle)] pt-4">
            <summary className="cursor-pointer text-sm font-medium text-[var(--text-secondary)]">
              Tài khoản mẫu
            </summary>
            <div className="mt-3 flex flex-wrap gap-2">
              {DEMO_HINTS.map((hint) => (
                <button
                  key={hint.username}
                  type="button"
                  onClick={() => { setTenDangNhap(hint.username); setError(null); }}
                  className="rounded-md border border-[var(--border-subtle)] bg-[var(--bg-surface)] px-2.5 py-1 text-xs text-[var(--text-primary)] hover:bg-[var(--bg-muted)]"
                >
                  {hint.label}
                </button>
              ))}
            </div>
          </details>
        )}

        <p className="mt-5 text-center text-sm text-[var(--text-secondary)]">
          Chưa có tài khoản?{' '}
          <Link to="/register" className="font-medium text-[var(--accent-primary)] hover:underline">
            Đăng ký ngay
          </Link>
        </p>
      </div>
    </StorefrontAuthLayout>
  );
}
