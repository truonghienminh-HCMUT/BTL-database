import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { Pencil, Plus } from 'lucide-react';
import * as React from 'react';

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
import { formatDateTime, formatVnd } from '../../../lib/api-client';
import type { HoatDong, MaGiamGia } from '../../../types/admin.types';
import { SqlApiError } from '../../../types/api';
import {
  createAdminDiscount,
  getAdminDiscounts,
  getAdminProducts,
  updateAdminDiscount,
} from '../api/admin-catalog-api';

function toLocalDateTimeInput(iso: string): string {
  const d = new Date(iso);
  if (Number.isNaN(d.getTime())) return '';
  const pad = (n: number) => String(n).padStart(2, '0');
  return `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())}T${pad(d.getHours())}:${pad(d.getMinutes())}`;
}

export function AdminDiscountsPage() {
  const queryClient = useQueryClient();
  const [editing, setEditing] = React.useState<MaGiamGia | null>(null);
  const [showForm, setShowForm] = React.useState(false);

  const [chuoiMa, setChuoiMa] = React.useState('');
  const [tenChuongTrinh, setTenChuongTrinh] = React.useState('');
  const [batDau, setBatDau] = React.useState('');
  const [ketThuc, setKetThuc] = React.useState('');
  const [trangThai, setTrangThai] = React.useState<HoatDong>('Hoạt động');
  const [loaiGiam, setLoaiGiam] = React.useState<'Số tiền' | 'Phần trăm'>(
    'Số tiền',
  );
  const [giaTriGiam, setGiaTriGiam] = React.useState('10000');
  const [mucGiamToiDa, setMucGiamToiDa] = React.useState('');
  const [giaTriDonToiThieu, setGiaTriDonToiThieu] = React.useState('50000');
  const [gioiHanLuotDung, setGioiHanLuotDung] = React.useState('50');
  const [selectedProducts, setSelectedProducts] = React.useState<string[]>([]);

  const [trang, setTrang] = React.useState(1);
  const kichThuoc = 20;

  const discountsQuery = useQuery({
    queryKey: ['admin-discounts', trang],
    queryFn: () => getAdminDiscounts(trang, kichThuoc),
  });

  const productsQuery = useQuery({
    queryKey: ['admin-products'],
    queryFn: () => getAdminProducts(1, 100),
  });

  const saveMutation = useMutation({
    mutationFn: () => {
      const payload = {
        ChuoiMaSuDung: chuoiMa.trim(),
        TenChuongTrinh: tenChuongTrinh.trim(),
        ThoiDiemBatDau: new Date(batDau).toISOString(),
        ThoiDiemKetThuc: new Date(ketThuc).toISOString(),
        TrangThai: trangThai,
        LoaiGiam: loaiGiam,
        GiaTriGiam: Number(giaTriGiam),
        MucGiamToiDa:
          loaiGiam === 'Phần trăm' ? Number(mucGiamToiDa) || 0 : null,
        GiaTriDonToiThieu: Number(giaTriDonToiThieu) || 0,
        GioiHanLuotDung: Number(gioiHanLuotDung) || 1,
        MaSanPhamApDung: selectedProducts,
      };
      return editing
        ? updateAdminDiscount(editing.MaDinhDanh, payload)
        : createAdminDiscount(payload);
    },
    onSuccess: () => {
      queryClient.invalidateQueries({ queryKey: ['admin-discounts'] });
      queryClient.invalidateQueries({ queryKey: ['vouchers'] });
      setShowForm(false);
      setEditing(null);
    },
  });

  const list = discountsQuery.data?.DanhSach ?? [];
  const totalPages = Math.max(
    1,
    Math.ceil((discountsQuery.data?.TongSo ?? 0) / kichThuoc),
  );
  const products = productsQuery.data?.DanhSach ?? [];

  function openCreate() {
    setEditing(null);
    setChuoiMa('');
    setTenChuongTrinh('');
    setBatDau('');
    setKetThuc('');
    setTrangThai('Hoạt động');
    setLoaiGiam('Số tiền');
    setGiaTriGiam('10000');
    setMucGiamToiDa('');
    setGiaTriDonToiThieu('50000');
    setGioiHanLuotDung('50');
    setSelectedProducts(products.map((p) => p.MaSanPham));
    setShowForm(true);
  }

  function openEdit(item: MaGiamGia) {
    setEditing(item);
    setChuoiMa(item.ChuoiMaSuDung);
    setTenChuongTrinh(item.TenChuongTrinh);
    setBatDau(toLocalDateTimeInput(item.ThoiDiemBatDau));
    setKetThuc(toLocalDateTimeInput(item.ThoiDiemKetThuc));
    setTrangThai(item.TrangThai);
    setLoaiGiam(item.LoaiGiam);
    setGiaTriGiam(String(item.GiaTriGiam));
    setMucGiamToiDa(item.MucGiamToiDa !== null ? String(item.MucGiamToiDa) : '');
    setGiaTriDonToiThieu(String(item.GiaTriDonToiThieu));
    setGioiHanLuotDung(String(item.GioiHanLuotDung));
    setSelectedProducts(item.MaSanPhamApDung);
    setShowForm(true);
  }

  function toggleProduct(ma: string) {
    setSelectedProducts((prev) =>
      prev.includes(ma) ? prev.filter((id) => id !== ma) : [...prev, ma],
    );
  }

  const err =
    (saveMutation.error instanceof SqlApiError ? saveMutation.error : null) ??
    (discountsQuery.error instanceof SqlApiError ? discountsQuery.error : null);

  return (
    <div className="space-y-6">
      <div className="flex flex-wrap items-center justify-between gap-3">
        <div>
          <h1 className="text-2xl font-semibold tracking-tight">Quản lý mã giảm giá</h1>
          <p className="text-sm text-[var(--text-secondary)]">
            Cấu hình thời gian hiệu lực, mức giảm, trần giảm phần trăm và phạm vi sản phẩm áp dụng.
          </p>
        </div>
        <Button size="sm" onClick={openCreate}>
          <Plus className="h-4 w-4" />
          Thêm mã giảm giá
        </Button>
      </div>

      <ErrorBanner
        message={err?.message ?? saveMutation.error?.message}
        code={err?.code}
      />

      {showForm && (
        <form
          onSubmit={(e) => {
            e.preventDefault();
            saveMutation.mutate();
          }}
          className="space-y-4 rounded-lg border border-[var(--border-subtle)] bg-[var(--bg-card)] p-5"
        >
          <h2 className="text-base font-semibold">
            {editing ? `Sửa mã ${editing.MaDinhDanh}` : 'Thêm mã giảm giá'}
          </h2>
          <div className="grid grid-cols-1 gap-3 sm:grid-cols-2 lg:grid-cols-3">
            <div className="space-y-1">
              <label className="text-xs text-[var(--text-secondary)]">Chuỗi mã sử dụng</label>
              <Input value={chuoiMa} onChange={(e) => setChuoiMa(e.target.value)} required />
            </div>
            <div className="space-y-1">
              <label className="text-xs text-[var(--text-secondary)]">Tên chương trình</label>
              <Input
                value={tenChuongTrinh}
                onChange={(e) => setTenChuongTrinh(e.target.value)}
                required
              />
            </div>
            <div className="space-y-1">
              <label className="text-xs text-[var(--text-secondary)]">Trạng thái</label>
              <select
                value={trangThai}
                onChange={(e) => setTrangThai(e.target.value as HoatDong)}
                className="h-9 w-full rounded-md border border-[var(--border-subtle)] bg-[var(--bg-surface)] px-2.5 text-sm"
              >
                <option value="Hoạt động">Hoạt động</option>
                <option value="Ngừng hoạt động">Ngừng hoạt động</option>
              </select>
            </div>
            <div className="space-y-1">
              <label className="text-xs text-[var(--text-secondary)]">Thời điểm bắt đầu</label>
              <Input
                type="datetime-local"
                value={batDau}
                onChange={(e) => setBatDau(e.target.value)}
                required
              />
            </div>
            <div className="space-y-1">
              <label className="text-xs text-[var(--text-secondary)]">Thời điểm kết thúc</label>
              <Input
                type="datetime-local"
                value={ketThuc}
                onChange={(e) => setKetThuc(e.target.value)}
                required
              />
            </div>
            <div className="space-y-1">
              <label className="text-xs text-[var(--text-secondary)]">Loại giảm</label>
              <select
                value={loaiGiam}
                onChange={(e) =>
                  setLoaiGiam(e.target.value as 'Số tiền' | 'Phần trăm')
                }
                className="h-9 w-full rounded-md border border-[var(--border-subtle)] bg-[var(--bg-surface)] px-2.5 text-sm"
              >
                <option value="Số tiền">Số tiền</option>
                <option value="Phần trăm">Phần trăm</option>
              </select>
            </div>
            <div className="space-y-1">
              <label className="text-xs text-[var(--text-secondary)]">
                Giá trị giảm ({loaiGiam === 'Phần trăm' ? '%' : 'đ'})
              </label>
              <Input
                type="number"
                min={loaiGiam === 'Phần trăm' ? 0.01 : 1}
                step={loaiGiam === 'Phần trăm' ? '0.01' : '1'}
                value={giaTriGiam}
                onChange={(e) => setGiaTriGiam(e.target.value)}
                required
              />
            </div>
            {loaiGiam === 'Phần trăm' && (
              <div className="space-y-1">
                <label className="text-xs text-[var(--text-secondary)]">
                  Mức giảm tối đa (đ, bắt buộc)
                </label>
                <Input
                  type="number"
                  min={1}
                  value={mucGiamToiDa}
                  onChange={(e) => setMucGiamToiDa(e.target.value)}
                  required
                />
              </div>
            )}
            <div className="space-y-1">
              <label className="text-xs text-[var(--text-secondary)]">
                Giá trị đơn tối thiểu (đ)
              </label>
              <Input
                type="number"
                min={0}
                value={giaTriDonToiThieu}
                onChange={(e) => setGiaTriDonToiThieu(e.target.value)}
                required
              />
            </div>
            <div className="space-y-1">
              <label className="text-xs text-[var(--text-secondary)]">
                Giới hạn lượt dùng
              </label>
              <Input
                type="number"
                min={1}
                value={gioiHanLuotDung}
                onChange={(e) => setGioiHanLuotDung(e.target.value)}
                required
              />
            </div>
          </div>

          <div className="space-y-2">
            <p className="text-xs font-medium text-[var(--text-secondary)]">
              Sản phẩm áp dụng (chọn tối thiểu 1)
            </p>
            <div className="grid max-h-40 grid-cols-1 gap-1.5 overflow-y-auto rounded-md border border-[var(--border-subtle)] p-3 text-sm sm:grid-cols-2 lg:grid-cols-3">
              {products.map((p) => (
                <label key={p.MaSanPham} className="flex cursor-pointer items-center gap-2">
                  <input
                    type="checkbox"
                    checked={selectedProducts.includes(p.MaSanPham)}
                    onChange={() => toggleProduct(p.MaSanPham)}
                  />
                  <span>
                    {p.MaSanPham} — {p.TenSanPham}
                  </span>
                </label>
              ))}
            </div>
          </div>

          <div className="flex justify-end gap-2">
            <Button
              type="button"
              variant="outline"
              size="sm"
              onClick={() => setShowForm(false)}
            >
              Hủy
            </Button>
            <Button type="submit" size="sm" disabled={saveMutation.isPending}>
              {saveMutation.isPending ? 'Đang lưu...' : 'Lưu mã'}
            </Button>
          </div>
        </form>
      )}

      <div className="overflow-x-auto rounded-lg border border-[var(--border-subtle)] bg-[var(--bg-card)]">
        <Table>
          <TableHeader>
            <TableRow>
              <TableHead>Mã</TableHead>
              <TableHead>Chương trình</TableHead>
              <TableHead>Mức giảm</TableHead>
              <TableHead>Hiệu lực</TableHead>
              <TableHead>Trạng thái</TableHead>
              <TableHead className="text-right">Thao tác</TableHead>
            </TableRow>
          </TableHeader>
          <TableBody>
            {list.map((m) => (
              <TableRow key={m.MaDinhDanh}>
                <TableCell className="font-mono font-medium">
                  {m.ChuoiMaSuDung}
                </TableCell>
                <TableCell>{m.TenChuongTrinh}</TableCell>
                <TableCell className="tabular-nums">
                  {m.LoaiGiam === 'Phần trăm'
                    ? `${m.GiaTriGiam}% (tối đa ${m.MucGiamToiDa ? formatVnd(m.MucGiamToiDa) : '—'})`
                    : formatVnd(m.GiaTriGiam)}
                </TableCell>
                <TableCell className="text-xs text-[var(--text-secondary)]">
                  {formatDateTime(m.ThoiDiemBatDau)} →{' '}
                  {formatDateTime(m.ThoiDiemKetThuc)}
                </TableCell>
                <TableCell>
                  <Badge
                    variant={m.TrangThai === 'Hoạt động' ? 'default' : 'secondary'}
                  >
                    {m.TrangThai}
                  </Badge>
                </TableCell>
                <TableCell className="text-right">
                  <Button variant="outline" size="sm" onClick={() => openEdit(m)}>
                    <Pencil className="h-3.5 w-3.5" />
                    Sửa
                  </Button>
                </TableCell>
              </TableRow>
            ))}
          </TableBody>
        </Table>
      </div>

      {totalPages > 1 && (
        <div className="flex items-center justify-center gap-3">
          <Button
            variant="outline"
            size="sm"
            disabled={trang <= 1}
            onClick={() => setTrang((p) => Math.max(1, p - 1))}
          >
            Trang trước
          </Button>
          <span className="text-sm text-[var(--text-secondary)]">
            Trang {trang} / {totalPages}
          </span>
          <Button
            variant="outline"
            size="sm"
            disabled={trang >= totalPages}
            onClick={() => setTrang((p) => Math.min(totalPages, p + 1))}
          >
            Trang sau
          </Button>
        </div>
      )}
    </div>
  );
}
