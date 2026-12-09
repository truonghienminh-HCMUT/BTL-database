import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { ChevronDown, Plus, Search, Tag, Trash2, X } from 'lucide-react';
import { useDeferredValue, useState } from 'react';
import { Link, useNavigate } from 'react-router-dom';

import { Button } from '../../../components/ui/button';
import { ErrorBanner } from '../../../components/ui/error-banner';
import { Input } from '../../../components/ui/input';
import { formatVnd, randomHex } from '../../../lib/api-client';
import type { Mon } from '../../../types/storefront.types';
import { getPublicCategories, getPublicMenu } from '../../storefront/api/storefront-api';
import { useVouchers } from '../../vouchers/voucher-api';
import { createCounterOrder } from '../api/admin-orders-api';

type MenuOption = { id: string; title: string; variantName: string; price: number; isDrink: boolean };
type ToppingLine = MenuOption & { portions: number };
type OrderLine = MenuOption & { key: string; quantity: number; note: string; toppings: ToppingLine[] };
const pageSize = 12;
const maxLines = 50;
const maxQuantity = 2147483647;
const pagerNumbers = Array.from({ length: 10 }, (_, index) => index + 1);
const selectClass = 'h-9 w-full rounded-md border border-[var(--border-subtle)] bg-[var(--bg-surface)] px-2.5 text-sm';

function menuOptions(product: Mon): MenuOption[] {
  return product.PhienBan.filter((variant) => variant.TrangThaiKhaDung === 'Đang bán').map((variant) => ({
    id: variant.MaPhienBan,
    title: `${product.TenSanPham} (${variant.TenPhienBan})`,
    variantName: variant.TenPhienBan,
    price: variant.GiaBanHienTai,
    isDrink: product.LoaiSanPham === 'Đồ uống',
  }));
}

async function getCounterToppings() {
  const filters = { LoaiSanPham: 'Topping' as const, KichThuoc: 100 };
  const first = await getPublicMenu({ ...filters, Trang: 1 });
  const options = first.DanhSach.flatMap(menuOptions);
  const pageCount = Math.ceil(first.TongSo / filters.KichThuoc);
  for (let page = 2; page <= pageCount; page++) {
    const { DanhSach } = await getPublicMenu({ ...filters, Trang: page });
    options.push(...DanhSach.flatMap(menuOptions));
  }
  return options;
}

function lineTotal(line: OrderLine) {
  const toppingPrice = line.toppings.reduce((sum, topping) => sum + topping.price * topping.portions, 0);
  return (line.price + toppingPrice) * line.quantity;
}

export function CounterOrderForm() {
  const navigate = useNavigate();
  const queryClient = useQueryClient();
  const [requestId] = useState(() => 'DH' + randomHex(8).toUpperCase());
  const [keyword, setKeyword] = useState('');
  const [categoryId, setCategoryId] = useState('');
  const [page, setPage] = useState(1);
  const [customerName, setCustomerName] = useState('');
  const [voucherCode, setVoucherCode] = useState('');
  const [pagerNumber, setPagerNumber] = useState<number | null>(null);
  const [note, setNote] = useState('');
  const [lines, setLines] = useState<OrderLine[]>([]);
  const productSearch = useDeferredValue(keyword.trim());
  const showMenu = Boolean(categoryId || productSearch);

  const categories = useQuery({ queryKey: ['public-categories'], queryFn: getPublicCategories });
  const vouchers = useVouchers();
  const menu = useQuery({
    queryKey: ['counter-menu', categoryId, productSearch, page],
    queryFn: () => getPublicMenu({
      TuKhoa: productSearch || undefined,
      MaDanhMuc: categoryId || undefined,
      Trang: page,
      KichThuoc: pageSize,
    }),
    enabled: showMenu,
  });
  const toppings = useQuery({
    queryKey: ['counter-menu', 'toppings'],
    queryFn: getCounterToppings,
    enabled: lines.some((line) => line.isDrink),
  });
  const order = useMutation({
    mutationFn: () => createCounterOrder({
      MaYeuCau: requestId,
      TenKhachHang: customerName.trim() || null,
      ChuoiMaSuDung: voucherCode.trim() || null,
      ViTriTaiQuan: pagerNumber === null ? null : `Thẻ rung ${pagerNumber}`,
      GhiChuChung: note.trim() || null,
      DanhSach: lines.map((line) => ({
        MaPhienBan: line.id,
        SoLuong: line.quantity,
        GhiChuTuyChinh: line.note.trim() || null,
        Topping: line.toppings.map((topping) => ({
          MaPhienBan: topping.id,
          SoLuong: topping.portions * line.quantity,
        })),
      })),
    }),
    onSuccess: (created) => {
      void queryClient.invalidateQueries({ queryKey: ['admin-orders'] });
      navigate(`/admin/orders/${encodeURIComponent(created.MaDonHang)}`, { replace: true });
    },
  });

  const productRows = menu.data?.DanhSach ?? [];
  const activeVouchers = vouchers.data?.DanhSach ?? [];
  const rootCategories = categories.data?.filter((category) => category.MaDanhMucCha === null) ?? [];
  const totalPages = Math.max(1, Math.ceil((menu.data?.TongSo ?? 0) / pageSize));
  const total = lines.reduce((sum, line) => sum + lineTotal(line), 0);
  const normalizedVoucher = voucherCode.trim().toLowerCase();
  const matchedVoucher = normalizedVoucher
    ? activeVouchers.find((item) => item.ChuoiMaSuDung.toLowerCase() === normalizedVoucher) ?? null
    : null;
  const estimatedDiscount = matchedVoucher && total >= matchedVoucher.GiaTriDonToiThieu
    ? matchedVoucher.LoaiGiam === 'Số tiền'
      ? Math.min(matchedVoucher.GiaTriGiam, total)
      : Math.min(
        matchedVoucher.MucGiamToiDa ?? total,
        Math.round((total * matchedVoucher.GiaTriGiam) / 100),
      )
    : 0;
  const payableTotal = Math.max(0, total - estimatedDiscount);
  const isValidQuantity = (value: number) => Number.isInteger(value) && value > 0 && value <= maxQuantity;
  const quantitiesValid = lines.every((line) => isValidQuantity(line.quantity) &&
    line.toppings.every((topping) => isValidQuantity(topping.portions) &&
      isValidQuantity(topping.portions * line.quantity)));
  const canSubmit = lines.length > 0 && quantitiesValid && Number.isSafeInteger(total) && total > 0 && !order.isPending;

  function addItem(option: MenuOption) {
    setLines((current) => current.length < maxLines
      ? [...current, { ...option, key: randomHex(8), quantity: 1, note: '', toppings: [] }]
      : current);
  }

  function editLine(key: string, update: Partial<OrderLine>) {
    setLines((current) => current.map((line) => line.key === key ? { ...line, ...update } : line));
  }

  const menuResults = (
    <>
      <ErrorBanner message={menu.error?.message} />
      {menu.isPending && <p role="status" className="py-2 text-sm text-[var(--text-secondary)]">Đang tải thực đơn…</p>}
      {menu.isSuccess && !productRows.length && (
        <p className="py-2 text-sm text-[var(--text-secondary)]">
          {productSearch ? `Không tìm thấy món khớp với “${productSearch}”.` : 'Danh mục này chưa có món.'}
        </p>
      )}
      <ul className="divide-y divide-[var(--border-subtle)]">
        {productRows.map((product) => {
          const options = menuOptions(product);
          return (
            <li key={product.MaSanPham} className="min-w-0 space-y-2 py-3">
              <h3 className="wrap-break-word font-medium">{product.TenSanPham}</h3>
              <div className="flex flex-wrap gap-2">
                {options.map((option) => (
                  <Button key={option.id} type="button" size="sm" variant="outline" className="h-auto min-h-8 whitespace-normal"
                    disabled={order.isPending || lines.length >= maxLines}
                    aria-label={`Thêm ${option.title}, ${formatVnd(option.price)}`}
                    onClick={() => addItem(option)}>
                    <Plus size={14} aria-hidden="true" /> {option.variantName} / {formatVnd(option.price)}
                  </Button>
                ))}
                {!options.length && <span className="text-xs text-[var(--text-secondary)]">Chưa có phiên bản đang bán</span>}
              </div>
            </li>
          );
        })}
      </ul>
      {(page > 1 || totalPages > 1) && (
        <div className="flex flex-wrap items-center justify-center gap-2 pt-2 text-sm">
          <Button type="button" size="sm" variant="outline" disabled={page === 1} onClick={() => setPage(page - 1)}>Trang trước</Button>
          <span>{page} / {totalPages}</span>
          <Button type="button" size="sm" variant="outline" disabled={page >= totalPages} onClick={() => setPage(page + 1)}>Trang sau</Button>
        </div>
      )}
    </>
  );

  return (
    <div className="space-y-5">
      <div className="flex flex-wrap items-center justify-between gap-3">
        <h1 className="text-2xl font-semibold tracking-tight">Đặt món tại quán</h1>
        <Button asChild variant="outline"><Link to="/admin/orders">Xem danh sách đơn</Link></Button>
      </div>

      <div className="grid items-start gap-5 xl:grid-cols-[minmax(0,1.25fr)_minmax(0,1fr)]">
        <section className="min-w-0 space-y-4 rounded-xl border border-[var(--border-subtle)] bg-[var(--bg-card)] p-4 sm:p-5" aria-labelledby="counter-menu-title">
          <div className="flex flex-wrap items-center justify-between gap-3">
            <div className="flex items-baseline gap-3">
              <h2 id="counter-menu-title" className="text-base font-semibold">Thực đơn</h2>
              <a href="#counter-bill" className="text-sm underline underline-offset-2 xl:hidden" aria-live="polite">
                Xem đơn ({lines.length})
              </a>
            </div>
            <label className="relative w-full sm:w-64">
              <span className="sr-only">Tìm món hoặc size</span>
              <Search className="pointer-events-none absolute top-2.5 left-3 size-4 text-[var(--text-secondary)]" aria-hidden="true" />
              <Input className="pl-9" type="search" value={keyword} maxLength={120} placeholder="Tìm món hoặc size"
                onChange={(event) => { setKeyword(event.target.value); setPage(1); }} />
            </label>
          </div>
          <ErrorBanner message={categories.error?.message} />
          {categories.isPending && <p role="status" className="text-sm text-[var(--text-secondary)]">Đang tải danh mục…</p>}
          <ul className="space-y-2" aria-label="Danh mục thực đơn">
            {rootCategories.map((category) => {
              const expanded = categoryId === category.MaDanhMuc;
              const panelId = `counter-category-${encodeURIComponent(category.MaDanhMuc)}`;
              return (
                <li key={category.MaDanhMuc} className="rounded-lg border border-[var(--border-subtle)]">
                  <button type="button" aria-expanded={expanded} aria-controls={panelId}
                    className="flex w-full items-center justify-between gap-2 rounded-lg px-3 py-2.5 text-left text-sm font-semibold hover:bg-[var(--bg-muted)] aria-expanded:bg-[var(--bg-muted)]"
                    onClick={() => {
                      setCategoryId(expanded ? '' : category.MaDanhMuc);
                      setPage(1);
                    }}>
                    <span className="min-w-0 wrap-break-word">{category.TenDanhMuc}</span>
                    <ChevronDown size={16} className={expanded ? 'shrink-0 rotate-180' : 'shrink-0'} aria-hidden="true" />
                  </button>
                  <div id={panelId} hidden={!expanded} className="px-3 pb-3">
                    {expanded && menuResults}
                  </div>
                </li>
              );
            })}
          </ul>
          {!categoryId && productSearch && (
            <section className="border-t border-[var(--border-subtle)] pt-3" aria-label="Kết quả tìm kiếm">
              {menuResults}
            </section>
          )}
        </section>

        <form id="counter-bill"
          className="min-w-0 scroll-mt-4 rounded-xl border border-[var(--border-subtle)] bg-[var(--bg-card)] p-4 sm:p-5 xl:sticky xl:top-4 xl:max-h-[calc(100dvh-2rem)] xl:overflow-y-auto"
          onSubmit={(event) => { event.preventDefault(); if (canSubmit) order.mutate(); }}>
          <fieldset disabled={order.isPending} className="min-w-0 space-y-4">
            <legend className="mb-3 text-base font-semibold">Phiếu gọi món</legend>
            <div className="min-w-0 space-y-2">
              <label className="block space-y-1 text-sm">
                <span>Tên khách hàng (không bắt buộc)</span>
                <Input value={customerName}
                  placeholder="Nhập tên khách hoặc để trống (Khách lẻ)" maxLength={120}
                  onChange={(event) => setCustomerName(event.target.value)} />
              </label>
            </div>

            <fieldset className="min-w-0 space-y-2">
              <legend className="text-sm font-medium">Thẻ rung</legend>
              <div className="grid grid-cols-5 gap-2 sm:grid-cols-10 xl:grid-cols-5 2xl:grid-cols-10">
                {pagerNumbers.map((number) => (
                  <Button key={number} type="button" size="sm" className="w-full tabular-nums"
                    variant={pagerNumber === number ? 'default' : 'outline'}
                    aria-label={`Thẻ rung ${number}`} aria-pressed={pagerNumber === number}
                    onClick={() => setPagerNumber((current) => current === number ? null : number)}>
                    {number}
                  </Button>
                ))}
              </div>
            </fieldset>

            <ul className="divide-y divide-[var(--border-subtle)] border-y border-[var(--border-subtle)]" aria-label="Món đã chọn">
              {!lines.length && <li className="py-4 text-sm text-[var(--text-secondary)]">Chưa có món. Chọn phiên bản ở thực đơn để thêm vào đơn.</li>}
              {lines.map((line) => (
                <li key={line.key} className="space-y-2 py-3">
                  <div className="flex items-baseline justify-between gap-2 text-sm">
                    <p className="min-w-0 wrap-break-word font-medium">{line.title}</p>
                    <strong className="shrink-0 tabular-nums">{formatVnd(lineTotal(line))}</strong>
                  </div>
                  <div className="flex items-center gap-2">
                    <Input type="number" className="w-[4.75rem] shrink-0" min={1} max={maxQuantity} required
                      aria-label={`Số lượng ${line.title}`} value={line.quantity || ''}
                      onChange={(event) => editLine(line.key, { quantity: event.target.valueAsNumber || 0 })} />
                    <Input className="min-w-0 flex-1" maxLength={250} value={line.note}
                      aria-label={`Ghi chú ${line.title}`} placeholder="Ít đá, ít đường…"
                      onChange={(event) => editLine(line.key, { note: event.target.value })} />
                    <Button type="button" size="icon" variant="ghost" aria-label={`Xóa ${line.title}`}
                      onClick={() => setLines((current) => current.filter((item) => item.key !== line.key))}>
                      <Trash2 size={16} aria-hidden="true" />
                    </Button>
                  </div>
                  {line.isDrink && (
                    <>
                      <select className={selectClass} value="" aria-label={`Thêm topping cho ${line.title}`}
                        disabled={line.toppings.length >= maxLines || !toppings.data?.length}
                        onChange={(event) => {
                          const topping = toppings.data?.find((item) => item.id === event.target.value);
                          if (topping) editLine(line.key, { toppings: [...line.toppings, { ...topping, portions: 1 }] });
                        }}>
                        <option value="">{toppings.isPending ? 'Đang tải topping…' : toppings.data?.length ? 'Thêm topping' : 'Không có topping đang bán'}</option>
                        {toppings.data?.filter((item) => !line.toppings.some((selected) => selected.id === item.id))
                          .map((item) => <option key={item.id} value={item.id}>{item.title} / {formatVnd(item.price)}</option>)}
                      </select>
                      {line.toppings.map((topping) => (
                        <div key={topping.id} className="flex flex-wrap items-center gap-2 rounded-md bg-[var(--bg-muted)] px-2 py-1 text-xs">
                          <span className="min-w-24 flex-1">{topping.title}</span>
                          <Input type="number" min={1} max={maxQuantity} required className="h-8 w-16"
                            aria-label={`Số phần ${topping.title} mỗi ly ${line.title}`} value={topping.portions || ''}
                            onChange={(event) => {
                              const portions = event.target.valueAsNumber || 0;
                              editLine(line.key, { toppings: line.toppings.map((item) =>
                                item.id === topping.id ? { ...item, portions } : item) });
                            }} />
                          <span>phần mỗi ly</span>
                          <Button type="button" size="icon" variant="ghost" className="size-8"
                            aria-label={`Bỏ topping ${topping.title}`}
                            onClick={() => editLine(line.key, { toppings: line.toppings.filter((item) => item.id !== topping.id) })}>
                            <Trash2 size={14} aria-hidden="true" />
                          </Button>
                        </div>
                      ))}
                    </>
                  )}
                </li>
              ))}
            </ul>
            {lines.length >= maxLines && <p className="text-xs text-[var(--text-secondary)]">Mỗi đơn có tối đa {maxLines} dòng món.</p>}
            <div className="space-y-2">
              <label className="block space-y-1 text-sm">
                <span className="inline-flex items-center gap-1.5">
                  <Tag size={14} aria-hidden="true" />
                  Mã giảm giá (không bắt buộc)
                </span>
                <div className="flex items-center gap-2">
                  <Input value={voucherCode} maxLength={32} placeholder="Nhập mã hoặc chọn voucher bên dưới"
                    onChange={(event) => setVoucherCode(event.target.value)} />
                  {voucherCode && (
                    <Button type="button" size="icon" variant="ghost" aria-label="Xóa mã giảm giá"
                      onClick={() => setVoucherCode('')}>
                      <X size={16} aria-hidden="true" />
                    </Button>
                  )}
                </div>
              </label>
              {activeVouchers.length > 0 && (
                <select className={selectClass} aria-label="Chọn mã giảm giá đang hoạt động"
                  value={matchedVoucher?.ChuoiMaSuDung ?? ''}
                  onChange={(event) => setVoucherCode(event.target.value)}>
                  <option value="">Chọn nhanh voucher đang hoạt động…</option>
                  {activeVouchers.map((voucher) => (
                    <option key={voucher.MaDinhDanh} value={voucher.ChuoiMaSuDung}>
                      {voucher.ChuoiMaSuDung} — {voucher.LoaiGiam === 'Số tiền'
                        ? `Giảm ${formatVnd(voucher.GiaTriGiam)}`
                        : `Giảm ${voucher.GiaTriGiam}% (tối đa ${formatVnd(voucher.MucGiamToiDa ?? 0)})`}
                      {voucher.GiaTriDonToiThieu > 0 ? ` · Đơn từ ${formatVnd(voucher.GiaTriDonToiThieu)}` : ''}
                    </option>
                  ))}
                </select>
              )}
              {matchedVoucher && total < matchedVoucher.GiaTriDonToiThieu && (
                <p className="text-xs text-[var(--text-secondary)]">
                  Mã {matchedVoucher.ChuoiMaSuDung} yêu cầu đơn tối thiểu {formatVnd(matchedVoucher.GiaTriDonToiThieu)}.
                </p>
              )}
            </div>
            <label className="block space-y-1 text-sm">
              <span>Ghi chú đơn</span>
              <Input value={note} maxLength={250} onChange={(event) => setNote(event.target.value)} />
            </label>
            <ErrorBanner message={order.error?.message ?? toppings.error?.message} />
            <div className="flex flex-wrap items-center justify-between gap-3">
              <div className="space-y-0.5">
                <p className="text-xs text-[var(--text-secondary)]">
                  {estimatedDiscount > 0 ? `Tạm tính ${formatVnd(total)} · Giảm dự kiến -${formatVnd(estimatedDiscount)}` : 'Tạm tính'}
                </p>
                <p className="text-xl font-semibold tabular-nums">{formatVnd(payableTotal)}</p>
              </div>
              <Button type="submit" disabled={!canSubmit}>{order.isPending ? 'Đang tạo đơn…' : 'Tạo đơn tại quán'}</Button>
            </div>
          </fieldset>
        </form>
      </div>
    </div>
  );
}
