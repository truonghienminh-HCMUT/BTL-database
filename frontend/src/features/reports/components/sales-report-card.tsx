import { useQuery } from '@tanstack/react-query';
import { ArrowUpRight } from 'lucide-react';
import * as React from 'react';
import { Link } from 'react-router-dom';

import { Button } from '../../../components/ui/button';
import { ErrorBanner } from '../../../components/ui/error-banner';
import { Input } from '../../../components/ui/input';
import {
  Table,
  TableBody,
  TableCell,
  TableHead,
  TableHeader,
  TableRow,
} from '../../../components/ui/table';
import { formatDateTime, formatVnd } from '../../../lib/api-client';
import type { BaoCaoBanHang, ChiSoBaoCao } from '../../../types/admin.types';
import { SqlApiError } from '../../../types/api';
import { getSalesReport, getSalesReportDetail } from '../api/reports-api';

function todayIso(): string {
  return new Intl.DateTimeFormat('sv-SE', {
    timeZone: 'Asia/Ho_Chi_Minh', year: 'numeric', month: '2-digit', day: '2-digit',
  }).format(new Date());
}

function monthStartIso(): string {
  return todayIso().slice(0, 8) + '01';
}

const ORDER_METRICS: {
  key: ChiSoBaoCao;
  label: string;
  isMoney?: boolean;
}[] = [
  { key: 'TongKhachTra', label: 'Tổng khách trả', isMoney: true },
  { key: 'DoanhThuTienMon', label: 'Doanh thu tiền món', isMoney: true },
  { key: 'SoDonHoanTat', label: 'Đơn hoàn tất' },
  { key: 'SoDonDaHuy', label: 'Đơn đã hủy' },
];

const SHIPPING = { key: 'PhiGiaoKhachTra', label: 'Phí giao khách trả', isMoney: true } as const;

const TX_METRICS: {
  key: ChiSoBaoCao;
  label: string;
  isMoney?: boolean;
}[] = [
  { key: 'TongTienMatTaiQuan', label: 'Tiền mặt tại quán', isMoney: true },
  { key: 'TongUngCODDaNhan', label: 'Tiền ứng COD', isMoney: true },
  {
    key: 'TongThuTrucTuyenMoPhong',
    label: 'Thu trực tuyến (mô phỏng)',
    isMoney: true,
  },
  {
    key: 'TongHoanTrucTuyenMoPhong',
    label: 'Hoàn trực tuyến (mô phỏng)',
    isMoney: true,
  },
];

export function SalesReportCard() {
  const [tuNgay, setTuNgay] = React.useState(monthStartIso);
  const [denNgay, setDenNgay] = React.useState(todayIso);
  const [applied, setApplied] = React.useState({
    tuNgay: monthStartIso(),
    denNgay: todayIso(),
  });
  const [validationError, setValidationError] = React.useState<string | null>(
    null,
  );
  const [selectedMetric, setSelectedMetric] =
    React.useState<ChiSoBaoCao | null>(null);
  const [detailPage, setDetailPage] = React.useState(1);

  const reportQuery = useQuery({
    queryKey: ['sales-report', applied.tuNgay, applied.denNgay],
    queryFn: () => getSalesReport(applied.tuNgay, applied.denNgay),
  });

  const detailQuery = useQuery({
    queryKey: [
      'sales-report-detail',
      applied.tuNgay,
      applied.denNgay,
      selectedMetric,
      detailPage,
    ],
    queryFn: () =>
      getSalesReportDetail({
        TuNgay: applied.tuNgay,
        DenNgay: applied.denNgay,
        ChiSo: selectedMetric!,
        Trang: detailPage,
        KichThuoc: 10,
      }),
    enabled: Boolean(selectedMetric),
  });

  function handleApply(e: React.FormEvent) {
    e.preventDefault();
    setValidationError(null);
    if (!tuNgay || !denNgay) {
      setValidationError('Vui lòng chọn đầy đủ Từ ngày và Đến ngày.');
      return;
    }
    if (tuNgay > denNgay) {
      setValidationError('Từ ngày không được lớn hơn Đến ngày.');
      return;
    }
    setSelectedMetric(null);
    setDetailPage(1);
    setApplied({ tuNgay, denNgay });
  }

  const data: BaoCaoBanHang | undefined = reportQuery.data;
  const apiError =
    (reportQuery.error instanceof SqlApiError ? reportQuery.error : null) ??
    (detailQuery.error instanceof SqlApiError ? detailQuery.error : null);

  const detail = detailQuery.data;
  const detailTotalPages = Math.max(
    1,
    Math.ceil((detail?.TongSo ?? 0) / 10),
  );

  const isTxMetric = TX_METRICS.some((metric) => metric.key === selectedMetric);
  const metricLabel = [...ORDER_METRICS, SHIPPING, ...TX_METRICS].find((metric) => metric.key === selectedMetric)?.label;
  const detailHeading = React.useRef<HTMLHeadingElement>(null);
  React.useEffect(() => {
    if (selectedMetric) detailHeading.current?.focus();
  }, [selectedMetric]);

  function selectMetric(metric: ChiSoBaoCao) {
    setSelectedMetric(metric);
    setDetailPage(1);
  }

  return (
    <section className="space-y-6 rounded-xl border border-[var(--border-subtle)] bg-[var(--bg-card)] p-4 sm:p-6">
      <div className="flex flex-wrap items-end justify-between gap-4">
        <h2 className="text-lg font-semibold">Doanh thu theo kỳ</h2>

        <form onSubmit={handleApply} className="flex flex-wrap items-end gap-3">
          <div className="space-y-1">
            <label htmlFor="sales-from" className="text-xs text-[var(--text-secondary)]">Từ ngày</label>
            <Input
              id="sales-from"
              type="date"
              value={tuNgay}
              onChange={(e) => setTuNgay(e.target.value)}
              required
            />
          </div>
          <div className="space-y-1">
            <label htmlFor="sales-to" className="text-xs text-[var(--text-secondary)]">Đến ngày</label>
            <Input
              id="sales-to"
              type="date"
              value={denNgay}
              onChange={(e) => setDenNgay(e.target.value)}
              required
            />
          </div>
          <Button type="submit" size="sm" disabled={reportQuery.isFetching}>
            Áp dụng
          </Button>
        </form>
      </div>

      <ErrorBanner
        message={
          validationError ??
          apiError?.message ??
          reportQuery.error?.message ??
          detailQuery.error?.message
        }
        code={apiError?.code}
      />

      {reportQuery.isPending && <p role="status" className="text-sm text-[var(--text-secondary)]">Đang tải báo cáo…</p>}
      {data && (
        <div className="space-y-5">
          <div className="space-y-2">
            <h3 className="text-sm font-semibold">Đơn hàng hoàn tất và đã hủy</h3>
            <div className="grid grid-cols-2 gap-2 lg:grid-cols-4">
              {ORDER_METRICS.map((m) => (
                <button
                  key={m.key}
                  type="button"
                  onClick={() => selectMetric(m.key)}
                  aria-pressed={selectedMetric === m.key}
                  className="min-w-0 rounded-lg border border-[var(--border-subtle)] bg-[var(--bg-surface)] p-3 text-left hover:border-[var(--accent-primary)] aria-pressed:border-[var(--accent-primary)] aria-pressed:bg-[var(--bg-muted)] sm:p-4"
                >
                  <span className="flex items-center justify-between gap-1 text-xs text-[var(--text-secondary)]">
                    {m.label}<ArrowUpRight size={14} className="shrink-0" aria-hidden="true" />
                  </span>
                  <span className="mt-2 block wrap-anywhere text-base font-semibold tabular-nums sm:text-xl">
                    {m.isMoney ? formatVnd(data[m.key]) : data[m.key]}
                  </span>
                </button>
              ))}
            </div>
            <button type="button" onClick={() => selectMetric(SHIPPING.key)} aria-pressed={selectedMetric === SHIPPING.key}
              className="flex items-center gap-2 rounded-md px-2 py-1 text-sm text-[var(--text-secondary)] hover:bg-[var(--bg-muted)] aria-pressed:bg-[var(--bg-muted)]">
              {SHIPPING.label} <strong className="text-[var(--text-primary)]">{formatVnd(data[SHIPPING.key])}</strong>
              <ArrowUpRight size={14} aria-hidden="true" />
            </button>
          </div>

          <div className="space-y-2 border-t border-[var(--border-subtle)] pt-4">
            <h3 className="text-sm font-semibold">Giao dịch thành công</h3>
            <div className="grid gap-1 rounded-lg bg-[var(--bg-muted)] p-1 md:grid-cols-2">
              {TX_METRICS.map((m) => (
                <button
                  key={m.key}
                  type="button"
                  onClick={() => selectMetric(m.key)}
                  aria-pressed={selectedMetric === m.key}
                  className="flex items-center justify-between gap-2 rounded-md px-3 py-2.5 text-left hover:bg-[var(--bg-card)] aria-pressed:bg-[var(--bg-card)]"
                >
                  <span className="text-sm text-[var(--text-secondary)]">{m.label}</span>
                  <span className="flex shrink-0 items-center gap-1.5 text-sm font-semibold tabular-nums">
                    {formatVnd(data[m.key])}<ArrowUpRight size={14} aria-hidden="true" />
                  </span>
                </button>
              ))}
            </div>
          </div>
        </div>
      )}

      {selectedMetric && (
        <div className="space-y-3 border-t border-[var(--border-subtle)] pt-4">
          <div className="flex items-center justify-between">
            <h3 ref={detailHeading} tabIndex={-1} className="scroll-mt-20 text-sm font-semibold">
              {metricLabel} {detail && <span className="font-normal text-[var(--text-secondary)]">· {detail.TongSo} bản ghi</span>}
            </h3>
            <Button
              variant="ghost"
              size="sm"
              onClick={() => setSelectedMetric(null)}
            >
              Đóng chi tiết
            </Button>
          </div>

          {detailQuery.isLoading ? (
            <p className="text-sm text-[var(--text-secondary)]">
              Đang tải chi tiết...
            </p>
          ) : !detail || detail.DanhSach.length === 0 ? (
            <p className="text-sm text-[var(--text-secondary)]">
              Không có bản ghi nào trong khoảng ngày đã chọn.
            </p>
          ) : (
            <div className="space-y-3">
              <div className="overflow-x-auto rounded-md border border-[var(--border-subtle)]">
                <Table>
                  <TableHeader>
                    <TableRow>
                      <TableHead>Mã đơn</TableHead>
                      <TableHead>Thời điểm</TableHead>
                      {isTxMetric ? (
                        <>
                          <TableHead>Mã GD</TableHead>
                          <TableHead>Loại / PT</TableHead>
                          <TableHead className="text-right">Số tiền</TableHead>
                        </>
                      ) : (
                        <>
                          <TableHead>Trạng thái</TableHead>
                          <TableHead className="text-right">Tiền món</TableHead>
                          <TableHead className="text-right">Phí giao</TableHead>
                          <TableHead className="text-right">Tổng trả</TableHead>
                        </>
                      )}
                      <TableHead className="text-right">Mở đơn</TableHead>
                    </TableRow>
                  </TableHeader>
                  <TableBody>
                    {detail.DanhSach.map((row, idx) => (
                      <TableRow key={`${row.MaDonHang}-${idx}`}>
                        <TableCell className="font-mono">{row.MaDonHang}</TableCell>
                        <TableCell className="text-xs">
                          {formatDateTime(row.ThoiDiem)}
                        </TableCell>
                        {'MaGiaoDich' in row ? (
                          <>
                            <TableCell className="font-mono text-xs">
                              {row.MaGiaoDich}
                            </TableCell>
                            <TableCell>
                              {row.LoaiGiaoDich} ({row.PhuongThuc})
                            </TableCell>
                            <TableCell className="text-right tabular-nums">
                              {formatVnd(row.SoTien)}
                            </TableCell>
                          </>
                        ) : (
                          <>
                            <TableCell>{row.TrangThaiHienTai}</TableCell>
                            <TableCell className="text-right tabular-nums">
                              {formatVnd(row.TienMonSauGiam)}
                            </TableCell>
                            <TableCell className="text-right tabular-nums">
                              {formatVnd(row.PhiGiaoHang)}
                            </TableCell>
                            <TableCell className="text-right tabular-nums">
                              {formatVnd(row.TongTienPhaiTra)}
                            </TableCell>
                          </>
                        )}
                        <TableCell className="text-right">
                          <Button asChild size="sm" variant="outline">
                            <Link
                              to={`/admin/orders/${encodeURIComponent(row.MaDonHang)}`}
                            >
                              Chi tiết
                            </Link>
                          </Button>
                        </TableCell>
                      </TableRow>
                    ))}
                  </TableBody>
                </Table>
              </div>

              {detailTotalPages > 1 && (
                <div className="flex items-center justify-center gap-3">
                  <Button
                    variant="outline"
                    size="sm"
                    disabled={detailPage <= 1}
                    onClick={() => setDetailPage((p) => Math.max(1, p - 1))}
                  >
                    Trang trước
                  </Button>
                  <span className="text-xs text-[var(--text-secondary)]">
                    Trang {detailPage} / {detailTotalPages}
                  </span>
                  <Button
                    variant="outline"
                    size="sm"
                    disabled={detailPage >= detailTotalPages}
                    onClick={() =>
                      setDetailPage((p) => Math.min(detailTotalPages, p + 1))
                    }
                  >
                    Trang sau
                  </Button>
                </div>
              )}
            </div>
          )}
        </div>
      )}
    </section>
  );
}
