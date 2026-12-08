import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { ArrowLeft, Coffee, ShoppingCart, Star } from 'lucide-react';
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
import {
  getPublicMenu,
  getPublicProduct,
  getPublicProductReviews,
} from '../api/storefront-api';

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

  const productQuery = useQuery({
    queryKey: ['public-product', maSanPham],
    queryFn: () => getPublicProduct(maSanPham),
    enabled: Boolean(maSanPham),
  });

  const reviewsQuery = useQuery({
    queryKey: ['public-product-reviews', maSanPham, reviewPage],
    queryFn: () => getPublicProductReviews(maSanPham, reviewPage, 5),
    enabled: Boolean(maSanPham),
  });

  const mon = productQuery.data;
  const isDrink = mon?.LoaiSanPham === 'Đồ uống';

  const toppingsQuery = useQuery({
    queryKey: ['public-toppings'],
    queryFn: () =>
      getPublicMenu({ LoaiSanPham: 'Topping', Trang: 1, KichThuoc: 50 }),
    enabled: Boolean(isDrink),
  });

  React.useEffect(() => {
    if (mon && !selectedVariantId) {
      const firstAvailable = mon.PhienBan.find(
        (v) => v.TrangThaiKhaDung === 'Đang bán',
      );
      if (firstAvailable) {
        setSelectedVariantId(firstAvailable.MaPhienBan);
      }
    }
  }, [mon, selectedVariantId]);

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
    if (!selectedVariantId) {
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
      MaPhienBan: selectedVariantId,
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

  return (
    <div className="space-y-8">
      <Button asChild variant="outline" size="sm">
        <Link to="/">
          <ArrowLeft className="h-4 w-4" />
          Quay lại thực đơn
        </Link>
      </Button>

      <div className="grid grid-cols-1 gap-8 lg:grid-cols-2">
        <div className="space-y-4">
          {mon.HinhAnh[0] ? (
            <img
              src={mon.HinhAnh[0]}
              alt={mon.TenSanPham}
              className="aspect-square w-full rounded-lg border border-[var(--border-subtle)] object-cover"
            />
          ) : (
            <div className="flex aspect-square w-full items-center justify-center rounded-lg border border-[var(--border-subtle)] bg-[var(--bg-muted)]">
              <Coffee className="h-16 w-16 text-[var(--accent-primary)]/50" />
            </div>
          )}
        </div>

        <form onSubmit={handleAddToCart} className="space-y-6">
          <div className="space-y-2">
            <Badge variant="secondary">{mon.LoaiSanPham}</Badge>
            <h1 className="text-3xl font-semibold tracking-tight">
              {mon.TenSanPham}
            </h1>
            {mon.MoTa && (
              <p className="text-sm text-[var(--text-secondary)]">{mon.MoTa}</p>
            )}
          </div>

          <div className="space-y-2">
            <p className="text-sm font-medium">Chọn phiên bản</p>
            <div className="grid grid-cols-1 gap-2 sm:grid-cols-2">
              {mon.PhienBan.map((v) => {
                const disabled = v.TrangThaiKhaDung !== 'Đang bán';
                const selected = selectedVariantId === v.MaPhienBan;
                return (
                  <button
                    key={v.MaPhienBan}
                    type="button"
                    disabled={disabled}
                    onClick={() => setSelectedVariantId(v.MaPhienBan)}
                    className={`flex flex-col items-start rounded-md border p-3 text-left transition-colors ${
                      selected
                        ? 'border-[var(--accent-primary)] bg-[var(--bg-muted)]'
                        : 'border-[var(--border-subtle)] bg-[var(--bg-card)]'
                    } ${disabled ? 'cursor-not-allowed opacity-50' : 'hover:border-[var(--accent-primary)]'}`}
                  >
                    <div className="flex w-full items-center justify-between gap-2">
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
          </div>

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
            <div className="space-y-2 rounded-lg border border-[var(--border-subtle)] bg-[var(--bg-card)] p-4">
              <p className="text-sm font-medium">
                Topping mua kèm (tự động nhân theo {soLuong} ly)
              </p>
              <div className="space-y-2">
                {availableToppings.map(({ productName, variant }) => {
                  const perCup = selectedToppings[variant.MaPhienBan] ?? 0;
                  return (
                    <div
                      key={variant.MaPhienBan}
                      className="flex items-center justify-between gap-3 text-sm"
                    >
                      <label className="flex cursor-pointer items-center gap-2">
                        <input
                          type="checkbox"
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
            </div>
          )}

          <ErrorBanner
            message={addError?.message ?? addMutation.error?.message}
            code={addError?.code}
          />

          {successMsg && (
            <div className="flex items-center justify-between rounded-md border border-[var(--accent-primary)]/40 bg-[var(--bg-muted)] px-3.5 py-2.5 text-sm">
              <span>{successMsg}</span>
              <Link
                to="/cart"
                className="font-medium text-[var(--accent-primary)] hover:underline"
              >
                Xem giỏ hàng
              </Link>
            </div>
          )}

          <Button
            type="submit"
            className="w-full"
            disabled={
              !selectedVariantId ||
              addMutation.isPending ||
              (Boolean(user) && !isCustomer)
            }
          >
            <ShoppingCart className="h-4 w-4" />
            {!user
              ? 'Đăng nhập để thêm vào giỏ'
              : !isCustomer
                ? 'Tài khoản không có vai trò Khách hàng'
                : addMutation.isPending
                  ? 'Đang thêm...'
                  : 'Thêm vào giỏ hàng'}
          </Button>
        </form>
      </div>

      <section className="space-y-4 border-t border-[var(--border-subtle)] pt-8">
        <h2 className="text-xl font-semibold">
          Đánh giá từ khách hàng ({totalReviews})
        </h2>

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
