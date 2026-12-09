import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { ArrowLeft, CreditCard, RefreshCw, Star, XCircle } from 'lucide-react';
import * as React from 'react';
import { Link, useParams } from 'react-router-dom';

import { Badge } from '../../../components/ui/badge';
import { Button } from '../../../components/ui/button';
import { ErrorBanner } from '../../../components/ui/error-banner';
import { Input } from '../../../components/ui/input';
import { formatDateTime, formatVnd } from '../../../lib/api-client';
import { SqlApiError } from '../../../types/api';
import {
  cancelMyOrder,
  getMyOrderDetail,
  getMyOrderPayment,
  startMyOrderPayment,
  submitOrderReview,
} from '../api/orders-api';
import { useOrderEvents } from '../hooks/use-order-events';

export function MyOrderDetailPage() {
  const { maDonHang = '' } = useParams();
  const queryClient = useQueryClient();

  const [showCancelBox, setShowCancelBox] = React.useState(false);
  const [lyDoHuy, setLyDoHuy] = React.useState('');
  const [reviewLine, setReviewLine] = React.useState<number | null>(null);
  const [soSao, setSoSao] = React.useState(5);
  const [noiDung, setNoiDung] = React.useState('');
  const [reviewedLines, setReviewedLines] = React.useState<
    Record<number, string>
  >({});

  useOrderEvents({
    scope: 'customer',
    maDonHang,
    enabled: Boolean(maDonHang),
  });

  const orderQuery = useQuery({
    queryKey: ['my-order-detail', maDonHang],
    queryFn: () => getMyOrderDetail(maDonHang),
    enabled: Boolean(maDonHang),
    refetchOnWindowFocus: true,
  });

  const order = orderQuery.data;

  const paymentQuery = useQuery({
    queryKey: ['my-order-payment', maDonHang],
    queryFn: () => getMyOrderPayment(maDonHang),
    enabled: Boolean(maDonHang && order?.PhuongThucTT === 'Trực tuyến'),
    refetchOnWindowFocus: true,
  });

  const refetchAll = React.useCallback(() => {
    queryClient.invalidateQueries({ queryKey: ['my-order-detail', maDonHang] });
    queryClient.invalidateQueries({ queryKey: ['my-order-payment', maDonHang] });
    queryClient.invalidateQueries({ queryKey: ['my-orders'] });
  }, [maDonHang, queryClient]);

  const cancelMutation = useMutation({
    mutationFn: (reason: string) => cancelMyOrder(maDonHang, reason),
    onSuccess: () => {
      setShowCancelBox(false);
      setLyDoHuy('');
      refetchAll();
    },
    onError: (err) => {
      if (err instanceof SqlApiError && Number(err.code) === 57007) {
        refetchAll();
      }
    },
  });

  const payMutation = useMutation({
    mutationFn: () => startMyOrderPayment(maDonHang),
    onSuccess: () => {
      refetchAll();
    },
    onError: (err) => {
      if (err instanceof SqlApiError && Number(err.code) === 57007) {
        refetchAll();
      }
    },
  });

  const reviewMutation = useMutation({
    mutationFn: (payload: {
      STTDong: number;
      SoSao: number;
      NoiDung?: string | null;
    }) => submitOrderReview(maDonHang, payload),
    onSuccess: (_data, vars) => {
      setReviewedLines((prev) => ({
        ...prev,
        [vars.STTDong]: 'Đã gửi đánh giá thành công.',
      }));
      setReviewLine(null);
      setNoiDung('');
      setSoSao(5);
    },
    onError: (err, vars) => {
      if (err instanceof SqlApiError && Number(err.code) === 57008) {
        setReviewedLines((prev) => ({
          ...prev,
          [vars.STTDong]: 'Dòng đơn này đã được đánh giá trước đó.',
        }));
        setReviewLine(null);
      }
    },
  });

  const activeError =
    (cancelMutation.error instanceof SqlApiError ? cancelMutation.error : null) ??
    (payMutation.error instanceof SqlApiError ? payMutation.error : null) ??
    (reviewMutation.error instanceof SqlApiError ? reviewMutation.error : null) ??
    (orderQuery.error instanceof SqlApiError ? orderQuery.error : null);

  if (orderQuery.isLoading) {
    return (
      <p className="py-12 text-center text-sm text-[var(--text-secondary)]">
        Đang tải chi tiết đơn hàng...
      </p>
    );
  }

  if (!order) {
    return (
      <div className="space-y-4">
        <Button asChild variant="outline" size="sm">
          <Link to="/orders">
            <ArrowLeft className="h-4 w-4" />
            Quay lại danh sách đơn
          </Link>
        </Button>
        <ErrorBanner
          message={activeError?.message ?? 'Không tìm thấy đơn hàng.'}
          code={activeError?.code}
        />
      </div>
    );
  }

  const actions = new Set(order.HanhDongChoPhep);
  const payment = paymentQuery.data;

  return (
    <div className="space-y-6">
      <div className="flex flex-wrap items-center justify-between gap-3">
        <Button asChild variant="outline" size="sm">
          <Link to="/orders">
            <ArrowLeft className="h-4 w-4" />
            Đơn hàng của tôi
          </Link>
        </Button>
        <Button variant="outline" size="sm" onClick={refetchAll}>
          <RefreshCw className="h-4 w-4" />
          Tải lại
        </Button>
      </div>

      <div className="flex flex-wrap items-center justify-between gap-3 border-b border-[var(--border-subtle)] pb-4">
        <div>
          <h1 className="text-2xl font-semibold tracking-tight">
            Đơn hàng <span className="font-mono">{order.MaDonHang}</span>
          </h1>
          <p className="text-sm text-[var(--text-secondary)]">
            Đặt lúc {formatDateTime(order.ThoiDiemDat)} — Phương thức:{' '}
            <strong>{order.PhuongThucTT}</strong>
          </p>
        </div>
        <Badge
          variant={
            order.TrangThaiHienTai === 'Đã hủy'
              ? 'destructive'
              : order.TrangThaiHienTai === 'Hoàn tất'
                ? 'default'
                : 'secondary'
          }
          className="px-3 py-1 text-sm"
        >
          {order.TrangThaiHienTai}
        </Badge>
      </div>

      <ErrorBanner
        message={
          activeError?.message ??
          cancelMutation.error?.message ??
          payMutation.error?.message ??
          reviewMutation.error?.message
        }
        code={activeError?.code}
      />

      <div className="flex flex-wrap gap-2">
        {(actions.has('BatDauThanhToan') || actions.has('ThuLaiThanhToan')) && (
          <Button
            size="sm"
            disabled={payMutation.isPending}
            onClick={() => payMutation.mutate()}
          >
            <CreditCard className="h-4 w-4" />
            {actions.has('ThuLaiThanhToan')
              ? 'Thử lại thanh toán trực tuyến (mô phỏng)'
              : 'Bắt đầu thanh toán trực tuyến (mô phỏng)'}
          </Button>
        )}

        {actions.has('HuyDon') && (
          <Button
            variant="destructive"
            size="sm"
            onClick={() => setShowCancelBox((v) => !v)}
          >
            <XCircle className="h-4 w-4" />
            Hủy đơn hàng
          </Button>
        )}
      </div>

      {showCancelBox && (
        <div className="space-y-3 rounded-lg border border-[var(--danger)]/40 bg-[var(--bg-card)] p-4">
          <p className="text-sm font-medium">Nhập lý do hủy đơn (bắt buộc)</p>
          <Input
            maxLength={250}
            value={lyDoHuy}
            onChange={(e) => setLyDoHuy(e.target.value)}
            placeholder="Ví dụ: Đổi ý, đặt nhầm địa chỉ..."
          />
          <div className="flex justify-end gap-2">
            <Button
              variant="outline"
              size="sm"
              onClick={() => setShowCancelBox(false)}
            >
              Đóng
            </Button>
            <Button
              variant="destructive"
              size="sm"
              disabled={!lyDoHuy.trim() || cancelMutation.isPending}
              onClick={() => cancelMutation.mutate(lyDoHuy.trim())}
            >
              {cancelMutation.isPending ? 'Đang hủy...' : 'Xác nhận hủy'}
            </Button>
          </div>
        </div>
      )}

      {order.PhuongThucTT === 'Trực tuyến' && payment && (
        <section className="space-y-2 rounded-lg border border-[var(--border-subtle)] bg-[var(--bg-card)] p-4 text-sm">
          <h2 className="font-semibold">Trạng thái thanh toán trực tuyến (mô phỏng)</h2>
          <p>
            Thu tiền:{' '}
            {payment.ThuTien ? (
              <span>
                <strong>{payment.ThuTien.TrangThai}</strong> —{' '}
                {formatVnd(payment.ThuTien.SoTien)} (Mã:{' '}
                <span className="font-mono">{payment.ThuTien.MaGiaoDich}</span>)
              </span>
            ) : (
              <span className="text-[var(--text-secondary)]">Chưa khởi tạo</span>
            )}
          </p>
          {payment.HoanTien && (
            <p>
              Hoàn tiền: <strong>{payment.HoanTien.TrangThai}</strong> —{' '}
              {formatVnd(payment.HoanTien.SoTien)} (Mã:{' '}
              <span className="font-mono">{payment.HoanTien.MaGiaoDich}</span>)
            </p>
          )}
        </section>
      )}

      <div className="grid grid-cols-1 gap-6 lg:grid-cols-3">
        <div className="space-y-6 lg:col-span-2">
          <section className="space-y-3 rounded-lg border border-[var(--border-subtle)] bg-[var(--bg-card)] p-5">
            <h2 className="text-base font-semibold">Chi tiết sản phẩm</h2>
            <div className="divide-y divide-[var(--border-subtle)]">
              {order.ChiTiet.map((line) => (
                <div key={line.STTDong} className="space-y-2 py-3 text-sm">
                  <div className="flex flex-wrap items-start justify-between gap-2">
                    <div>
                      <p className="font-medium">
                        {line.STTDongMuaKem !== null ? '↳ ' : ''}
                        {line.TenSanPham} ({line.TenPhienBan}) × {line.SoLuong}
                      </p>
                      {line.GhiChuTuyChinh && (
                        <p className="text-xs text-[var(--text-secondary)]">
                          Ghi chú: {line.GhiChuTuyChinh}
                        </p>
                      )}
                    </div>
                    <div className="text-right tabular-nums">
                      <p className="font-semibold">{formatVnd(line.ThanhTien)}</p>
                      <p className="text-xs text-[var(--text-secondary)]">
                        {formatVnd(line.DonGiaLucDat)} / phần
                      </p>
                    </div>
                  </div>

                  {order.TrangThaiHienTai === 'Hoàn tất' && (
                    <div>
                      {reviewedLines[line.STTDong] ? (
                        <p className="text-xs text-[var(--accent-primary)]">
                          {reviewedLines[line.STTDong]}
                        </p>
                      ) : reviewLine === line.STTDong ? (
                        <div className="mt-2 space-y-2 rounded-md border border-[var(--border-subtle)] bg-[var(--bg-surface)] p-3">
                          <div className="flex items-center gap-2">
                            <span className="text-xs">Số sao:</span>
                            {[1, 2, 3, 4, 5].map((star) => (
                              <button
                                key={star}
                                type="button"
                                onClick={() => setSoSao(star)}
                                className="text-[var(--accent-primary)]"
                              >
                                <Star
                                  className={`h-4 w-4 ${star <= soSao ? 'fill-current' : 'opacity-30'}`}
                                />
                              </button>
                            ))}
                          </div>
                          <Input
                            maxLength={1000}
                            value={noiDung}
                            onChange={(e) => setNoiDung(e.target.value)}
                            placeholder="Chia sẻ cảm nhận về món (không bắt buộc)"
                          />
                          <div className="flex justify-end gap-2">
                            <Button
                              variant="outline"
                              size="sm"
                              onClick={() => setReviewLine(null)}
                            >
                              Hủy
                            </Button>
                            <Button
                              size="sm"
                              disabled={reviewMutation.isPending}
                              onClick={() =>
                                reviewMutation.mutate({
                                  STTDong: line.STTDong,
                                  SoSao: soSao,
                                  NoiDung: noiDung.trim() || null,
                                })
                              }
                            >
                              Gửi đánh giá
                            </Button>
                          </div>
                        </div>
                      ) : (
                        <Button
                          variant="outline"
                          size="sm"
                          onClick={() => {
                            setReviewLine(line.STTDong);
                            setSoSao(5);
                            setNoiDung('');
                          }}
                        >
                          <Star className="h-3.5 w-3.5" />
                          Đánh giá dòng này
                        </Button>
                      )}
                    </div>
                  )}
                </div>
              ))}
            </div>
          </section>

          <section className="space-y-3 rounded-lg border border-[var(--border-subtle)] bg-[var(--bg-card)] p-5">
            <h2 className="text-base font-semibold">Lịch sử trạng thái</h2>
            <ol className="space-y-2 text-sm">
              {order.LichSu.map((step) => (
                <li
                  key={step.STTTrongDon}
                  className="flex flex-wrap items-baseline justify-between gap-2 border-l-2 border-[var(--accent-primary)] pl-3"
                >
                  <div>
                    <span className="font-medium">{step.TrangThaiSau}</span>
                    {step.GhiChu && (
                      <p className="text-xs text-[var(--text-secondary)]">
                        {step.GhiChu}
                      </p>
                    )}
                  </div>
                  <span className="text-xs text-[var(--text-secondary)]">
                    {formatDateTime(step.ThoiDiemThayDoi)}
                  </span>
                </li>
              ))}
            </ol>
          </section>
        </div>

        <aside className="space-y-4">
          <div className="space-y-2 rounded-lg border border-[var(--border-subtle)] bg-[var(--bg-card)] p-5 text-sm">
            <h2 className="text-base font-semibold">Thông tin nhận hàng</h2>
            <p className="font-medium">{order.TenNguoiNhan}</p>
            <p className="text-[var(--text-secondary)]">{order.SDTNguoiNhan}</p>
            <p className="text-[var(--text-secondary)]">
              {order.SoNhaViTriNhan} {order.DuongNhan}, {order.PhuongXaNhan},{' '}
              {order.TinhThanhPhoNhan}
            </p>
            {order.GhiChuChung && (
              <p className="pt-1 text-xs text-[var(--text-secondary)]">
                Ghi chú: {order.GhiChuChung}
              </p>
            )}
            {order.LyDoHuy && (
              <p className="pt-1 text-xs text-[var(--danger)]">
                Lý do hủy: {order.LyDoHuy}
              </p>
            )}
          </div>

          <div className="space-y-2 rounded-lg border border-[var(--border-subtle)] bg-[var(--bg-card)] p-5 text-sm">
            <h2 className="text-base font-semibold">Tổng kết tiền</h2>
            <div className="flex justify-between">
              <span className="text-[var(--text-secondary)]">Tiền hàng</span>
              <span className="tabular-nums">{formatVnd(order.TongTienHang)}</span>
            </div>
            <div className="flex justify-between">
              <span className="text-[var(--text-secondary)]">Giảm giá</span>
              <span className="tabular-nums">-{formatVnd(order.SoTienGiamGia)}</span>
            </div>
            <div className="flex justify-between">
              <span className="text-[var(--text-secondary)]">Tiền món sau giảm</span>
              <span className="tabular-nums">{formatVnd(order.TienMonSauGiam)}</span>
            </div>
            <div className="flex justify-between">
              <span className="text-[var(--text-secondary)]">Phí giao hàng</span>
              <span className="tabular-nums">{formatVnd(order.PhiGiaoHang)}</span>
            </div>
            <div className="flex justify-between border-t border-[var(--border-subtle)] pt-2 text-base font-semibold">
              <span>Tổng phải trả</span>
              <span className="tabular-nums text-[var(--accent-primary)]">
                {formatVnd(order.TongTienPhaiTra)}
              </span>
            </div>
          </div>
        </aside>
      </div>
    </div>
  );
}
