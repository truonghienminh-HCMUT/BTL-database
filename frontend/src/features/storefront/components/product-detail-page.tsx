import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { ArrowLeft, ShoppingCart, Star } from 'lucide-react';
import * as React from 'react';
import { Link, useLocation, useNavigate, useParams } from 'react-router-dom';

import { Badge } from '../../../components/ui/badge';
import { Button } from '../../../components/ui/button';
import { ErrorBanner } from '../../../components/ui/error-banner';
import { Input } from '../../../components/ui/input';
import { formatDateTime, formatVnd } from '../../../lib/api-client';
import { SqlApiError } from '../../../types/api';
import type { PhienBanMua } from '../../../types/storefront.types';
import { useAuth } from '../../auth/auth-context';
import { addCartItem } from '../../cart/api/cart-api';
import { submitOrderReview } from '../../orders/api/orders-api';
import {
  getProductReviewableOrders,
  getPublicMenu,
  getPublicProduct,
  getPublicProductReviews,
} from '../api/storefront-api';
import { ProductImage } from './product-image';

export function ProductDetailPage() {
  const { maSanPham = '' } = useParams();
  const { user, isCustomer } = useAuth();
  const navigate = useNavigate();
  const location = useLocation();
  const queryClient = useQueryClient();

  const [selectedVariantId, setSelectedVariantId] = React.useState('');
  const [soLuong, setSoLuong] = React.useState(1);
  const [ghiChu, setGhiChu] = React.useState('');
  const [selectedToppings, setSelectedToppings] = React.useState<
    Record<string, number>
  >({});
  const [reviewPage, setReviewPage] = React.useState(1);
  const [successMsg, setSuccessMsg] = React.useState<string | null>(null);
  const [showReviewForm, setShowReviewForm] = React.useState(false);
  const [selectedReviewTarget, setSelectedReviewTarget] = React.useState('');
  const [reviewStars, setReviewStars] = React.useState(5);
  const [reviewContent, setReviewContent] = React.useState('');
  const [reviewNotice, setReviewNotice] = React.useState<string | null>(null);

  const productQuery = useQuery({
    queryKey: ['public-product', maSanPham],
    queryFn: () => getPublicProduct(maSanPham),
    enabled: Boolean(maSanPham),
  });

  const reviewsQuery = useQuery({
    queryKey: ['public-product-reviews', maSanPham, reviewPage, user?.MaNguoiDung],
    queryFn: () => getPublicProductReviews(maSanPham, reviewPage, 5),
    enabled: Boolean(maSanPham),
  });

  const reviewableOrdersQuery = useQuery({
    queryKey: ['product-reviewable-orders', maSanPham, user?.MaNguoiDung],
    queryFn: () => getProductReviewableOrders(maSanPham),
    enabled: Boolean(maSanPham && user && isCustomer),
    refetchOnWindowFocus: true,
  });

  const reviewableOrders = reviewableOrdersQuery.data?.DanhSach ?? [];
  const activeReviewTarget = reviewableOrders.find(
    (item) => `${item.MaDonHang}:${item.STTDong}` === selectedReviewTarget,
  ) ?? reviewableOrders[0] ?? null;

  const createReviewMutation = useMutation({
    mutationFn: () => {
      if (!activeReviewTarget) throw new Error('Vui lòng chọn đơn hàng đã hoàn tất.');
      return submitOrderReview(activeReviewTarget.MaDonHang, {
        STTDong: activeReviewTarget.STTDong,
        SoSao: reviewStars,
        NoiDung: reviewContent.trim() || null,
      });
    },
    onSuccess: (created) => {
      setShowReviewForm(false);
      setReviewContent('');
      setReviewStars(5);
      setSelectedReviewTarget('');
      setReviewNotice(`Đã gửi đánh giá cho đơn ${created.MaDonHang}.`);
      setReviewPage(1);
      queryClient.invalidateQueries({ queryKey: ['public-product-reviews', maSanPham] });
      queryClient.invalidateQueries({ queryKey: ['product-reviewable-orders', maSanPham] });
      queryClient.invalidateQueries({ queryKey: ['my-order-detail', created.MaDonHang] });
    },
  });

  const mon = productQuery.data;
  const isDrink = mon?.LoaiSanPham === 'Đồ uống';
  const purchasableVariants = mon?.PhienBan.filter((variant) => variant.TrangThaiKhaDung === 'Đang bán') ?? [];
  const selectedVariant = purchasableVariants.find((variant) => variant.MaPhienBan === selectedVariantId)
    ?? purchasableVariants[0];

  const toppingsQuery = useQuery({
    queryKey: ['public-toppings'],
    queryFn: () =>
      getPublicMenu({ LoaiSanPham: 'Topping', Trang: 1, KichThuoc: 50 }),
    enabled: Boolean(isDrink),
  });

  const addMutation = useMutation({
    mutationFn: addCartItem,
    onSuccess: () => {
      queryClient.invalidateQueries({ queryKey: ['cart'] });
      setSuccessMsg('Đã thêm vào giỏ hàng.');
    },
  });

  const availableToppings = React.useMemo(() => {
    const list: { productName: string; variant: PhienBanMua }[] = [];
    for (const t of toppingsQuery.data?.DanhSach ?? []) {
      for (const v of t.PhienBan) {
        if (v.TrangThaiKhaDung === 'Đang bán') {
          list.push({ productName: t.TenSanPham, variant: v });
        }
      }
    }
    return list;
  }, [toppingsQuery.data]);

  function toggleTopping(maPhienBan: string) {
    setSelectedToppings((prev) => {
      const next = { ...prev };
      if (next[maPhienBan]) {
        delete next[maPhienBan];
      } else {
        next[maPhienBan] = 1;
      }
      return next;
    });
  }

  function changeToppingPerCup(maPhienBan: string, perCup: number) {
    setSelectedToppings((prev) => {
      const next = { ...prev };
      if (perCup <= 0) {
        delete next[maPhienBan];
      } else {
        next[maPhienBan] = perCup;
      }
      return next;
    });
  }

  function handleAddToCart(e: React.FormEvent) {
    e.preventDefault();
    setSuccessMsg(null);

    if (!user) {
      navigate('/login', { state: { from: location } });
      return;
    }
    if (!isCustomer) {
      return;
    }
    if (!selectedVariant) {
      return;
    }

    const toppingPayload = isDrink
      ? Object.entries(selectedToppings)
          .filter(([, perCup]) => perCup > 0)
          .map(([maPB, perCup]) => ({
            MaPhienBan: maPB,
            SoLuong: perCup * soLuong,
          }))
      : undefined;

    addMutation.mutate({
      MaPhienBan: selectedVariant.MaPhienBan,
      SoLuong: soLuong,
      GhiChuTuyChinh: ghiChu.trim() ? ghiChu.trim() : null,
      Topping:
        toppingPayload && toppingPayload.length > 0
          ? toppingPayload
          : undefined,
    });
  }

  const productError =
    productQuery.error instanceof SqlApiError ? productQuery.error : null;
  const addError =
    addMutation.error instanceof SqlApiError ? addMutation.error : null;

  if (productQuery.isLoading) {
    return (
      <p className="py-12 text-center text-sm text-[var(--text-secondary)]">
        Đang tải thông tin sản phẩm...
      </p>
    );
  }

  if (productQuery.isError || !mon) {
    return (
      <div className="space-y-4">
        <Button asChild variant="outline" size="sm">
          <Link to="/">
            <ArrowLeft className="h-4 w-4" />
            Quay lại thực đơn
          </Link>
        </Button>
        <ErrorBanner
          message={
            productError?.message ??
            productQuery.error?.message ??
            'Không tìm thấy sản phẩm.'
          }
          code={productError?.code}
        />
      </div>
    );
  }

  const reviews = reviewsQuery.data?.DanhSach ?? [];
  const totalReviews = reviewsQuery.data?.TongSo ?? 0;
  const totalReviewPages = Math.max(1, Math.ceil(totalReviews / 5));
  const perItemTotal = (selectedVariant?.GiaBanHienTai ?? 0) + availableToppings.reduce(
    (sum, { variant }) => sum + variant.GiaBanHienTai * (selectedToppings[variant.MaPhienBan] ?? 0),
    0,
  );

  return (
    <div className="space-y-8">
      <Link to="/" className="storefront-back-link">
        <ArrowLeft size={16} aria-hidden="true" />
        Quay lại thực đơn
      </Link>

      <div className="storefront-product-layout">
        <div className="storefront-product-media">
          <ProductImage
            mon={mon}
            loading="eager"
            className="aspect-square w-full rounded-[inherit] object-cover"
          />
        </div>

        <form onSubmit={handleAddToCart} className="storefront-panel space-y-6">
          <div className="space-y-2">
            <Badge variant="secondary">{mon.LoaiSanPham}</Badge>
            <h1 className="storefront-display-title">
              {mon.TenSanPham}
            </h1>
            {mon.MoTa && (
              <p className="text-sm text-[var(--text-secondary)]">{mon.MoTa}</p>
            )}
            {selectedVariant && (
              <p className="text-xl font-bold tabular-nums text-[var(--accent-primary)]">
                {formatVnd(selectedVariant.GiaBanHienTai)}
              </p>
            )}
          </div>

          <fieldset className="min-w-0 space-y-2">
            <legend className="px-0 text-sm font-semibold">Chọn phiên bản</legend>
            <div className="grid grid-cols-1 gap-2 sm:grid-cols-2">
              {mon.PhienBan.map((v) => {
                const disabled = v.TrangThaiKhaDung !== 'Đang bán';
                const selected = selectedVariant?.MaPhienBan === v.MaPhienBan;
                return (
                  <button
                    key={v.MaPhienBan}
                    type="button"
                    disabled={disabled}
                    aria-pressed={selected}
                    onClick={() => setSelectedVariantId(v.MaPhienBan)}
                    className={`flex flex-col items-start rounded-md border p-3 text-left transition-colors ${
                      selected
                        ? 'border-[var(--accent-primary)] bg-[var(--bg-muted)]'
                        : 'border-[var(--border-subtle)] bg-[var(--bg-card)]'
                    } ${disabled ? 'cursor-not-allowed opacity-50' : 'hover:border-[var(--accent-primary)]'}`}
                  >
                    <div className="flex w-full flex-wrap items-center justify-between gap-1.5">
                      <span className="font-medium">{v.TenPhienBan}</span>
                      <span className="font-semibold tabular-nums text-[var(--accent-primary)]">
                        {formatVnd(v.GiaBanHienTai)}
                      </span>
                    </div>
                    <span className="text-xs text-[var(--text-secondary)]">
                      {v.DungTichMl !== null ? `${v.DungTichMl} ml` : ''}
                      {v.KhoiLuongG !== null ? `${v.KhoiLuongG} g` : ''}
                      {disabled ? ` — ${v.TrangThaiKhaDung}` : ''}
                    </span>
                  </button>
                );
              })}
            </div>
          </fieldset>

          <div className="grid grid-cols-1 gap-4 sm:grid-cols-2">
            <div className="space-y-1">
              <label
                htmlFor="detail-qty"
                className="text-xs font-medium text-[var(--text-secondary)]"
              >
                Số lượng
              </label>
              <Input
                id="detail-qty"
                type="number"
                min={1}
                max={99}
                value={soLuong}
                onChange={(e) =>
                  setSoLuong(Math.max(1, Number(e.target.value) || 1))
                }
              />
            </div>

            <div className="space-y-1">
              <label
                htmlFor="detail-note"
                className="text-xs font-medium text-[var(--text-secondary)]"
              >
                Ghi chú tùy chỉnh (tối đa 250 ký tự)
              </label>
              <Input
                id="detail-note"
                maxLength={250}
                value={ghiChu}
                onChange={(e) => setGhiChu(e.target.value)}
                placeholder="Ví dụ: Ít đá, ít ngọt"
              />
            </div>
          </div>

          {isDrink && availableToppings.length > 0 && (
            <fieldset className="min-w-0 space-y-2 border-t border-[var(--border-subtle)] pt-2">
              <legend className="pr-2 text-sm font-semibold">
                Topping mua kèm (tự động nhân theo {soLuong} ly)
              </legend>
              <div className="space-y-2">
                {availableToppings.map(({ productName, variant }) => {
                  const perCup = selectedToppings[variant.MaPhienBan] ?? 0;
                  return (
                    <div
                      key={variant.MaPhienBan}
                      className="flex flex-wrap items-center justify-between gap-2 border-b border-[var(--border-subtle)] py-2 text-sm"
                    >
                      <label className="flex cursor-pointer items-center gap-2">
                        <input
                          type="checkbox"
                          className="storefront-choice-control"
                          checked={perCup > 0}
                          onChange={() => toggleTopping(variant.MaPhienBan)}
                        />
                        <span>
                          {productName} ({variant.TenPhienBan}) —{' '}
                          {formatVnd(variant.GiaBanHienTai)}
                        </span>
                      </label>
                      {perCup > 0 && (
                        <div className="flex items-center gap-2">
                          <span className="text-xs text-[var(--text-secondary)]">
                            {perCup}/ly ({perCup * soLuong} phần)
                          </span>
                          <Input
                            type="number"
                            aria-label={`Số phần ${productName} trên mỗi ly`}
                            min={1}
                            max={10}
                            value={perCup}
                            onChange={(e) =>
                              changeToppingPerCup(
                                variant.MaPhienBan,
                                Number(e.target.value) || 0,
                              )
                            }
                            className="h-8 w-16"
                          />
                        </div>
                      )}
                    </div>
                  );
                })}
              </div>
            </fieldset>
          )}

          <ErrorBanner
            message={addError?.message ?? addMutation.error?.message}
            code={addError?.code}
          />

          {successMsg && (
            <div role="status" className="flex flex-wrap items-center justify-between gap-2 rounded-md border border-[var(--accent-primary)]/40 bg-[var(--bg-muted)] px-3.5 py-2.5 text-sm">
              <span>{successMsg}</span>
              <Link
                to="/cart"
                className="font-medium text-[var(--accent-primary)] hover:underline"
              >
                Xem giỏ hàng
              </Link>
            </div>
          )}

          <div className="space-y-3 border-t border-[var(--border-subtle)] pt-4">
            {selectedVariant && (
              <div className="flex justify-between gap-3 text-sm font-semibold">
                <span>Tạm tính</span>
                <span className="tabular-nums text-[var(--accent-primary)]">{formatVnd(perItemTotal * soLuong)}</span>
              </div>
            )}
            <Button
              type="submit"
              size="lg"
              className="h-auto min-h-10 w-full whitespace-normal rounded-full py-2"
              disabled={!selectedVariant || addMutation.isPending || (Boolean(user) && !isCustomer)}
            >
              <ShoppingCart className="h-4 w-4 shrink-0" />
              {!selectedVariant
                ? 'Món tạm hết'
                : !user
                  ? 'Đăng nhập để thêm vào giỏ'
                  : !isCustomer
                    ? 'Tài khoản không có vai trò Khách hàng'
                    : addMutation.isPending
                      ? 'Đang thêm...'
                      : 'Thêm vào giỏ hàng'}
            </Button>
          </div>
        </form>
      </div>

      <section className="space-y-4 border-t border-[var(--border-subtle)] pt-8">
        <div className="flex flex-wrap items-center justify-between gap-3">
          <h2 className="text-xl font-semibold">
            Đánh giá từ khách hàng ({totalReviews})
          </h2>
          {(!user || isCustomer) && (
            <Button
              type="button"
              size="sm"
              variant={showReviewForm ? 'outline' : 'default'}
              onClick={() => {
                setReviewNotice(null);
                if (!user) {
                  navigate('/login', { state: { from: location } });
                  return;
                }
                setShowReviewForm((open) => !open);
              }}
            >
              <Star className="h-4 w-4" />
              {showReviewForm ? 'Đóng khung đánh giá' : 'Tạo đánh giá'}
            </Button>
          )}
        </div>

        {reviewNotice && (
          <p role="status" className="rounded-md border border-[var(--accent-primary)]/40 bg-[var(--bg-muted)] px-3.5 py-2.5 text-sm text-[var(--accent-primary)]">
            {reviewNotice}
          </p>
        )}

        {showReviewForm && user && isCustomer && (
          <div className="space-y-3 rounded-lg border border-[var(--border-subtle)] bg-[var(--bg-card)] p-4 text-sm">
            {reviewableOrdersQuery.isLoading ? (
              <p className="text-[var(--text-secondary)]">Đang kiểm tra đơn hàng đủ điều kiện đánh giá...</p>
            ) : reviewableOrders.length === 0 ? (
              <div className="space-y-2">
                <p className="font-medium">Chưa có đơn hàng đủ điều kiện để đánh giá sản phẩm này</p>
                <p className="text-xs text-[var(--text-secondary)]">
                  Mỗi đánh giá phải gắn liền với một đơn hàng đã <strong>Hoàn tất</strong> có mua sản phẩm này (và chưa được đánh giá trước đó).
                </p>
                <Button asChild size="sm" variant="outline">
                  <Link to="/orders">Xem đơn hàng của tôi</Link>
                </Button>
              </div>
            ) : (
              <form
                className="space-y-3"
                onSubmit={(event) => {
                  event.preventDefault();
                  createReviewMutation.mutate();
                }}
              >
                <div className="space-y-1">
                  <label htmlFor="product-review-order" className="text-xs font-medium text-[var(--text-secondary)]">
                    Đơn hàng gắn với đánh giá (bắt buộc)
                  </label>
                  <select
                    id="product-review-order"
                    value={activeReviewTarget ? `${activeReviewTarget.MaDonHang}:${activeReviewTarget.STTDong}` : ''}
                    onChange={(event) => setSelectedReviewTarget(event.target.value)}
                    className="h-9 w-full rounded-md border border-[var(--border-subtle)] bg-[var(--bg-surface)] px-2.5 text-sm"
                  >
                    {reviewableOrders.map((item) => (
                      <option
                        key={`${item.MaDonHang}:${item.STTDong}`}
                        value={`${item.MaDonHang}:${item.STTDong}`}
                      >
                        Đơn {item.MaDonHang} — {item.TenPhienBan} × {item.SoLuong} (đặt {formatDateTime(item.ThoiDiemDat)})
                      </option>
                    ))}
                  </select>
                </div>

                <div className="flex items-center gap-2">
                  <span className="text-xs font-medium text-[var(--text-secondary)]">Số sao:</span>
                  {[1, 2, 3, 4, 5].map((star) => (
                    <button
                      key={star}
                      type="button"
                      onClick={() => setReviewStars(star)}
                      aria-label={`${star} sao`}
                      aria-pressed={star === reviewStars}
                      className="text-[var(--accent-primary)]"
                    >
                      <Star className={`h-5 w-5 ${star <= reviewStars ? 'fill-current' : 'opacity-30'}`} />
                    </button>
                  ))}
                </div>

                <div className="space-y-1">
                  <label htmlFor="product-review-note" className="text-xs font-medium text-[var(--text-secondary)]">
                    Nhận xét (không bắt buộc, tối đa 1000 ký tự)
                  </label>
                  <Input
                    id="product-review-note"
                    maxLength={1000}
                    value={reviewContent}
                    onChange={(event) => setReviewContent(event.target.value)}
                    placeholder="Chia sẻ trải nghiệm của bạn về món này..."
                  />
                </div>

                <ErrorBanner
                  message={
                    createReviewMutation.error instanceof SqlApiError
                      ? createReviewMutation.error.message
                      : createReviewMutation.error?.message
                  }
                  code={createReviewMutation.error instanceof SqlApiError ? createReviewMutation.error.code : undefined}
                />

                <div className="flex justify-end gap-2">
                  <Button
                    type="button"
                    size="sm"
                    variant="outline"
                    disabled={createReviewMutation.isPending}
                    onClick={() => setShowReviewForm(false)}
                  >
                    Hủy
                  </Button>
                  <Button type="submit" size="sm" disabled={!activeReviewTarget || createReviewMutation.isPending}>
                    {createReviewMutation.isPending ? 'Đang gửi...' : 'Gửi đánh giá'}
                  </Button>
                </div>
              </form>
            )}
          </div>
        )}

        {reviewsQuery.isLoading ? (
          <p className="text-sm text-[var(--text-secondary)]">
            Đang tải đánh giá...
          </p>
        ) : reviews.length === 0 ? (
          <p className="text-sm text-[var(--text-secondary)]">
            Chưa có đánh giá nào cho sản phẩm này.
          </p>
        ) : (
          <div className="space-y-3">
            {reviews.map((rev) => (
              <div
                key={rev.MaDanhGia}
                className="space-y-1.5 rounded-lg border border-[var(--border-subtle)] bg-[var(--bg-card)] p-4"
              >
                <div className="flex items-center justify-between gap-2">
                  <div className="flex items-center gap-1 text-[var(--accent-primary)]">
                    {Array.from({ length: 5 }).map((_, idx) => (
                      <Star
                        key={idx}
                        className={`h-4 w-4 ${idx < rev.SoSao ? 'fill-current' : 'opacity-25'}`}
                      />
                    ))}
                  </div>
                  <span className="text-xs text-[var(--text-secondary)]">
                    {formatDateTime(rev.ThoiDiemTao)}
                  </span>
                </div>
                {rev.NoiDung && <p className="text-sm">{rev.NoiDung}</p>}
                {rev.DonHangCuaBan && (
                  <Link to={`/orders/${encodeURIComponent(rev.DonHangCuaBan)}`}
                    className="text-sm font-medium text-[var(--accent-primary)] underline underline-offset-2">
                    Xem đơn của bạn
                  </Link>
                )}
              </div>
            ))}

            {totalReviewPages > 1 && (
              <div className="flex items-center gap-2 pt-2">
                <Button
                  variant="outline"
                  size="sm"
                  disabled={reviewPage <= 1}
                  onClick={() => setReviewPage((p) => Math.max(1, p - 1))}
                >
                  Trước
                </Button>
                <span className="text-xs text-[var(--text-secondary)]">
                  Trang {reviewPage} / {totalReviewPages}
                </span>
                <Button
                  variant="outline"
                  size="sm"
                  disabled={reviewPage >= totalReviewPages}
                  onClick={() =>
                    setReviewPage((p) => Math.min(totalReviewPages, p + 1))
                  }
                >
                  Sau
                </Button>
              </div>
            )}
          </div>
        )}
      </section>
    </div>
  );
}
