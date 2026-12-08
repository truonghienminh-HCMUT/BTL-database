import { AlertCircle } from 'lucide-react';

import { cn } from '../../lib/utils';

interface ErrorBannerProps {
  message: string | null | undefined;
  code?: number | string;
  className?: string;
}

function formatErrorCodeLabel(code: number | string | undefined): string | null {
  if (code === undefined || code === null || code === '' || code === 0) {
    return null;
  }
  const numeric = Number(code);
  if (!Number.isNaN(numeric)) {
    if (numeric < 0) {
      return null;
    }
    if (numeric >= 51000 && numeric <= 55999) {
      return `Mã lỗi SQL: ${numeric}`;
    }
    if (numeric >= 57000 && numeric <= 57012) {
      return `Mã nghiệp vụ: ${numeric}`;
    }
  }
  return `Mã lỗi: ${code}`;
}

export function ErrorBanner({ message, code, className }: ErrorBannerProps) {
  if (!message) {
    return null;
  }

  const codeLabel = formatErrorCodeLabel(code);

  return (
    <div
      role="alert"
      className={cn(
        'flex items-start gap-2.5 rounded-md border border-[var(--danger)]/40 bg-[var(--danger)]/10 px-3.5 py-2.5 text-sm text-[var(--danger)]',
        className,
      )}
    >
      <AlertCircle className="mt-0.5 h-4 w-4 shrink-0" />
      <div className="min-w-0 flex-1 space-y-0.5">
        <p className="break-words font-medium">{message}</p>
        {codeLabel && <p className="text-xs opacity-80">{codeLabel}</p>}
      </div>
    </div>
  );
}
