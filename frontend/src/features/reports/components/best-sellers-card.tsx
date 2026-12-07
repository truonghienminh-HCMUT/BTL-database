import { useMutation } from '@tanstack/react-query';
import { BarChart3 } from 'lucide-react';
import * as React from 'react';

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
import {
  Table,
  TableBody,
  TableCell,
  TableHead,
  TableHeader,
  TableRow,
} from '../../../components/ui/table';
import { formatVnd } from '../../../lib/api-client';
import { SqlApiError } from '../../../types/api';
import type { BestSellersParams } from '../../../types/report.types';
import type { DanhMuc } from '../../../types/variant.types';
import { getBestSellers } from '../api/reports-api';

interface BestSellersCardProps {
  categories: DanhMuc[];
}

const ALL_VALUE = '__ALL__';

export function BestSellersCard({ categories }: BestSellersCardProps) {
  const [tuNgay, setTuNgay] = React.useState('');
  const [denNgay, setDenNgay] = React.useState('');
  const [maDanhMuc, setMaDanhMuc] = React.useState('');
  const [soLuongToiThieu, setSoLuongToiThieu] = React.useState('1');

  const mutation = useMutation({
    mutationFn: (params: BestSellersParams) => getBestSellers(params),
  });

  const handleSubmit = (event: React.FormEvent<HTMLFormElement>) => {
    event.preventDefault();
    mutation.mutate({
      TuNgay: tuNgay || undefined,
      DenNgay: denNgay || undefined,
      MaDanhMuc: maDanhMuc || undefined,
      SoLuongToiThieu: soLuongToiThieu.trim() || undefined,
    });
  };

  const apiError = mutation.error instanceof SqlApiError ? mutation.error : null;
  const rows = mutation.data ?? [];

  return (
    <section className="space-y-4 rounded-lg border border-[var(--border-subtle)] bg-[var(--bg-card)] p-5">
      <div className="flex items-center gap-2">
        <BarChart3 className="h-5 w-5 text-[var(--accent-primary)]" />
        <div>
          <h2 className="text-lg font-semibold">Thống kê sản phẩm bán chạy</h2>
          <p className="text-xs text-[var(--text-secondary)]">
            Gọi thủ tục sp_ThongKeBanChay (lọc khoảng ngày, danh mục cha/con, ngưỡng HAVING)
          </p>
        </div>
      </div>

      <form
        onSubmit={handleSubmit}
        className="grid grid-cols-1 gap-3 sm:grid-cols-2 lg:grid-cols-5"
      >
        <div className="space-y-1">
          <label
            htmlFor="report-tu-ngay"
            className="text-xs text-[var(--text-secondary)]"
          >
            Từ ngày
          </label>
          <Input
            id="report-tu-ngay"
            type="date"
            value={tuNgay}
            onChange={(e) => setTuNgay(e.target.value)}
          />
        </div>

        <div className="space-y-1">
          <label
            htmlFor="report-den-ngay"
            className="text-xs text-[var(--text-secondary)]"
          >
            Đến ngày
          </label>
          <Input
            id="report-den-ngay"
            type="date"
            value={denNgay}
            onChange={(e) => setDenNgay(e.target.value)}
          />
        </div>

        <div className="space-y-1">
          <label className="text-xs text-[var(--text-secondary)]">
            Danh mục
          </label>
          <Select
            value={maDanhMuc || ALL_VALUE}
            onValueChange={(value) =>
              setMaDanhMuc(value === ALL_VALUE ? '' : value)
            }
          >
            <SelectTrigger>
              <SelectValue placeholder="Tất cả danh mục" />
            </SelectTrigger>
            <SelectContent>
              <SelectItem value={ALL_VALUE}>Tất cả danh mục</SelectItem>
              {categories.map((cat) => (
                <SelectItem key={cat.MaDanhMuc} value={cat.MaDanhMuc}>
                  {cat.MaDanhMucCha ? `└ ${cat.TenDanhMuc}` : cat.TenDanhMuc}
                </SelectItem>
              ))}
            </SelectContent>
          </Select>
        </div>

        <div className="space-y-1">
          <label
            htmlFor="report-so-luong-toi-thieu"
            className="text-xs text-[var(--text-secondary)]"
          >
            Số lượng tối thiểu
          </label>
          <Input
            id="report-so-luong-toi-thieu"
            type="number"
            min={0}
            value={soLuongToiThieu}
            onChange={(e) => setSoLuongToiThieu(e.target.value)}
          />
        </div>

        <div className="flex items-end">
          <Button type="submit" className="w-full" disabled={mutation.isPending}>
            {mutation.isPending ? 'Đang thống kê...' : 'Thống kê'}
          </Button>
        </div>
      </form>

      <ErrorBanner
        message={apiError?.message ?? mutation.error?.message}
        code={apiError?.code}
      />

      {mutation.isSuccess && (
        <div className="rounded-md border border-[var(--border-subtle)]">
          <Table>
            <TableHeader>
              <TableRow>
                <TableHead>Hạng</TableHead>
                <TableHead>Mã SP</TableHead>
                <TableHead>Tên sản phẩm</TableHead>
                <TableHead>Danh mục</TableHead>
                <TableHead>Loại</TableHead>
                <TableHead className="text-right">Số đơn</TableHead>
                <TableHead className="text-right">Tổng SL</TableHead>
                <TableHead className="text-right">Doanh thu</TableHead>
                <TableHead className="text-right">Đơn giá BQ</TableHead>
              </TableRow>
            </TableHeader>
            <TableBody>
              {rows.length === 0 ? (
                <TableRow>
                  <TableCell
                    colSpan={9}
                    className="py-8 text-center text-[var(--text-secondary)]"
                  >
                    Không có sản phẩm nào đạt điều kiện thống kê
                  </TableCell>
                </TableRow>
              ) : (
                rows.map((row) => (
                  <TableRow key={row.MaSanPham}>
                    <TableCell className="font-medium tabular-nums">
                      #{row.XepHang}
                    </TableCell>
                    <TableCell className="font-mono text-xs">
                      {row.MaSanPham}
                    </TableCell>
                    <TableCell className="font-medium">
                      {row.TenSanPham}
                    </TableCell>
                    <TableCell>{row.TenDanhMuc}</TableCell>
                    <TableCell>{row.LoaiSanPham}</TableCell>
                    <TableCell className="text-right tabular-nums">
                      {row.SoDon}
                    </TableCell>
                    <TableCell className="text-right tabular-nums">
                      {row.TongSoLuong}
                    </TableCell>
                    <TableCell className="text-right font-medium tabular-nums">
                      {formatVnd(row.DoanhThu)}
                    </TableCell>
                    <TableCell className="text-right tabular-nums">
                      {formatVnd(row.DonGiaBinhQuan)}
                    </TableCell>
                  </TableRow>
                ))
              )}
            </TableBody>
          </Table>
        </div>
      )}
    </section>
  );
}
