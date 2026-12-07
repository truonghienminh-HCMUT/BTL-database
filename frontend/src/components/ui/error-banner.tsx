import { AlertCircle } from 'lucide-react';

import { cn } from '../../lib/utils';

interface ErrorBannerProps {
  message: string | null | undefined;
  code?: number | string;
  className?: string;
}

export function ErrorBanner({ message, code, className }: ErrorBannerProps) {
  if (!message) {
    return null;
  }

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
        {code !== undefined && code !== 0 && (
          <p className="text-xs opacity-80">Mã lỗi SQL: {code}</p>
        )}
      </div>
    </div>
  );
}
