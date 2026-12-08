import { FileQuestion } from 'lucide-react';
import { Link } from 'react-router-dom';

import { Button } from '../../../components/ui/button';

export function NotFoundPage() {
  return (
    <div className="mx-auto flex min-h-[60vh] max-w-md flex-col items-center justify-center gap-4 px-4 text-center">
      <div className="flex h-12 w-12 items-center justify-center rounded-full bg-[var(--bg-muted)] text-[var(--accent-primary)]">
        <FileQuestion className="h-6 w-6" />
      </div>
      <h1 className="text-2xl font-semibold tracking-tight">404 — Không tìm thấy trang</h1>
      <p className="text-sm text-[var(--text-secondary)]">
        Đường dẫn bạn truy cập không tồn tại hoặc đã bị thay đổi.
      </p>
      <Button asChild>
        <Link to="/">Về thực đơn</Link>
      </Button>
    </div>
  );
}
