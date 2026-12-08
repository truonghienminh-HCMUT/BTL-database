import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { AlertTriangle, Minus, Plus, ShoppingCart, Trash2 } from 'lucide-react';
import * as React from 'react';
import { Link } from 'react-router-dom';

import { StorefrontPageHeader } from '../../../components/layout/storefront-page-header';
import { Button } from '../../../components/ui/button';
import { ErrorBanner } from '../../../components/ui/error-banner';
import { formatVnd } from '../../../lib/api-client';
import { SqlApiError } from '../../../types/api';
import type { DongGio } from '../../../types/cart-order.types';
import { deleteCartItem, getCart, updateCartItem } from '../api/cart-api';

export function CartPage() {
  const queryClient = useQueryClient();

  const cartQuery = useQuery({
    queryKey: ['cart'],
    queryFn: getCart,
  });

  const updateMutation = useMutation({
    mutationFn: ({
      sttDong,
      maGioHang,
      soLuong,
    }: {
      sttDong: number;
      maGioHang: string;
      soLuong: number;
    }) => updateCartItem(sttDong, { MaGioHang: maGioHang, SoLuong: soLuong }),
    onSuccess: (updated) => {
      queryClient.setQueryData(['cart'], updated);
    },
    onError: (err) => {
      if (err instanceof SqlApiError && Number(err.code) === 57006) {
        queryClient.invalidateQueries({ queryKey: ['cart'] });
      }
    },
  });

  const deleteMutation = useMutation({
    mutationFn: ({
      sttDong,
      maGioHang,
    }: {
      sttDong: number;
      maGioHang: string;
    }) => deleteCartItem(sttDong, maGioHang),
    onSuccess: (updated) => {
      queryClient.setQueryData(['cart'], updated);
    },
    onError: (err) => {
      if (err instanceof SqlApiError && Number(err.code) === 57006) {
        queryClient.invalidateQueries({ queryKey: ['cart'] });
      }
    },
  });

  const cart = cartQuery.data;
  const grouped = React.useMemo(() => {
    const items = cart?.DanhSach ?? [];
    const mains = items.filter((i) => i.STTDongMuaKem === null);
    const toppingMap = new Map<number, DongGio[]>();
    for (const item of items) {
      if (item.STTDongMuaKem !== null) {
        const list = toppingMap.get(item.STTDongMuaKem) ?? [];
        list.push(item);
        toppingMap.set(item.STTDongMuaKem, list);
      }
    }
    return mains.map((main) => ({
      main,
      toppings: toppingMap.get(main.STTDong) ?? [],
    }));
  }, [cart]);

  const hasUnavailable = (cart?.DanhSach ?? []).some((item) => !item.CoTheDat);
  const isUpdatingCart = updateMutation.isPending || deleteMutation.isPending;
  const error =
    (updateMutation.error instanceof SqlApiError ? updateMutation.error : null) ??
    (deleteMutation.error instanceof SqlApiError ? deleteMutation.error : null) ??
    (cartQuery.error instanceof SqlApiError ? cartQuery.error : null);

  return (
    <div className="space-y-6">
      <StorefrontPageHeader
        title="Giỏ hàng"
        back={{ to: '/', label: 'Tiếp tục chọn món' }}
        description={grouped.length > 0 ? `${grouped.length} dòng món trong giỏ` : undefined}
      />

      <ErrorBanner
        message={
          error?.message ??
          updateMutation.error?.message ??
          deleteMutation.error?.message ??
          cartQuery.error?.message
        }
        code={error?.code}
      />

      {hasUnavailable && (
        <div className="flex items-start gap-2.5 rounded-md border border-[var(--danger)]/40 bg-[var(--danger)]/10 px-4 py-3 text-sm text-[var(--danger)]">
          <AlertTriangle className="mt-0.5 h-4 w-4 shrink-0" />
          <span>
            Giỏ hàng có sản phẩm hoặc phiên bản hiện không thể đặt. Vui lòng xóa dòng không khả dụng trước khi thanh toán.
          </span>
        </div>
      )}

      {cartQuery.isLoading ? (
        <p role="status" className="py-12 text-center text-sm text-[var(--text-secondary)]">
          Đang tải giỏ hàng...
        </p>
      ) : !cart?.MaGioHang || grouped.length === 0 ? (
        <div className="storefront-panel flex flex-col items-center justify-center gap-4 py-14 text-center">
          <ShoppingCart className="h-10 w-10 text-[var(--text-secondary)]/50" />
          <p className="text-sm text-[var(--text-secondary)]">
            Giỏ hàng của bạn đang trống.
          </p>
          <Button asChild size="sm">
            <Link to="/">Xem thực đơn</Link>
          </Button>
        </div>
      ) : (
        <div className="storefront-order-grid">
          <div className="min-w-0 space-y-4">
            {grouped.map(({ main, toppings }) => {
              const maGioHang = cart.MaGioHang!;
              const lineTotal =
                main.ThanhTien +
                toppings.reduce((sum, t) => sum + t.ThanhTien, 0);

              return (
                <article
                  key={main.STTDong}
                  className="storefront-panel space-y-3"
                >
                  <div className="flex flex-wrap items-start justify-between gap-3">
                    <div className="min-w-0 space-y-1">
                      <div className="flex items-center gap-2">
                        <h2 className="text-lg font-semibold">{main.TenSanPham}</h2>
                        {!main.CoTheDat && (
                          <span className="rounded bg-[var(--danger)]/15 px-2 py-0.5 text-xs font-medium text-[var(--danger)]">
                            Không thể đặt
                          </span>
                        )}
                      </div>
                      <p className="text-sm text-[var(--text-secondary)]">{main.TenPhienBan} — {formatVnd(main.GiaBanHienTai)}</p>
                      {main.GhiChuTuyChinh && (
                        <p className="text-xs text-[var(--text-secondary)]">
                          Ghi chú: {main.GhiChuTuyChinh}
                        </p>
                      )}
                    </div>

                    <div className="flex items-center gap-2">
                      <Button
                        type="button"
                        variant="outline"
                        size="sm"
                        disabled={main.SoLuong <= 1 || isUpdatingCart}
                        aria-label={`Giảm số lượng ${main.TenSanPham}`}
                        onClick={() =>
                          updateMutation.mutate({
                            sttDong: main.STTDong,
                            maGioHang,
                            soLuong: main.SoLuong - 1,
                          })
                        }
                      >
                        <Minus className="h-3.5 w-3.5" />
                      </Button>
                      <span className="w-8 text-center text-sm font-medium tabular-nums">
                        {main.SoLuong}
                      </span>
                      <Button
                        type="button"
                        variant="outline"
                        size="sm"
                        disabled={isUpdatingCart}
                        aria-label={`Tăng số lượng ${main.TenSanPham}`}
                        onClick={() =>
                          updateMutation.mutate({
                            sttDong: main.STTDong,
                            maGioHang,
                            soLuong: main.SoLuong + 1,
                          })
                        }
                      >
                        <Plus className="h-3.5 w-3.5" />
                      </Button>
                      <Button
                        type="button"
                        variant="ghost"
                        size="sm"
                        disabled={isUpdatingCart}
                        onClick={() =>
                          deleteMutation.mutate({
                            sttDong: main.STTDong,
                            maGioHang,
                          })
                        }
                        className="text-[var(--danger)] hover:text-[var(--danger)]"
                        aria-label={`Xóa ${main.TenSanPham} khỏi giỏ`}
                      >
                        <Trash2 className="h-4 w-4" />
                      </Button>
                    </div>
                  </div>

                  {toppings.length > 0 && (
                    <div className="space-y-1 border-t border-[var(--border-subtle)] pt-2 text-xs text-[var(--text-secondary)]">
                      <p className="font-medium text-[var(--text-primary)]">
                        Topping kèm:
                      </p>
                      {toppings.map((t) => (
                        <div
                          key={t.STTDong}
                          className="flex items-center justify-between gap-2"
                        >
                          <span>
                            {t.TenSanPham} ({t.TenPhienBan}) × {t.SoLuong}
                            {!t.CoTheDat ? ' [Không thể đặt]' : ''}
                          </span>
                          <span className="tabular-nums">
                            {formatVnd(t.ThanhTien)}
                          </span>
                        </div>
                      ))}
                    </div>
                  )}

                  <div className="flex justify-end border-t border-[var(--border-subtle)] pt-2 text-sm font-semibold tabular-nums text-[var(--accent-primary)]">
                    Thành tiền: {formatVnd(lineTotal)}
                  </div>
                </article>
              );
            })}
          </div>

          <aside className="storefront-panel storefront-summary space-y-4">
            <h2>Tạm tính</h2>
            <div className="flex items-center justify-between text-sm">
              <span className="text-[var(--text-secondary)]">Tổng tiền hàng</span>
              <span className="text-base font-semibold tabular-nums text-[var(--accent-primary)]">
                {formatVnd(cart.TongTienHang)}
              </span>
            </div>
            <p className="text-xs text-[var(--text-secondary)]">
              Phí giao hàng (15.000 đ tại TP. Hồ Chí Minh) và mã giảm giá sẽ được tính ở bước đặt hàng.
            </p>
            {hasUnavailable || isUpdatingCart ? (
              <Button size="lg" className="w-full rounded-full" disabled>Tiến hành đặt hàng</Button>
            ) : (
              <Button asChild size="lg" className="w-full rounded-full">
                <Link to="/checkout">Tiến hành đặt hàng</Link>
              </Button>
            )}
          </aside>
        </div>
      )}
    </div>
  );
}
