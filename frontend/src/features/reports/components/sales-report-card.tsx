import { useQuery } from '@tanstack/react-query';
import { BarChart3 } from 'lucide-react';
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
  return new Date().toISOString().slice(0, 10);
}

function monthStartIso(): string {
  const d = new Date();
  return `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}-01`;
}

const ORDER_METRICS: {
  key: ChiSoBaoCao;
  label: string;
  isMoney?: boolean;
}[] = [
  { key: 'SoDonHoanTat', label: 'Số đơn hoàn tất' },
  { key: 'DoanhThuTienMon', label: 'Doanh thu tiền món', isMoney: true },
  { key: 'PhiGiaoKhachTra', label: 'Phí giao khách trả', isMoney: true },
  { key: 'TongKhachTra', label: 'Tổng khách trả', isMoney: true },
  { key: 'SoDonDaHuy', label: 'Số đơn đã hủy' },
];

const TX_METRICS: {
  key: ChiSoBaoCao;
  label: string;
  isMoney?: boolean;
}[] = [
  { key: 'TongUngCODDaNhan', label: 'Tổng ứng COD đã nhận', isMoney: true },
  {
    key: 'TongThuTrucTuyenMoPhong',
    label: 'Tổng thu trực tuyến (mô phỏng)',
    isMoney: true,
  },
  {
    key: 'TongHoanTrucTuyenMoPhong',
    label: 'Tổng hoàn trực tuyến (mô phỏng)',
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

  const isTxMetric =
    selectedMetric === 'TongUngCODDaNhan' ||
    selectedMetric === 'TongThuTrucTuyenMoPhong' ||
    selectedMetric === 'TongHoanTrucTuyenMoPhong';

  return (
    <section className="space-y-5 rounded-lg border border-[var(--border-subtle)] bg-[var(--bg-card)] p-5">
      <div className="flex flex-wrap items-center justify-between gap-3">
        <div className="flex items-center gap-2">
          <BarChart3 className="h-5 w-5 text-[var(--accent-primary)]" />
          <div>
            <h2 className="text-lg font-semibold">
              Báo cáo doanh thu &amp; đối soát dòng tiền
            </h2>
            <p className="text-xs text-[var(--text-secondary)]">
              Tách biệt số liệu đơn hàng hoàn tất/hủy và số liệu giao dịch thu/hoàn. Bấm vào từng chỉ số để xem chi tiết.
            </p>
          </div>
        </div>

        <form onSubmit={handleApply} className="flex flex-wrap items-end gap-2">
          <div className="space-y-1">
            <label className="text-xs text-[var(--text-secondary)]">Từ ngày</label>
            <Input
              type="date"
              value={tuNgay}
              onChange={(e) => setTuNgay(e.target.value)}
              required
            />
          </div>
          <div className="space-y-1">
            <label className="text-xs text-[var(--text-secondary)]">Đến ngày</label>
            <Input
              type="date"
              value={denNgay}
              onChange={(e) => setDenNgay(e.target.value)}
              required
            />
          </div>
          <Button type="submit" size="sm" disabled={reportQuery.isFetching}>
            Xem báo cáo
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

      {data && (
        <div className="space-y-4">
          <div className="space-y-2">
            <h3 className="text-sm font-medium text-[var(--text-secondary)]">
              Nhóm Đơn hàng (theo mốc hoàn tất / hủy)
            </h3>
            <div className="grid grid-cols-1 gap-3 sm:grid-cols-2 lg:grid-cols-5">
              {ORDER_METRICS.map((m) => (
                <button
                  key={m.key}
                  type="button"
                  onClick={() => {
                    setSelectedMetric(m.key);
                    setDetailPage(1);
                  }}
                  className={`rounded-md border p-3 text-left transition-colors ${
                    selectedMetric === m.key
                      ? 'border-[var(--accent-primary)] bg-[var(--bg-muted)]'
                      : 'border-[var(--border-subtle)] bg-[var(--bg-surface)] hover:border-[var(--accent-primary)]'
                  }`}
                >
                  <p className="text-xs text-[var(--text-secondary)]">{m.label}</p>
                  <p className="mt-1 text-lg font-semibold tabular-nums text-[var(--text-primary)]">
                    {m.isMoney ? formatVnd(data[m.key]) : data[m.key]}
                  </p>
                </button>
              ))}
            </div>
          </div>

          <div className="space-y-2">
            <h3 className="text-sm font-medium text-[var(--text-secondary)]">
              Nhóm Giao dịch (theo mốc hoàn tất giao dịch Thành công)
            </h3>
            <div className="grid grid-cols-1 gap-3 sm:grid-cols-3">
              {TX_METRICS.map((m) => (
                <button
                  key={m.key}
                  type="button"
                  onClick={() => {
                    setSelectedMetric(m.key);
                    setDetailPage(1);
                  }}
                  className={`rounded-md border p-3 text-left transition-colors ${
                    selectedMetric === m.key
                      ? 'border-[var(--accent-primary)] bg-[var(--bg-muted)]'
                      : 'border-[var(--border-subtle)] bg-[var(--bg-surface)] hover:border-[var(--accent-primary)]'
                  }`}
                >
                  <p className="text-xs text-[var(--text-secondary)]">{m.label}</p>
                  <p className="mt-1 text-lg font-semibold tabular-nums text-[var(--accent-primary)]">
                    {formatVnd(data[m.key])}
                  </p>
                </button>
              ))}
            </div>
          </div>
        </div>
      )}

      {selectedMetric && (
        <div className="space-y-3 border-t border-[var(--border-subtle)] pt-4">
          <div className="flex items-center justify-between">
            <h3 className="text-sm font-semibold">
              Chi tiết chỉ số: <span className="font-mono">{selectedMetric}</span>{' '}
              ({detail?.TongSo ?? 0} dòng)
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
