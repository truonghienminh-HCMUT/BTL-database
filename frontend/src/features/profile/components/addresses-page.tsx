import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { MapPin, Pencil, Plus, Trash2 } from 'lucide-react';
import * as React from 'react';
import { useLocation } from 'react-router-dom';

import { StorefrontAccountNav } from '../../../components/layout/storefront-account-nav';
import { StorefrontPageHeader } from '../../../components/layout/storefront-page-header';
import { Button } from '../../../components/ui/button';
import { ConfirmModal } from '../../../components/ui/confirm-modal';
import { ErrorBanner } from '../../../components/ui/error-banner';
import { Input } from '../../../components/ui/input';
import { SqlApiError } from '../../../types/api';
import type { DiaChi, DiaChiPayload } from '../../../types/auth.types';
import {
  createAddress,
  deleteAddress,
  getAddresses,
  updateAddress,
} from '../api/address-api';

const EMPTY_FORM: DiaChiPayload = {
  NhanDiaChi: '',
  TenNguoiNhan: '',
  SDTNhanHang: '',
  SoNhaViTri: '',
  Duong: '',
  PhuongXa: '',
  TinhThanhPho: 'TP. Hồ Chí Minh',
};

export function AddressesPage() {
  const queryClient = useQueryClient();
  const { state } = useLocation();
  const [editing, setEditing] = React.useState<DiaChi | null>(null);
  const [showForm, setShowForm] = React.useState(false);
  const [form, setForm] = React.useState<DiaChiPayload>(EMPTY_FORM);
  const [deleteTarget, setDeleteTarget] = React.useState<DiaChi | null>(null);

  const addressesQuery = useQuery({
    queryKey: ['addresses'],
    queryFn: getAddresses,
  });

  const saveMutation = useMutation({
    mutationFn: (payload: DiaChiPayload) =>
      editing
        ? updateAddress(editing.MaDiaChi, payload)
        : createAddress(payload),
    onSuccess: () => {
      queryClient.invalidateQueries({ queryKey: ['addresses'] });
      setShowForm(false);
      setEditing(null);
      setForm(EMPTY_FORM);
    },
  });

  const deleteMutation = useMutation({
    mutationFn: deleteAddress,
    onSuccess: () => {
      queryClient.invalidateQueries({ queryKey: ['addresses'] });
      setDeleteTarget(null);
    },
  });

  function openCreate() {
    setEditing(null);
    setForm(EMPTY_FORM);
    setShowForm(true);
  }

  function openEdit(addr: DiaChi) {
    setEditing(addr);
    setForm({
      NhanDiaChi: addr.NhanDiaChi,
      TenNguoiNhan: addr.TenNguoiNhan,
      SDTNhanHang: addr.SDTNhanHang,
      SoNhaViTri: addr.SoNhaViTri,
      Duong: addr.Duong,
      PhuongXa: addr.PhuongXa,
      TinhThanhPho: addr.TinhThanhPho,
    });
    setShowForm(true);
  }

  function handleSubmit(e: React.FormEvent) {
    e.preventDefault();
    saveMutation.mutate({
      NhanDiaChi: form.NhanDiaChi.trim(),
      TenNguoiNhan: form.TenNguoiNhan.trim(),
      SDTNhanHang: form.SDTNhanHang.trim(),
      SoNhaViTri: form.SoNhaViTri.trim(),
      Duong: form.Duong.trim(),
      PhuongXa: form.PhuongXa.trim(),
      TinhThanhPho: form.TinhThanhPho.trim(),
    });
  }

  const saveError =
    saveMutation.error instanceof SqlApiError ? saveMutation.error : null;
  const addressError = addressesQuery.error ?? deleteMutation.error;
  const list = addressesQuery.data ?? [];

  return (
    <div className="space-y-6">
      <StorefrontPageHeader
        title="Sổ địa chỉ"
        description="Địa chỉ nhận món tại TP. Hồ Chí Minh."
        back={state?.backToCheckout === true ? { to: '/checkout', label: 'Quay lại đặt hàng' } : undefined}
        action={(
          <Button onClick={openCreate} className="rounded-full">
            <Plus className="h-4 w-4" aria-hidden="true" />
            Thêm địa chỉ
          </Button>
        )}
      />
      <StorefrontAccountNav />
      <ErrorBanner
        message={addressError?.message}
        code={addressError instanceof SqlApiError ? addressError.code : undefined}
      />

      {showForm && (
        <form
          onSubmit={handleSubmit}
          className="storefront-panel space-y-4"
        >
          <h2>
            {editing ? `Sửa địa chỉ ${editing.NhanDiaChi}` : 'Thêm địa chỉ mới'}
          </h2>
          <ErrorBanner
            message={saveError?.message ?? saveMutation.error?.message}
            code={saveError?.code}
          />
          <div className="grid grid-cols-1 gap-3 sm:grid-cols-2 lg:grid-cols-3">
            <div className="space-y-1">
              <label htmlFor="address-label" className="text-xs text-[var(--text-secondary)]">
                Nhãn địa chỉ
              </label>
              <Input
                id="address-label"
                value={form.NhanDiaChi}
                onChange={(e) =>
                  setForm({ ...form, NhanDiaChi: e.target.value })
                }
                placeholder="Nhà, Công ty..."
                required
              />
            </div>
            <div className="space-y-1">
              <label htmlFor="address-recipient" className="text-xs text-[var(--text-secondary)]">
                Tên người nhận
              </label>
              <Input
                id="address-recipient"
                autoComplete="shipping name"
                value={form.TenNguoiNhan}
                onChange={(e) =>
                  setForm({ ...form, TenNguoiNhan: e.target.value })
                }
                required
              />
            </div>
            <div className="space-y-1">
              <label htmlFor="address-phone" className="text-xs text-[var(--text-secondary)]">
                SĐT nhận hàng
              </label>
              <Input
                id="address-phone"
                type="tel"
                autoComplete="shipping tel"
                value={form.SDTNhanHang}
                onChange={(e) =>
                  setForm({ ...form, SDTNhanHang: e.target.value })
                }
                required
              />
            </div>
            <div className="space-y-1">
              <label htmlFor="address-number" className="text-xs text-[var(--text-secondary)]">
                Số nhà / Vị trí
              </label>
              <Input
                id="address-number"
                value={form.SoNhaViTri}
                onChange={(e) =>
                  setForm({ ...form, SoNhaViTri: e.target.value })
                }
                required
              />
            </div>
            <div className="space-y-1">
              <label htmlFor="address-street" className="text-xs text-[var(--text-secondary)]">
                Đường
              </label>
              <Input
                id="address-street"
                value={form.Duong}
                onChange={(e) => setForm({ ...form, Duong: e.target.value })}
                required
              />
            </div>
            <div className="space-y-1">
              <label htmlFor="address-ward" className="text-xs text-[var(--text-secondary)]">
                Phường / Xã
              </label>
              <Input
                id="address-ward"
                value={form.PhuongXa}
                onChange={(e) => setForm({ ...form, PhuongXa: e.target.value })}
                required
              />
            </div>
            <div className="space-y-1 sm:col-span-2 lg:col-span-3">
              <label htmlFor="address-city" className="text-xs text-[var(--text-secondary)]">
                Tỉnh / Thành phố (dùng &quot;TP. Hồ Chí Minh&quot; để đặt hàng)
              </label>
              <Input
                id="address-city"
                value={form.TinhThanhPho}
                onChange={(e) =>
                  setForm({ ...form, TinhThanhPho: e.target.value })
                }
                required
              />
            </div>
          </div>

          <div className="flex justify-end gap-2">
            <Button
              type="button"
              variant="outline"
              size="sm"
              onClick={() => {
                setShowForm(false);
                setEditing(null);
              }}
            >
              Hủy
            </Button>
            <Button type="submit" size="sm" disabled={saveMutation.isPending}>
              {saveMutation.isPending ? 'Đang lưu...' : 'Lưu địa chỉ'}
            </Button>
          </div>
        </form>
      )}

      {addressesQuery.isLoading ? (
        <p className="py-10 text-center text-sm text-[var(--text-secondary)]">
          Đang tải sổ địa chỉ...
        </p>
      ) : addressesQuery.isError ? null : list.length === 0 ? (
        <p className="storefront-panel py-10 text-center text-sm text-[var(--text-secondary)]">
          Bạn chưa có địa chỉ nhận hàng nào.
        </p>
      ) : (
        <div className="grid grid-cols-1 gap-4 md:grid-cols-2">
          {list.map((addr) => (
            <div
              key={addr.MaDiaChi}
              className="storefront-panel flex flex-col justify-between gap-3"
            >
              <div className="space-y-1">
                <div className="flex items-center gap-2">
                  <MapPin className="h-4 w-4 text-[var(--accent-primary)]" aria-hidden="true" />
                  <span className="font-semibold">{addr.NhanDiaChi}</span>
                </div>
                <p className="text-sm">
                  {addr.TenNguoiNhan} — {addr.SDTNhanHang}
                </p>
                <p className="text-sm text-[var(--text-secondary)]">
                  {addr.SoNhaViTri} {addr.Duong}, {addr.PhuongXa},{' '}
                  {addr.TinhThanhPho}
                </p>
              </div>
              <div className="flex justify-end gap-2 border-t border-[var(--border-subtle)] pt-3">
                <Button
                  variant="outline"
                  size="sm"
                  onClick={() => openEdit(addr)}
                >
                  <Pencil className="h-3.5 w-3.5" />
                  Sửa
                </Button>
                <Button
                  variant="ghost"
                  size="sm"
                  className="text-[var(--danger)] hover:text-[var(--danger)]"
                  onClick={() => setDeleteTarget(addr)}
                >
                  <Trash2 className="h-3.5 w-3.5" />
                  Xóa
                </Button>
              </div>
            </div>
          ))}
        </div>
      )}

      <ConfirmModal
        open={Boolean(deleteTarget)}
        onCancel={() => setDeleteTarget(null)}
        title="Xóa địa chỉ nhận hàng"
        description={
          deleteTarget
            ? `Bạn có chắc muốn xóa địa chỉ "${deleteTarget.NhanDiaChi}"? Các đơn đã đặt vẫn giữ nguyên bản chụp địa chỉ cũ.`
            : ''
        }
        confirmLabel="Xóa"
        isLoading={deleteMutation.isPending}
        onConfirm={() => {
          if (deleteTarget) deleteMutation.mutate(deleteTarget.MaDiaChi);
        }}
      />
    </div>
  );
}
