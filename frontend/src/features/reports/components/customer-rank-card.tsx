import { useMutation } from '@tanstack/react-query';
import { Award } from 'lucide-react';
import * as React from 'react';

import { Badge } from '../../../components/ui/badge';
import { Button } from '../../../components/ui/button';
import { ErrorBanner } from '../../../components/ui/error-banner';
import { Input } from '../../../components/ui/input';
import {
  Select,
  SelectContent,
  SelectItem,
  SelectTrigger,
  SelectValue,
} from '../../../components/ui/select';
import { SqlApiError } from '../../../types/api';
import type { KhachHang } from '../../../types/report.types';
import { getCustomerRank } from '../api/reports-api';

interface CustomerRankCardProps {
  customers: KhachHang[];
}

export function CustomerRankCard({ customers }: CustomerRankCardProps) {
  const [maKhachHang, setMaKhachHang] = React.useState('');
  const [nam, setNam] = React.useState(String(new Date().getFullYear()));
  const [validationError, setValidationError] = React.useState<string | null>(
    null,
  );

  const mutation = useMutation({
    mutationFn: ({ id, year }: { id: string; year: number }) =>
      getCustomerRank(id, year),
  });

  const handleSubmit = (event: React.FormEvent<HTMLFormElement>) => {
    event.preventDefault();
    setValidationError(null);

    if (!maKhachHang) {
      setValidationError('Vui lòng chọn khách hàng.');
      return;
    }

    const parsedYear = Number(nam);
    if (!Number.isInteger(parsedYear) || nam.trim().length !== 4) {
      setValidationError('Năm phải là số nguyên có 4 chữ số.');
      return;
    }

    mutation.mutate({ id: maKhachHang, year: parsedYear });
  };

  const apiError = mutation.error instanceof SqlApiError ? mutation.error : null;
  const rawResult = mutation.data?.XepHang;
  const isSqlTextError = Boolean(rawResult && rawResult.startsWith('LỖI:'));

  return (
    <section className="space-y-4 rounded-lg border border-[var(--border-subtle)] bg-[var(--bg-card)] p-5">
      <div className="flex items-center gap-2">
        <Award className="h-5 w-5 text-[var(--accent-primary)]" />
        <div>
          <h2 className="text-lg font-semibold">Xếp hạng khách hàng</h2>
          <p className="text-xs text-[var(--text-secondary)]">
            Gọi hàm fn_XepHangKhachHang(@MaKhachHang, @Nam)
          </p>
        </div>
      </div>

      <form onSubmit={handleSubmit} className="space-y-3">
        <div className="space-y-1">
          <label className="text-xs text-[var(--text-secondary)]">
            Khách hàng
          </label>
          <Select value={maKhachHang} onValueChange={setMaKhachHang}>
            <SelectTrigger>
              <SelectValue placeholder="Chọn khách hàng" />
            </SelectTrigger>
            <SelectContent>
              {customers.map((kh) => (
                <SelectItem key={kh.MaNguoiDung} value={kh.MaNguoiDung}>
                  {kh.MaNguoiDung} — {kh.Ho} {kh.TenGoi}
                </SelectItem>
              ))}
            </SelectContent>
          </Select>
        </div>

        <div className="space-y-1">
          <label
            htmlFor="rank-nam"
            className="text-xs text-[var(--text-secondary)]"
          >
            Năm
          </label>
          <Input
            id="rank-nam"
            type="number"
            min={2000}
            max={2100}
            value={nam}
            onChange={(e) => setNam(e.target.value)}
            placeholder="2026"
          />
        </div>

        <Button type="submit" className="w-full" disabled={mutation.isPending}>
          {mutation.isPending ? 'Đang tra cứu...' : 'Xem xếp hạng'}
        </Button>
      </form>

      <ErrorBanner
        message={
          validationError ?? apiError?.message ?? mutation.error?.message
        }
        code={apiError?.code}
      />

      {mutation.isSuccess && rawResult && (
        <div className="rounded-md border border-[var(--border-subtle)] bg-[var(--bg-surface)] p-4">
          {isSqlTextError ? (
            <p className="text-sm font-medium text-[var(--danger)]">
              {rawResult}
            </p>
          ) : (
            <div className="flex items-center justify-between gap-2">
              <span className="text-sm text-[var(--text-secondary)]">
                Hạng năm {nam}:
              </span>
              <Badge
                variant={rawResult === 'Chưa có đơn' ? 'secondary' : 'default'}
                className="px-3 py-1 text-sm"
              >
                {rawResult}
              </Badge>
            </div>
          )}
        </div>
      )}
    </section>
  );
}
