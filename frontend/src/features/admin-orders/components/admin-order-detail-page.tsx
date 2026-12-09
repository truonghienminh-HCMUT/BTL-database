import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { ArrowLeft, RefreshCw } from 'lucide-react';
import * as React from 'react';
import { Link, useLocation, useParams } from 'react-router-dom';

import { Badge } from '../../../components/ui/badge';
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
import { formatDateTime, formatVnd, getErrorMessage } from '../../../lib/api-client';
import { SqlApiError } from '../../../types/api';
import type { ChuyenTrangThaiPayload } from '../../../types/cart-order.types';
import { getAdminShipping } from '../../admin-catalog/api/admin-catalog-api';
import { useOrderEvents } from '../../orders/hooks/use-order-events';
import {
  assignAdminOrderShipping,
  changeAdminOrderStatus,
  confirmDemoPaymentResult,
  createAdminRefund,
  getAdminOrderDetail,
  getAdminOrderTransactions,
  recordAdminCodAdvance,
  rejectAdminRefund,
} from '../api/admin-orders-api';

export function AdminOrderDetailPage() {
  const { maDonHang = '' } = useParams();
  const { hash } = useLocation();
  const queryClient = useQueryClient();

  const [maDonVi, setMaDonVi] = React.useState('');
  const [maVanDon, setMaVanDon] = React.useState('');
  const [showShippingForm, setShowShippingForm] = React.useState(false);
  const [showCancelForm, setShowCancelForm] = React.useState<
    null | 'HuyDon' | 'GiaoThatBai'
  >(null);
  const [lyDoHuy, setLyDoHuy] = React.useState('');
  const [showCompleteForm, setShowCompleteForm] = React.useState(false);
  const [showRefundRejectForm, setShowRefundRejectForm] = React.useState(false);
  const [paymentConfirmed, setPaymentConfirmed] = React.useState(false);

  useOrderEvents({
    scope: 'admin',
    maDonHang,
    enabled: Boolean(maDonHang),
  });

  const orderQuery = useQuery({
    queryKey: ['admin-order-detail', maDonHang],
    queryFn: () => getAdminOrderDetail(maDonHang),
    enabled: Boolean(maDonHang),
    refetchOnWindowFocus: true,
  });

  const txQuery = useQuery({
    queryKey: ['admin-order-tx', maDonHang],
    queryFn: () => getAdminOrderTransactions(maDonHang),
    enabled: Boolean(maDonHang),
    refetchOnWindowFocus: true,
  });

  const shippingQuery = useQuery({
    queryKey: ['admin-shipping-active'],
    queryFn: () => getAdminShipping({ TrangThai: 'Hoạt động', KichThuoc: 100 }),
  });

  const refetchAll = React.useCallback(() => {
    queryClient.invalidateQueries({
      queryKey: ['admin-order-detail', maDonHang],
    });
    queryClient.invalidateQueries({ queryKey: ['admin-order-tx', maDonHang] });
    queryClient.invalidateQueries({ queryKey: ['admin-orders'] });
  }, [maDonHang, queryClient]);

  const handleConflict = (err: unknown) => {
    if (err instanceof SqlApiError && Number(err.code) === 57007) {
      refetchAll();
    }
  };

  const statusMutation = useMutation({
    mutationFn: (payload: ChuyenTrangThaiPayload) => changeAdminOrderStatus(maDonHang, payload),
    onSuccess: () => {
      setShowCancelForm(null);
      setLyDoHuy('');
      setShowCompleteForm(false);
      setPaymentConfirmed(false);
      refetchAll();
    },
    onError: handleConflict,
  });

  const shippingMutation = useMutation({
    mutationFn: () =>
      assignAdminOrderShipping(maDonHang, {
        MaDonVi: maDonVi,
        MaVanDon: maVanDon.trim() ? maVanDon.trim() : null,
      }),
    onSuccess: () => {
      setShowShippingForm(false);
      refetchAll();
    },
    onError: handleConflict,
  });

  const codMutation = useMutation({
    mutationFn: () => recordAdminCodAdvance(maDonHang),
    onSuccess: refetchAll,
    onError: handleConflict,
  });

  const refundMutation = useMutation({
    mutationFn: () => createAdminRefund(maDonHang),
    onSuccess: refetchAll,
    onError: handleConflict,
  });

  const rejectRefundMutation = useMutation({
    mutationFn: () => rejectAdminRefund(maDonHang),
    onSuccess: (updatedOrder) => {
      setShowRefundRejectForm(false);
      queryClient.setQueryData(['admin-order-detail', maDonHang], updatedOrder);
      refetchAll();
    },
    onError: handleConflict,
  });

  const demoResultMutation = useMutation({
    mutationFn: ({
      maGiaoDich,
      ketQua,
    }: {
      maGiaoDich: string;
      ketQua: 'Thành công' | 'Thất bại';
    }) => confirmDemoPaymentResult(maDonHang, maGiaoDich, ketQua),
    onSuccess: refetchAll,
    onError: handleConflict,
  });

  const order = orderQuery.data;
  const atShop = order?.HinhThucNhan === 'Tại quán';
  const orderLoaded = Boolean(order);
  React.useEffect(() => {
    if (!orderLoaded || !/^#dong-\d+$/.test(hash)) return;
    document.getElementById(hash.slice(1))?.focus();
  }, [hash, orderLoaded]);
  const transactions = txQuery.data ?? [];
  const activePartners = shippingQuery.data?.DanhSach ?? [];

  React.useEffect(() => {
    if (order?.MaDonVi && !maDonVi) {
      setMaDonVi(order.MaDonVi);
    }
    if (order?.MaVanDon && !maVanDon) {
      setMaVanDon(order.MaVanDon);
    }
  }, [order, maDonVi, maVanDon]);

  const activeError =
    (statusMutation.error instanceof SqlApiError ? statusMutation.error : null) ??
    (shippingMutation.error instanceof SqlApiError ? shippingMutation.error : null) ??
    (codMutation.error instanceof SqlApiError ? codMutation.error : null) ??
    (refundMutation.error instanceof SqlApiError ? refundMutation.error : null) ??
    (rejectRefundMutation.error instanceof SqlApiError ? rejectRefundMutation.error : null) ??
    (demoResultMutation.error instanceof SqlApiError
      ? demoResultMutation.error
      : null) ??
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
          <Link to="/admin/orders">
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
  const canCompleteOrder = actions.has('HoanTat');
  const canApproveRefund = actions.has('TaoHoanTien');
  const canRejectRefund = actions.has('TuChoiHoanTien');
  const isResolvingOrder = statusMutation.isPending || refundMutation.isPending || rejectRefundMutation.isPending;
  const requiresPaymentConfirmation = atShop || order.PhuongThucTT === 'COD';
  const orderActionsLocked = Boolean(
    transactions.some((tx) => tx.LoaiGiaoDich === 'Hoàn tiền') ||
    (order.YeuCauHoanTienLuc && !order.TuChoiHoanTienLuc && order.TrangThaiHienTai !== 'Hoàn tất'),
  );
  const refundStatus = transactions.find(
    (tx) => tx.LoaiGiaoDich === 'Hoàn tiền' && tx.TrangThai !== 'Thất bại',
  )?.TrangThai;
  const refundMessage =
    refundStatus === 'Thành công' ? 'Đã hoàn tiền thành công.'
      : refundStatus === 'Đang chờ' ? 'Đang chờ xác nhận kết quả giao dịch hoàn tiền.'
        : order.TuChoiHoanTienLuc || order.TrangThaiHienTai === 'Hoàn tất' ? 'Đã từ chối yêu cầu hoàn tiền.'
          : order.TrangThaiHienTai === 'Đang chuẩn bị' ? 'Đơn đang được chuẩn bị. Chỉ có thể từ chối yêu cầu ở bước này.'
            : 'Duyệt hoặc từ chối yêu cầu hoàn tiền trước khi chuyển trạng thái đơn.';

  const fallbackError =
    statusMutation.error ??
    shippingMutation.error ??
    codMutation.error ??
    refundMutation.error ??
    rejectRefundMutation.error ??
    demoResultMutation.error ??
    orderQuery.error;

  return (
    <div className="space-y-6">
      <div className="flex flex-wrap items-center justify-between gap-3">
        <Button asChild variant="outline" size="sm">
          <Link to="/admin/orders">
            <ArrowLeft className="h-4 w-4" />
            Quản lý đơn hàng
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
            Đơn <span className="font-mono">{order.MaDonHang}</span>
          </h1>
          <p className="text-sm text-[var(--text-secondary)]">
            Đặt lúc {formatDateTime(order.ThoiDiemDat)} — Phương thức:{' '}
            <strong>{order.PhuongThucTT}</strong> · {order.HinhThucNhan}
            {order.MaDonVi ? ` — Đơn vị giao: ${order.MaDonVi}` : ''}
            {order.MaVanDon ? ` (${order.MaVanDon})` : ''}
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
          (fallbackError ? getErrorMessage(fallbackError) : undefined)
        }
        code={activeError?.code}
      />

      {order.YeuCauHoanTienLuc && (
        <section className="flex flex-wrap items-start justify-between gap-3 rounded-lg border border-amber-500/50 bg-amber-50/70 p-4 text-sm dark:bg-amber-950/25">
          <div className="space-y-1">
            <p className="font-semibold">Khách hàng đã gửi yêu cầu hoàn tiền</p>
            <p className="text-xs text-[var(--text-secondary)]">
              Thời điểm gửi: {formatDateTime(order.YeuCauHoanTienLuc)}
            </p>
            {order.LyDoYeuCauHoanTien && (
              <p>Lý do khách gửi: <strong>{order.LyDoYeuCauHoanTien}</strong></p>
            )}
            <p className="font-medium text-[var(--text-secondary)]">
              {refundMessage}
            </p>
          </div>
          {(canApproveRefund || canRejectRefund) && (
            <div className="flex flex-wrap gap-2">
              {canApproveRefund && (
                <Button
                  size="sm"
                  disabled={isResolvingOrder}
                  onClick={() => {
                    setShowRefundRejectForm(false);
                    refundMutation.mutate();
                  }}
                >
                  {refundMutation.isPending
                    ? 'Đang tạo...'
                    : order.TrangThaiHienTai === 'Đã hủy'
                      ? 'Duyệt hoàn tiền'
                      : 'Duyệt hủy đơn và hoàn tiền'}
                </Button>
              )}
              {canRejectRefund && (
                <Button
                  size="sm"
                  variant="outline"
                  disabled={isResolvingOrder}
                  aria-expanded={showRefundRejectForm}
                  onClick={() => setShowRefundRejectForm((isOpen) => !isOpen)}
                >
                  Từ chối hoàn tiền
                </Button>
              )}
            </div>
          )}
          {showRefundRejectForm && canRejectRefund && (
            <div className="basis-full space-y-3 border-t border-amber-500/40 pt-3">
              <p>Xác nhận từ chối yêu cầu hoàn tiền. Đơn sẽ giữ nguyên trạng thái hiện tại.</p>
              <div className="flex flex-wrap gap-2">
                <Button
                  size="sm"
                  disabled={isResolvingOrder}
                  onClick={() => rejectRefundMutation.mutate()}
                >
                  Xác nhận từ chối
                </Button>
                <Button size="sm" variant="outline" onClick={() => setShowRefundRejectForm(false)}>
                  Quay lại
                </Button>
              </div>
            </div>
          )}
        </section>
      )}

      <div className={orderActionsLocked ? 'hidden' : 'flex flex-wrap gap-2'}>
        {actions.has('XacNhanDon') && (
          <Button
            size="sm"
            disabled={statusMutation.isPending}
            onClick={() =>
              statusMutation.mutate({
                TrangThaiDuKien: order.TrangThaiHienTai,
                TrangThaiSau: 'Đã xác nhận',
              })
            }
          >
            Xác nhận đơn
          </Button>
        )}

        {actions.has('BatDauChuanBi') && (
          <Button
            size="sm"
            disabled={statusMutation.isPending}
            onClick={() =>
              statusMutation.mutate({
                TrangThaiDuKien: order.TrangThaiHienTai,
                TrangThaiSau: 'Đang chuẩn bị',
              })
            }
          >
            Bắt đầu chuẩn bị
          </Button>
        )}

        {actions.has('PhanCongGiao') && (
          <Button
            size="sm"
            variant="outline"
            onClick={() => setShowShippingForm((v) => !v)}
          >
            Phân công đơn vị giao
          </Button>
        )}

        {actions.has('GhiUngCOD') && (
          <Button
            size="sm"
            disabled={codMutation.isPending}
            onClick={() => codMutation.mutate()}
          >
            Xác nhận đã nhận ứng COD (
            {order.TienUngCOD !== null ? formatVnd(order.TienUngCOD) : '—'})
          </Button>
        )}

        {actions.has('BanGiao') && (
          <Button
            size="sm"
            disabled={statusMutation.isPending}
            onClick={() =>
              statusMutation.mutate({
                TrangThaiDuKien: order.TrangThaiHienTai,
                TrangThaiSau: 'Đang giao',
              })
            }
          >
            Bàn giao cho đơn vị giao
          </Button>
        )}

        {canCompleteOrder && (
          <Button
            size="sm"
            disabled={isResolvingOrder}
            onClick={() => {
              if (requiresPaymentConfirmation) {
                setShowCompleteForm((v) => !v);
              } else {
                statusMutation.mutate({
                  TrangThaiDuKien: order.TrangThaiHienTai,
                  TrangThaiSau: 'Hoàn tất',
                });
              }
            }}
          >
            Hoàn tất đơn
          </Button>
        )}

        {actions.has('GiaoThatBai') && (
          <Button
            size="sm"
            variant="destructive"
            onClick={() => setShowCancelForm('GiaoThatBai')}
          >
            Giao thất bại (Hủy đơn)
          </Button>
        )}

        {actions.has('HuyDon') && (
          <Button
            size="sm"
            variant="destructive"
            onClick={() => setShowCancelForm('HuyDon')}
          >
            Hủy đơn
          </Button>
        )}

      </div>

      {showShippingForm && !orderActionsLocked && actions.has('PhanCongGiao') && (
        <div className="grid grid-cols-1 gap-3 rounded-lg border border-[var(--border-subtle)] bg-[var(--bg-card)] p-4 sm:grid-cols-3">
          <div className="space-y-1">
            <label className="text-xs text-[var(--text-secondary)]">
              Đơn vị giao hàng đang hoạt động
            </label>
            <select
              value={maDonVi}
              onChange={(e) => setMaDonVi(e.target.value)}
              className="h-9 w-full rounded-md border border-[var(--border-subtle)] bg-[var(--bg-surface)] px-2.5 text-sm"
            >
              <option value="">Chọn đơn vị giao</option>
              {activePartners.map((p) => (
                <option key={p.MaDonVi} value={p.MaDonVi}>
                  {p.MaDonVi} — {p.TenDonVi}
                </option>
              ))}
            </select>
          </div>
          <div className="space-y-1">
            <label className="text-xs text-[var(--text-secondary)]">
              Mã vận đơn (không bắt buộc)
            </label>
            <Input
              maxLength={40}
              value={maVanDon}
              onChange={(e) => setMaVanDon(e.target.value)}
              placeholder="VD: GRAB-12345"
            />
          </div>
          <div className="flex items-end gap-2">
            <Button
              size="sm"
              disabled={!maDonVi || shippingMutation.isPending}
              onClick={() => shippingMutation.mutate()}
            >
              Lưu phân công
            </Button>
            <Button
              size="sm"
              variant="outline"
              onClick={() => setShowShippingForm(false)}
            >
              Đóng
            </Button>
          </div>
        </div>
      )}

      {showCompleteForm && canCompleteOrder && !orderActionsLocked && (
        <div className="space-y-3 rounded-lg border border-[var(--accent-primary)]/40 bg-[var(--bg-card)] p-4 text-sm">
          {requiresPaymentConfirmation && (
            <label className="flex cursor-pointer items-center gap-2">
              <input
                type="checkbox"
                checked={paymentConfirmed}
                onChange={(e) => setPaymentConfirmed(e.target.checked)}
              />
              <span>
                {atShop ? 'Xác nhận đã thu tiền mặt tại quán ' : 'Xác nhận khách đã nhận hàng và trả cho tài xế '}
                <strong>{formatVnd(order.TongTienPhaiTra)}</strong>.
              </span>
            </label>
          )}
          <div className="flex gap-2">
            <Button
              size="sm"
              disabled={(requiresPaymentConfirmation && !paymentConfirmed) || isResolvingOrder}
              onClick={() =>
                statusMutation.mutate({
                  TrangThaiDuKien: order.TrangThaiHienTai,
                  TrangThaiSau: 'Hoàn tất',
                  ...(atShop && { DaThuTienTaiQuan: true }),
                  ...(order.PhuongThucTT === 'COD' && { DaTraTienChoTaiXe: true }),
                })
              }
            >
              Xác nhận hoàn tất
            </Button>
            <Button
              size="sm"
              variant="outline"
              onClick={() => setShowCompleteForm(false)}
            >
              Hủy
            </Button>
          </div>
        </div>
      )}

      {showCancelForm && !orderActionsLocked && actions.has(showCancelForm) && (
        <div className="space-y-3 rounded-lg border border-[var(--danger)]/40 bg-[var(--bg-card)] p-4">
          <p className="text-sm font-medium">
            {showCancelForm === 'GiaoThatBai'
              ? 'Nhập lý do giao thất bại (bắt buộc)'
              : 'Nhập lý do hủy đơn (bắt buộc)'}
          </p>
          <Input
            maxLength={250}
            value={lyDoHuy}
            onChange={(e) => setLyDoHuy(e.target.value)}
            placeholder="Nhập lý do..."
          />
          <div className="flex gap-2">
            <Button
              size="sm"
              variant="destructive"
              disabled={!lyDoHuy.trim() || statusMutation.isPending}
              onClick={() =>
                statusMutation.mutate({
                  TrangThaiDuKien: order.TrangThaiHienTai,
                  TrangThaiSau: 'Đã hủy',
                  LyDoHuy: lyDoHuy.trim(),
                })
              }
            >
              Xác nhận
            </Button>
            <Button
              size="sm"
              variant="outline"
              onClick={() => setShowCancelForm(null)}
            >
              Đóng
            </Button>
          </div>
        </div>
      )}

      <div className="grid grid-cols-1 gap-6 lg:grid-cols-3">
        <div className="space-y-6 lg:col-span-2">
          <section className="space-y-3 rounded-lg border border-[var(--border-subtle)] bg-[var(--bg-card)] p-5">
            <h2 className="text-base font-semibold">Lịch sử giao dịch</h2>
            {transactions.length === 0 ? (
              <p className="text-sm text-[var(--text-secondary)]">
                Chưa có giao dịch thu hoặc hoàn tiền nào.
              </p>
            ) : (
              <div className="overflow-x-auto">
                <Table>
                  <TableHeader>
                    <TableRow>
                      <TableHead>Mã GD</TableHead>
                      <TableHead>Loại</TableHead>
                      <TableHead>Phương thức</TableHead>
                      <TableHead>Trạng thái</TableHead>
                      <TableHead className="text-right">Số tiền</TableHead>
                      <TableHead className="text-right">Demo</TableHead>
                    </TableRow>
                  </TableHeader>
                  <TableBody>
                    {transactions.map((tx) => (
                      <TableRow key={tx.MaGiaoDich}>
                        <TableCell className="font-mono text-xs">
                          {tx.MaGiaoDich}
                        </TableCell>
                        <TableCell>{tx.LoaiGiaoDich}</TableCell>
                        <TableCell>{tx.PhuongThuc}</TableCell>
                        <TableCell>
                          <Badge
                            variant={
                              tx.TrangThai === 'Thành công'
                                ? 'default'
                                : tx.TrangThai === 'Thất bại'
                                  ? 'destructive'
                                  : 'secondary'
                            }
                          >
                            {tx.TrangThai}
                          </Badge>
                        </TableCell>
                        <TableCell className="text-right font-medium tabular-nums">
                          {formatVnd(tx.SoTien)}
                        </TableCell>
                        <TableCell className="text-right">
                          {tx.CoTheXacNhanKetQuaDemo ? (
                            <div className="flex justify-end gap-1.5">
                              <Button
                                size="sm"
                                disabled={demoResultMutation.isPending}
                                onClick={() =>
                                  demoResultMutation.mutate({
                                    maGiaoDich: tx.MaGiaoDich,
                                    ketQua: 'Thành công',
                                  })
                                }
                              >
                                Thành công
                              </Button>
                              <Button
                                size="sm"
                                variant="destructive"
                                disabled={demoResultMutation.isPending}
                                onClick={() =>
                                  demoResultMutation.mutate({
                                    maGiaoDich: tx.MaGiaoDich,
                                    ketQua: 'Thất bại',
                                  })
                                }
                              >
                                Thất bại
                              </Button>
                            </div>
                          ) : (
                            <span className="text-xs text-[var(--text-secondary)]">
                              —
                            </span>
                          )}
                        </TableCell>
                      </TableRow>
                    ))}
                  </TableBody>
                </Table>
              </div>
            )}
          </section>

          <section className="space-y-3 rounded-lg border border-[var(--border-subtle)] bg-[var(--bg-card)] p-5">
            <h2 className="text-base font-semibold">Chi tiết món</h2>
            <div className="divide-y divide-[var(--border-subtle)] text-sm">
              {order.ChiTiet.map((line) => (
                <div
                  key={line.STTDong}
                  id={`dong-${line.STTDong}`}
                  tabIndex={-1}
                  className="flex scroll-mt-24 items-start justify-between gap-2 py-2.5 target:bg-[var(--bg-muted)]"
                >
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
                  <span className="font-semibold tabular-nums">
                    {formatVnd(line.ThanhTien)}
                  </span>
                </div>
              ))}
            </div>
          </section>
        </div>

        <aside className="space-y-4">
          <div className="space-y-2 rounded-lg border border-[var(--border-subtle)] bg-[var(--bg-card)] p-5 text-sm">
            <h2 className="text-base font-semibold">Số tiền đơn hàng</h2>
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
              <span>Tổng khách phải trả</span>
              <span className="tabular-nums text-[var(--accent-primary)]">
                {formatVnd(order.TongTienPhaiTra)}
              </span>
            </div>
            {order.TienUngCOD !== null && (
              <div className="mt-2 rounded-md border border-[var(--accent-primary)]/40 bg-[var(--bg-muted)] p-3">
                <p className="text-xs text-[var(--text-secondary)]">
                  Khoản tài xế ứng quán (COD)
                </p>
                <p className="text-lg font-semibold tabular-nums text-[var(--accent-primary)]">
                  {formatVnd(order.TienUngCOD)}
                </p>
              </div>
            )}
          </div>

          <div className="space-y-1.5 rounded-lg border border-[var(--border-subtle)] bg-[var(--bg-card)] p-5 text-sm">
            <h2 className="text-base font-semibold">{atShop ? 'Khách tại quán' : 'Người nhận'}</h2>
            <p className="font-medium">{order.TenNguoiNhan}</p>
            <p className="text-[var(--text-secondary)]">{order.SDTNguoiNhan}</p>
            {atShop ? (
              order.ViTriTaiQuan && <p>{order.ViTriTaiQuan}</p>
            ) : (
              <p className="text-[var(--text-secondary)]">
                {order.SoNhaViTriNhan} {order.DuongNhan}, {order.PhuongXaNhan}, {order.TinhThanhPhoNhan}
              </p>
            )}
            {order.GhiChuChung && <p className="text-[var(--text-secondary)]">Ghi chú: {order.GhiChuChung}</p>}
            {order.LyDoHuy && (
              <p className="pt-1 text-xs text-[var(--danger)]">
                Lý do hủy: {order.LyDoHuy}
              </p>
            )}
          </div>
        </aside>
      </div>
    </div>
  );
}
