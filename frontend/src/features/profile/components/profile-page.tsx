import { useMutation } from '@tanstack/react-query';
import { Save } from 'lucide-react';
import * as React from 'react';

import { Button } from '../../../components/ui/button';
import { ErrorBanner } from '../../../components/ui/error-banner';
import { Input } from '../../../components/ui/input';
import { SqlApiError } from '../../../types/api';
import { updateMe } from '../../auth/api/auth-api';
import { useAuth } from '../../auth/auth-context';

export function ProfilePage() {
  const { user, setUser } = useAuth();
  const [ho, setHo] = React.useState(user?.Ho ?? '');
  const [tenGoi, setTenGoi] = React.useState(user?.TenGoi ?? '');
  const [soDienThoai, setSoDienThoai] = React.useState(
    user?.SoDienThoai ?? '',
  );
  const [email, setEmail] = React.useState(user?.Email ?? '');
  const [savedNotice, setSavedNotice] = React.useState<string | null>(null);

  React.useEffect(() => {
    if (user) {
      setHo(user.Ho);
      setTenGoi(user.TenGoi);
      setSoDienThoai(user.SoDienThoai);
      setEmail(user.Email ?? '');
    }
  }, [user]);

  const mutation = useMutation({
    mutationFn: updateMe,
    onSuccess: (updated) => {
      setUser(updated);
      setSavedNotice('Đã cập nhật hồ sơ cá nhân.');
    },
  });

  function handleSubmit(e: React.FormEvent) {
    e.preventDefault();
    setSavedNotice(null);
    mutation.mutate({
      Ho: ho.trim(),
      TenGoi: tenGoi.trim(),
      SoDienThoai: soDienThoai.trim(),
      Email: email.trim() ? email.trim() : null,
    });
  }

  const apiError = mutation.error instanceof SqlApiError ? mutation.error : null;

  return (
    <div className="mx-auto max-w-lg space-y-6">
      <div className="border-b border-[var(--border-subtle)] pb-4">
        <h1 className="text-2xl font-semibold tracking-tight">Hồ sơ cá nhân</h1>
        <p className="text-sm text-[var(--text-secondary)]">
          Mã người dùng: <span className="font-mono">{user?.MaNguoiDung}</span>
        </p>
      </div>

      <form
        onSubmit={handleSubmit}
        className="space-y-4 rounded-lg border border-[var(--border-subtle)] bg-[var(--bg-card)] p-6"
      >
        <ErrorBanner
          message={apiError?.message ?? mutation.error?.message}
          code={apiError?.code}
        />

        {savedNotice && (
          <div className="rounded-md border border-[var(--accent-primary)]/40 bg-[var(--bg-muted)] px-3.5 py-2.5 text-sm">
            {savedNotice}
          </div>
        )}

        <div className="grid grid-cols-1 gap-3 sm:grid-cols-2">
          <div className="space-y-1">
            <label htmlFor="profile-ho" className="text-xs text-[var(--text-secondary)]">
              Họ
            </label>
            <Input
              id="profile-ho"
              value={ho}
              onChange={(e) => setHo(e.target.value)}
              required
            />
          </div>
          <div className="space-y-1">
            <label htmlFor="profile-ten" className="text-xs text-[var(--text-secondary)]">
              Tên gọi
            </label>
            <Input
              id="profile-ten"
              value={tenGoi}
              onChange={(e) => setTenGoi(e.target.value)}
              required
            />
          </div>
        </div>

        <div className="space-y-1">
          <label htmlFor="profile-phone" className="text-xs text-[var(--text-secondary)]">
            Số điện thoại
          </label>
          <Input
            id="profile-phone"
            value={soDienThoai}
            onChange={(e) => setSoDienThoai(e.target.value)}
            required
          />
        </div>

        <div className="space-y-1">
          <label htmlFor="profile-email" className="text-xs text-[var(--text-secondary)]">
            Email (để trống để xóa)
          </label>
          <Input
            id="profile-email"
            type="email"
            value={email}
            onChange={(e) => setEmail(e.target.value)}
          />
        </div>

        <Button type="submit" disabled={mutation.isPending}>
          <Save className="h-4 w-4" />
          {mutation.isPending ? 'Đang lưu...' : 'Lưu thay đổi'}
        </Button>
      </form>
    </div>
  );
}
