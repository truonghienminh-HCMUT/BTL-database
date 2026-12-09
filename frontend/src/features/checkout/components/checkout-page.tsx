import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { Clock, MapPin, RefreshCw, ShoppingBag } from 'lucide-react';
import * as React from 'react';
import { Link, useNavigate } from 'react-router-dom';

import { StorefrontPageHeader } from '../../../components/layout/storefront-page-header';
import { Button } from '../../../components/ui/button';
import { ErrorBanner } from '../../../components/ui/error-banner';
import { Input } from '../../../components/ui/input';
import { formatVnd } from '../../../lib/api-client';
import { SqlApiError } from '../../../types/api';
import type { BaoGia, PhuongThucTT } from '../../../types/cart-order.types';
import { createOrder, getCart, previewOrder } from '../../cart/api/cart-api';
import { getAddresses } from '../../profile/api/address-api';
import { useVouchers } from '../../vouchers/voucher-api';

function formatCountdown(ms: number): string {
  if (ms <= 0) return '00:00';
  const totalSec = Math.floor(ms / 1000);
  const min = Math.floor(totalSec / 60);
  const sec = totalSec % 60;
  return `${String(min).padStart(2, '0')}:${String(sec).padStart(2, '0')}`;
}

export function CheckoutPage() {
  const navigate = useNavigate();
  const queryClient = useQueryClient();
  const vouchers = useVouchers();
  const availableVouchers = vouchers.data?.DanhSach ?? [];

  const [selectedAddressId, setSelectedAddressId] = React.useState('');
  const [phuongThucTT, setPhuongThucTT] = React.useState<PhuongThucTT>('COD');
  const [chuoiMaSuDung, setChuoiMaSuDung] = React.useState('');
  const [ghiChuChung, setGhiChuChung] = React.useState('');
  const [quote, setQuote] = React.useState<BaoGia | null>(null);
  const [remainingMs, setRemainingMs] = React.useState(0);
  const [discountError, setDiscountError] = React.useState<{
    message: string;
    code?: number | string;
  } | null>(null);
  const [generalError, setGeneralError] = React.useState<{
    message: string;
    code?: number | string;
  } | null>(null);

  const cartQuery = useQuery({ queryKey: ['cart'], queryFn: getCart });
  const addressesQuery = useQuery({
    queryKey: ['addresses'],
    queryFn: getAddresses,
  });

  const addresses = addressesQuery.data ?? [];
  const cart = cartQuery.data;
  const loadError = cartQuery.error ?? addressesQuery.error;

  React.useEffect(() => {
    if (!selectedAddressId && addresses.length > 0) {
      const hcm = addresses.find(
        (a) => a.TinhThanhPho.trim().toLowerCase() === 'tp. hồ chí minh',
      );
      setSelectedAddressId((hcm ?? addresses[0]).MaDiaChi);
    }
  }, [addresses, selectedAddressId]);

  React.useEffect(() => {
    if (!quote?.HetHanLuc) {
      setRemainingMs(0);
      return;
    }
    const update = () => {
      setRemainingMs(Math.max(0, new Date(quote.HetHanLuc).getTime() - Date.now()));
    };
    update();
    const timer = window.setInterval(update, 1000);
    return () => window.clearInterval(timer);
  }, [quote?.HetHanLuc]);

  const previewMutation = useMutation({
    mutationFn: previewOrder,
    onSuccess: (data) => {
      setQuote(data);
      setDiscountError(null);
      setGeneralError(null);
    },
    onError: (err) => {
      setQuote(null);
      if (err instanceof SqlApiError) {
        if (Number(err.code) === 57001) {
          setDiscountError({ message: err.message, code: err.code });
          setGeneralError(null);
          return;
        }
        if (Number(err.code) === 57011) {
          setGeneralError({
            message: `${err.message} (Vui lòng chọn địa chỉ thuộc TP. Hồ Chí Minh.)`,
            code: err.code,
          });
          return;
        }
        if (Number(err.code) === 57012) {
          setGeneralError({
            message: `${err.message} (Gợi ý: đổi phương thức sang Trực tuyến.)`,
            code: err.code,
          });
          return;
        }
        setGeneralError({ message: err.message, code: err.code });
      } else if (err instanceof Error) {
        setGeneralError({ message: err.message });
      }
    },
  });

  const createMutation = useMutation({
    mutationFn: createOrder,
    onSuccess: (order) => {
      queryClient.invalidateQueries({ queryKey: ['cart'] });
      queryClient.invalidateQueries({ queryKey: ['my-orders'] });
      navigate(`/orders/${encodeURIComponent(order.MaDonHang)}`, {
        replace: true,
      });
    },
    onError: (err) => {
      if (err instanceof SqlApiError) {
        setGeneralError({ message: err.message, code: err.code });
        if (Number(err.code) === 57006 && cart?.MaGioHang && selectedAddressId) {
          queryClient.invalidateQueries({ queryKey: ['cart'] });
          previewMutation.mutate({
            MaGioHang: cart.MaGioHang,
            MaDiaChi: selectedAddressId,
            PhuongThucTT: phuongThucTT,
            ChuoiMaSuDung: chuoiMaSuDung.trim() || null,
          });
        }
      } else if (err instanceof Error) {
        setGeneralError({ message: err.message });
      }
    },
  });

  function handlePreview() {
    if (!cart?.MaGioHang || !selectedAddressId) return;
    setDiscountError(null);
    setGeneralError(null);
    previewMutation.mutate({
      MaGioHang: cart.MaGioHang,
      MaDiaChi: selectedAddressId,
      PhuongThucTT: phuongThucTT,
      ChuoiMaSuDung: chuoiMaSuDung.trim() || null,
    });
  }

  function handlePlaceOrder() {
    if (!cart?.MaGioHang || !quote) return;
    setGeneralError(null);
    createMutation.mutate({
      MaGioHang: cart.MaGioHang,
      MaXacNhanGia: quote.MaXacNhanGia,
      GhiChuChung: ghiChuChung.trim() ? ghiChuChung.trim() : null,
    });
  }

  if (cartQuery.isLoading || addressesQuery.isLoading) {
    return (
      <p className="py-12 text-center text-sm text-[var(--text-secondary)]">
        Đang tải thông tin đặt hàng...
      </p>
    );
  }

  if (loadError) {
    return (
      <div className="space-y-6">
        <StorefrontPageHeader title="Đặt hàng" back={{ to: '/cart', label: 'Quay lại giỏ hàng' }} />
        <ErrorBanner message={loadError.message} code={loadError instanceof SqlApiError ? loadError.code : undefined} />
      </div>
    );
  }

  if (!cart?.MaGioHang || cart.DanhSach.length === 0) {
    return (
      <div className="space-y-4 py-12 text-center">
        <p className="text-sm text-[var(--text-secondary)]">
          Giỏ hàng đang trống, không thể đặt hàng.
        </p>
        <Button asChild size="sm">
          <Link to="/">Quay lại thực đơn</Link>
        </Button>
      </div>
    );
  }

  const isQuoteExpired = Boolean(quote && remainingMs <= 0);

  return (
    <div className="space-y-6">
      <StorefrontPageHeader
        title="Đặt hàng"
        back={{ to: '/cart', label: 'Quay lại giỏ hàng' }}
        description="Giao hàng tại TP. Hồ Chí Minh, phí giao cố định 15.000 đ."
      />

      <ErrorBanner message={generalError?.message} code={generalError?.code} />

      <div className="storefront-order-grid">
        <div className="min-w-0 space-y-5">
          <section className="storefront-panel space-y-3">
            <div className="flex flex-wrap items-center justify-between gap-2">
              <h2 className="flex items-center gap-2 text-base font-semibold">
                <MapPin className="h-4 w-4 text-[var(--accent-primary)]" />
                Địa chỉ nhận hàng
              </h2>
              <Button asChild variant="outline" size="sm">
                <Link to="/addresses" state={{ backToCheckout: true }}>Quản lý địa chỉ</Link>
              </Button>
            </div>

            {addresses.length === 0 ? (
              <p className="text-sm text-[var(--text-secondary)]">
                Bạn chưa có địa chỉ nào. Vui lòng thêm địa chỉ tại TP. Hồ Chí Minh trước khi đặt hàng.
              </p>
            ) : (
              <div className="space-y-2">
                {addresses.map((addr) => (
                  <label
                    key={addr.MaDiaChi}
                    className={`flex cursor-pointer items-start gap-3 rounded-md border p-3 text-sm ${
                      selectedAddressId === addr.MaDiaChi
                        ? 'border-[var(--accent-primary)] bg-[var(--bg-muted)]'
                        : 'border-[var(--border-subtle)]'
                    }`}
                  >
                    <input
                      type="radio"
                      name="checkout-address"
                      checked={selectedAddressId === addr.MaDiaChi}
                      onChange={() => {
                        setSelectedAddressId(addr.MaDiaChi);
                        setQuote(null);
                      }}
                      className="storefront-choice-control mt-1"
                    />
                    <div className="min-w-0">
                      <p className="font-medium">
                        {addr.NhanDiaChi} — {addr.TenNguoiNhan} ({addr.SDTNhanHang})
                      </p>
                      <p className="text-xs text-[var(--text-secondary)]">
                        {addr.SoNhaViTri} {addr.Duong}, {addr.PhuongXa}, {addr.TinhThanhPho}
                      </p>
                    </div>
                  </label>
                ))}
              </div>
            )}
          </section>

          <section className="storefront-panel space-y-3">
            <h2>Phương thức thanh toán</h2>
            <div className="grid grid-cols-1 gap-3 sm:grid-cols-2">
              <label
                className={`flex cursor-pointer items-start gap-3 rounded-md border p-3 text-sm ${
                  phuongThucTT === 'COD'
                    ? 'border-[var(--accent-primary)] bg-[var(--bg-muted)]'
                    : 'border-[var(--border-subtle)]'
                }`}
              >
                <input
                  type="radio"
                  name="checkout-payment"
                  checked={phuongThucTT === 'COD'}
                  onChange={() => {
                    setPhuongThucTT('COD');
                    setQuote(null);
                  }}
                  className="storefront-choice-control mt-1"
                />
                <div>
                  <p className="font-medium">Tiền mặt khi nhận hàng</p>
                  <p className="text-xs text-[var(--text-secondary)]">
                    Thanh toán tiền mặt cho tài xế khi nhận hàng.
                  </p>
                </div>
              </label>

              <label
                className={`flex cursor-pointer items-start gap-3 rounded-md border p-3 text-sm ${
                  phuongThucTT === 'Trực tuyến'
                    ? 'border-[var(--accent-primary)] bg-[var(--bg-muted)]'
                    : 'border-[var(--border-subtle)]'
                }`}
              >
                <input
                  type="radio"
                  name="checkout-payment"
                  checked={phuongThucTT === 'Trực tuyến'}
                  onChange={() => {
                    setPhuongThucTT('Trực tuyến');
                    setQuote(null);
                  }}
                  className="storefront-choice-control mt-1"
                />
                <div>
                  <p className="font-medium">Trực tuyến (mô phỏng)</p>
                  <p className="text-xs text-[var(--text-secondary)]">
                    Thanh toán trực tuyến mô phỏng sau khi tạo đơn.
                  </p>
                </div>
              </label>
            </div>
          </section>

          <section className="storefront-panel space-y-3">
            <h2>Mã giảm giá và ghi chú</h2>
              {availableVouchers.length > 0 && (
                <label className="block space-y-1 text-sm">
                  <span>Voucher khả dụng</span>
                  <select className="h-9 w-full rounded-md border border-[var(--border-subtle)] bg-[var(--bg-surface)] px-2.5"
                    value={availableVouchers.some((voucher) => voucher.ChuoiMaSuDung === chuoiMaSuDung) ? chuoiMaSuDung : ''}
                    onChange={(event) => {
                      setChuoiMaSuDung(event.target.value);
                      setQuote(null);
                      setDiscountError(null);
                    }}>
                    <option value="">Chọn voucher</option>
                    {availableVouchers.map((voucher) => (
                      <option key={voucher.MaDinhDanh} value={voucher.ChuoiMaSuDung}>{voucher.TenChuongTrinh}</option>
                    ))}
                  </select>
                </label>
              )}
            <div className="flex flex-col gap-2 sm:flex-row">
              <Input
                value={chuoiMaSuDung}
                aria-label="Mã giảm giá"
                onChange={(e) => {
                  setChuoiMaSuDung(e.target.value);
                  setQuote(null);
                }}
                placeholder="Nhập mã giảm giá (nếu có)"
              />
              <Button
                type="button"
                variant="outline"
                disabled={!selectedAddressId || previewMutation.isPending}
                onClick={handlePreview}
              >
                <RefreshCw className="h-4 w-4" />
                {previewMutation.isPending ? 'Đang tính...' : 'Tính phí & Áp dụng'}
              </Button>
            </div>
            <ErrorBanner
              message={discountError?.message}
              code={discountError?.code}
            />

            <div className="space-y-1 pt-2">
              <label
                htmlFor="checkout-note"
                className="text-xs text-[var(--text-secondary)]"
              >
                Ghi chú chung cho đơn hàng (tối đa 250 ký tự)
              </label>
              <Input
                id="checkout-note"
                maxLength={250}
                value={ghiChuChung}
                onChange={(e) => setGhiChuChung(e.target.value)}
                placeholder="Ví dụ: Gọi khi đến cổng"
              />
            </div>
          </section>
        </div>

        <aside className="storefront-panel storefront-summary space-y-4">
          <h2>Tóm tắt đơn hàng</h2>

          {!quote ? (
            <div className="space-y-3 text-sm text-[var(--text-secondary)]">
              <p>
                Tiền hàng tạm tính:{' '}
                <strong className="text-[var(--text-primary)]">
                  {formatVnd(cart.TongTienHang)}
                </strong>
              </p>
              <p>
                Tính báo giá để xem phí giao và tổng tiền trước khi đặt. Báo giá có hiệu lực 10 phút.
              </p>
              <Button
                type="button"
                size="lg"
                className="w-full rounded-full"
                disabled={!selectedAddressId || previewMutation.isPending}
                onClick={handlePreview}
              >
                {previewMutation.isPending ? 'Đang tính báo giá...' : 'Tính báo giá'}
              </Button>
            </div>
          ) : (
            <div className="space-y-3 text-sm">
              <div className="flex items-center justify-between rounded-md bg-[var(--bg-muted)] px-3 py-2 text-xs">
                <span className="flex items-center gap-1.5 text-[var(--text-secondary)]">
                  <Clock className="h-3.5 w-3.5" />
                  Hiệu lực báo giá
                </span>
                <span
                  className={`font-mono font-semibold ${
                    isQuoteExpired
                      ? 'text-[var(--danger)]'
                      : 'text-[var(--accent-primary)]'
                  }`}
                >
                  {isQuoteExpired ? 'Đã hết hạn' : formatCountdown(remainingMs)}
                </span>
              </div>

              <div className="space-y-1.5 border-b border-[var(--border-subtle)] pb-3">
                <div className="flex justify-between">
                  <span className="text-[var(--text-secondary)]">Tổng tiền hàng</span>
                  <span className="tabular-nums">{formatVnd(quote.TongTienHang)}</span>
                </div>
                <div className="flex justify-between">
                  <span className="text-[var(--text-secondary)]">Giảm giá</span>
                  <span className="tabular-nums">-{formatVnd(quote.SoTienGiamGia)}</span>
                </div>
                <div className="flex justify-between">
                  <span className="text-[var(--text-secondary)]">Tiền món sau giảm</span>
                  <span className="tabular-nums">{formatVnd(quote.TienMonSauGiam)}</span>
                </div>
                <div className="flex justify-between">
                  <span className="text-[var(--text-secondary)]">Phí giao hàng</span>
                  <span className="tabular-nums">{formatVnd(quote.PhiGiaoHang)}</span>
                </div>
              </div>

              <div className="flex justify-between text-base font-semibold">
                <span>Tổng phải trả</span>
                <span className="tabular-nums text-[var(--accent-primary)]">
                  {formatVnd(quote.TongTienPhaiTra)}
                </span>
              </div>

              {isQuoteExpired ? (
                <Button
                  type="button"
                  variant="outline"
                  size="lg"
                  className="w-full rounded-full"
                  onClick={handlePreview}
                >
                  Tính lại báo giá
                </Button>
              ) : (
                <Button
                  type="button"
                  size="lg"
                  className="w-full rounded-full"
                  disabled={createMutation.isPending}
                  onClick={handlePlaceOrder}
                >
                  <ShoppingBag className="h-4 w-4" />
                  {createMutation.isPending ? 'Đang tạo đơn...' : 'Đặt hàng'}
                </Button>
              )}
            </div>
          )}
        </aside>
      </div>
    </div>
  );
}
