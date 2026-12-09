import { useMutation } from '@tanstack/react-query';
import { ReceiptText } from 'lucide-react';
import * as React from 'react';
import { Link } from 'react-router-dom';

import { Button } from '../../../components/ui/button';
import { ErrorBanner } from '../../../components/ui/error-banner';
import { Input } from '../../../components/ui/input';
import { formatVnd } from '../../../lib/api-client';
import { SqlApiError } from '../../../types/api';
import { getOrderRefund } from '../api/reports-api';

function mapNegativeRefundCode(code: number | string | undefined): string | null {
  const numeric = Number(code);
  if (numeric === -1) {
    return 'Mã đơn hàng trống hoặc không tồn tại';
  }
  if (numeric === -2) {
    return 'Đơn hàng chưa ở trạng thái Đã hủy, không thể hoàn tiền';
  }
  if (numeric === -3) {
    return 'Đơn hàng còn giao dịch đang chờ kết quả';
  }
  return null;
}

export function RefundCheckCard() {
  const [maDonHang, setMaDonHang] = React.useState('');

  const mutation = useMutation({
    mutationFn: (id: string) => getOrderRefund(id),
  });

  const handleSubmit = (event: React.FormEvent<HTMLFormElement>) => {
    event.preventDefault();
    mutation.mutate(maDonHang.trim());
  };

  const apiError = mutation.error instanceof SqlApiError ? mutation.error : null;
  const amount = mutation.data?.SoTienConPhaiHoan;

  let resolvedError: string | null = null;
  if (apiError) {
    resolvedError =
      mapNegativeRefundCode(apiError.code) ?? apiError.message;
  } else if (mutation.error) {
    resolvedError = mutation.error.message;
  } else if (amount !== undefined && amount < 0) {
    resolvedError =
      mapNegativeRefundCode(amount) ??
      mutation.data?.ThongBao ??
      'Không thể tính số tiền hoàn.';
  }

  return (
    <section className="max-w-2xl space-y-4 rounded-xl border border-[var(--border-subtle)] bg-[var(--bg-card)] p-5">
      <div className="flex items-center gap-2">
        <ReceiptText className="h-5 w-5 text-[var(--accent-primary)]" />
        <div>
          <h2 className="text-lg font-semibold">Đối soát số tiền còn phải hoàn</h2>
        </div>
      </div>

      <form onSubmit={handleSubmit} className="flex flex-wrap items-end gap-3">
        <div className="min-w-44 flex-1 space-y-1">
          <label
            htmlFor="refund-ma-don-hang"
            className="text-xs text-[var(--text-secondary)]"
          >
            Mã đơn hàng
          </label>
          <Input
            id="refund-ma-don-hang"
            value={maDonHang}
            onChange={(e) => setMaDonHang(e.target.value)}
            placeholder="VD: DH0001"
            maxLength={20}
            required
          />
        </div>

        <Button type="submit" disabled={mutation.isPending || !maDonHang.trim()}>
          {mutation.isPending ? 'Đang kiểm tra...' : 'Kiểm tra hoàn tiền'}
        </Button>
      </form>

      <ErrorBanner message={resolvedError} />

      {mutation.isSuccess && amount !== undefined && amount >= 0 && (
        <div className="rounded-md border border-[var(--border-subtle)] bg-[var(--bg-surface)] p-4">
          <div className="flex items-center justify-between gap-2">
            <span className="text-sm text-[var(--text-secondary)]">
              Số tiền còn phải hoàn
            </span>
            <span className="text-lg font-semibold tabular-nums text-[var(--accent-primary)]">
              {formatVnd(amount)}
            </span>
          </div>
          {mutation.variables && (
            <Link to={`/admin/orders/${encodeURIComponent(mutation.variables)}`}
              className="mt-2 inline-block text-sm text-[var(--accent-primary)] underline underline-offset-2">
              Xem đơn {mutation.variables}
            </Link>
          )}
        </div>
      )}
    </section>
  );
}
