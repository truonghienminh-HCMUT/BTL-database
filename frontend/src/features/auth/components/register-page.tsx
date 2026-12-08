import { UserPlus } from 'lucide-react';
import * as React from 'react';
import { Link, useNavigate } from 'react-router-dom';

import { Button } from '../../../components/ui/button';
import { ErrorBanner } from '../../../components/ui/error-banner';
import { Input } from '../../../components/ui/input';
import { SqlApiError } from '../../../types/api';
import { registerApi } from '../api/auth-api';
import { StorefrontAuthLayout } from './storefront-auth-layout';

export function RegisterPage() {
  const navigate = useNavigate();
  const [tenDangNhap, setTenDangNhap] = React.useState('');
  const [matKhau, setMatKhau] = React.useState('');
  const [ho, setHo] = React.useState('');
  const [tenGoi, setTenGoi] = React.useState('');
  const [soDienThoai, setSoDienThoai] = React.useState('');
  const [email, setEmail] = React.useState('');
  const [isSubmitting, setIsSubmitting] = React.useState(false);
  const [error, setError] = React.useState<{
    message: string;
    code?: number | string;
  } | null>(null);

  async function handleSubmit(e: React.FormEvent) {
    e.preventDefault();
    setError(null);

    if (matKhau.length < 8) {
      setError({ message: 'Mật khẩu phải có tối thiểu 8 ký tự.' });
      return;
    }

    setIsSubmitting(true);
    try {
      await registerApi({
        TenDangNhap: tenDangNhap.trim(),
        MatKhau: matKhau,
        Ho: ho.trim(),
        TenGoi: tenGoi.trim(),
        SoDienThoai: soDienThoai.trim(),
        Email: email.trim() ? email.trim() : null,
      });

      navigate('/login', {
        replace: true,
        state: {
          registeredMessage: 'Đăng ký thành công. Vui lòng đăng nhập để tiếp tục.',
        },
      });
    } catch (err) {
      if (err instanceof SqlApiError) {
        setError({ message: err.message, code: err.code });
      } else if (err instanceof Error) {
        setError({ message: err.message });
      } else {
        setError({ message: 'Đăng ký thất bại.' });
      }
    } finally {
      setIsSubmitting(false);
    }
  }

  return (
    <StorefrontAuthLayout title="Tạo tài khoản" description="Lưu địa chỉ nhận hàng và theo dõi đơn đặt món.">
      <div>
        <form onSubmit={handleSubmit} className="space-y-4">
          <ErrorBanner message={error?.message} code={error?.code} />

          <div className="space-y-1">
            <label htmlFor="reg-username" className="text-xs font-medium text-[var(--text-secondary)]">
              Tên đăng nhập
            </label>
            <Input
              id="reg-username"
              autoComplete="username"
              value={tenDangNhap}
              onChange={(e) => setTenDangNhap(e.target.value)}
              required
            />
          </div>

          <div className="space-y-1">
            <label htmlFor="reg-password" className="text-xs font-medium text-[var(--text-secondary)]">
              Mật khẩu (tối thiểu 8 ký tự)
            </label>
            <Input
              id="reg-password"
              type="password"
              autoComplete="new-password"
              value={matKhau}
              onChange={(e) => setMatKhau(e.target.value)}
              minLength={8}
              required
            />
          </div>

          <div className="grid grid-cols-1 gap-3 sm:grid-cols-2">
            <div className="space-y-1">
              <label htmlFor="reg-ho" className="text-xs font-medium text-[var(--text-secondary)]">
                Họ
              </label>
              <Input
                id="reg-ho"
              autoComplete="family-name"
                value={ho}
                onChange={(e) => setHo(e.target.value)}
                required
              />
            </div>

            <div className="space-y-1">
              <label htmlFor="reg-ten" className="text-xs font-medium text-[var(--text-secondary)]">
                Tên gọi
              </label>
              <Input
                id="reg-ten"
              autoComplete="given-name"
                value={tenGoi}
                onChange={(e) => setTenGoi(e.target.value)}
                required
              />
            </div>
          </div>

          <div className="space-y-1">
            <label htmlFor="reg-phone" className="text-xs font-medium text-[var(--text-secondary)]">
              Số điện thoại
            </label>
            <Input
              id="reg-phone"
              type="tel"
              autoComplete="tel"
              value={soDienThoai}
              onChange={(e) => setSoDienThoai(e.target.value)}
              required
            />
          </div>

          <div className="space-y-1">
            <label htmlFor="reg-email" className="text-xs font-medium text-[var(--text-secondary)]">
              Email (không bắt buộc)
            </label>
            <Input
              id="reg-email"
              type="email"
              autoComplete="email"
              value={email}
              onChange={(e) => setEmail(e.target.value)}
            />
          </div>

          <Button type="submit" size="lg" className="w-full rounded-full" disabled={isSubmitting}>
            <UserPlus className="h-4 w-4" />
            {isSubmitting ? 'Đang đăng ký...' : 'Đăng ký'}
          </Button>
        </form>

        <p className="mt-5 text-center text-sm text-[var(--text-secondary)]">
          Đã có tài khoản?{' '}
          <Link to="/login" className="font-medium text-[var(--accent-primary)] hover:underline">
            Đăng nhập
          </Link>
        </p>
      </div>
    </StorefrontAuthLayout>
  );
}
