import { useMutation, useQueryClient } from '@tanstack/react-query';
import * as React from 'react';

import { Button } from '../../../components/ui/button';
import {
  Dialog,
  DialogContent,
  DialogHeader,
  DialogTitle,
} from '../../../components/ui/dialog';
import { ErrorBanner } from '../../../components/ui/error-banner';
import { Input } from '../../../components/ui/input';
import {
  Select,
  SelectContent,
  SelectItem,
  SelectTrigger,
  SelectValue,
} from '../../../components/ui/select';
import { SqlApiError } from '../../../types/api';
import type {
  PhienBanItem,
  SanPham,
  TrangThaiKhaDung,
  VariantFormPayload,
} from '../../../types/variant.types';
import { createVariant, updateVariant } from '../api/variants-api';

interface VariantFormModalProps {
  open: boolean;
  editingVariant: PhienBanItem | null;
  products: SanPham[];
  onClose: () => void;
}

function isToppingProduct(product: SanPham | undefined): boolean {
  if (!product) return false;
  return product.LoaiSanPham.toLowerCase().includes('topping');
}

export function VariantFormModal({
  open,
  editingVariant,
  products,
  onClose,
}: VariantFormModalProps) {
  const queryClient = useQueryClient();
  const isEdit = Boolean(editingVariant);

  const [maPhienBan, setMaPhienBan] = React.useState('');
  const [maSanPham, setMaSanPham] = React.useState('');
  const [tenPhienBan, setTenPhienBan] = React.useState('');
  const [giaBanHienTai, setGiaBanHienTai] = React.useState('');
  const [trangThaiKhaDung, setTrangThaiKhaDung] =
    React.useState<TrangThaiKhaDung>('Đang bán');
  const [dungTichMl, setDungTichMl] = React.useState('');
  const [khoiLuongG, setKhoiLuongG] = React.useState('');
  const [validationError, setValidationError] = React.useState<string | null>(
    null,
  );

  React.useEffect(() => {
    if (!open) return;

    setValidationError(null);
    if (editingVariant) {
      setMaPhienBan(editingVariant.MaPhienBan);
      setMaSanPham(editingVariant.MaSanPham);
      setTenPhienBan(editingVariant.TenPhienBan);
      setGiaBanHienTai(String(editingVariant.GiaBanHienTai));
      setTrangThaiKhaDung(editingVariant.TrangThaiKhaDung);
      setDungTichMl(
        editingVariant.DungTichMl !== null
          ? String(editingVariant.DungTichMl)
          : '',
      );
      setKhoiLuongG(
        editingVariant.KhoiLuongG !== null
          ? String(editingVariant.KhoiLuongG)
          : '',
      );
    } else {
      setMaPhienBan('');
      setMaSanPham(products[0]?.MaSanPham ?? '');
      setTenPhienBan('');
      setGiaBanHienTai('');
      setTrangThaiKhaDung('Đang bán');
      setDungTichMl('');
      setKhoiLuongG('');
    }
  }, [open, editingVariant, products]);

  const selectedProduct = products.find((p) => p.MaSanPham === maSanPham);
  const isTopping = isToppingProduct(selectedProduct);

  const handleProductChange = (nextMaSanPham: string) => {
    setMaSanPham(nextMaSanPham);
    const nextProduct = products.find((p) => p.MaSanPham === nextMaSanPham);
    if (isToppingProduct(nextProduct)) {
      setDungTichMl('');
    } else {
      setKhoiLuongG('');
    }
  };

  const mutation = useMutation({
    mutationFn: (payload: VariantFormPayload) => {
      if (isEdit) {
        const { MaPhienBan: id, ...rest } = payload;
        return updateVariant(id, rest);
      }
      return createVariant(payload);
    },
    onSuccess: async () => {
      await queryClient.invalidateQueries({ queryKey: ['variants'] });
      onClose();
    },
  });

  const handleSubmit = (event: React.FormEvent<HTMLFormElement>) => {
    event.preventDefault();
    setValidationError(null);

    if (!maPhienBan.trim()) {
      setValidationError('Vui lòng nhập mã phiên bản.');
      return;
    }
    if (!maSanPham) {
      setValidationError('Vui lòng chọn sản phẩm.');
      return;
    }
    if (!tenPhienBan.trim()) {
      setValidationError('Vui lòng nhập tên phiên bản.');
      return;
    }

    const parsedPrice = Number(giaBanHienTai);
    if (!Number.isSafeInteger(parsedPrice) || parsedPrice <= 0) {
      setValidationError('Giá bán hiện tại phải là số nguyên dương.');
      return;
    }

    const parsedDungTich =
      !isTopping && dungTichMl.trim() !== '' ? Number(dungTichMl) : null;
    const parsedKhoiLuong =
      isTopping && khoiLuongG.trim() !== '' ? Number(khoiLuongG) : null;

    mutation.mutate({
      MaPhienBan: maPhienBan.trim(),
      MaSanPham: maSanPham,
      TenPhienBan: tenPhienBan.trim(),
      GiaBanHienTai: parsedPrice,
      TrangThaiKhaDung: trangThaiKhaDung,
      DungTichMl: isTopping ? null : parsedDungTich,
      KhoiLuongG: isTopping ? parsedKhoiLuong : null,
    });
  };

  const apiError = mutation.error instanceof SqlApiError ? mutation.error : null;
  const errorMessage =
    validationError ?? apiError?.message ?? mutation.error?.message ?? null;

  return (
    <Dialog
      open={open}
      onOpenChange={(nextOpen) => {
        if (!nextOpen) {
          mutation.reset();
          onClose();
        }
      }}
    >
      <DialogContent>
        <DialogHeader>
          <DialogTitle>
            {isEdit ? 'Sửa phiên bản sản phẩm' : 'Thêm phiên bản sản phẩm'}
          </DialogTitle>
        </DialogHeader>

        <form onSubmit={handleSubmit} className="space-y-4">
          <ErrorBanner message={errorMessage} code={apiError?.code} />

          <div className="grid grid-cols-1 gap-3 sm:grid-cols-2">
            <div className="space-y-1">
              <label
                htmlFor="variant-ma-phien-ban"
                className="text-xs text-[var(--text-secondary)]"
              >
                Mã phiên bản *
              </label>
              <Input
                id="variant-ma-phien-ban"
                value={maPhienBan}
                onChange={(e) => setMaPhienBan(e.target.value)}
                readOnly={isEdit}
                className={
                  isEdit ? 'cursor-not-allowed bg-[var(--bg-muted)]' : undefined
                }
                placeholder="VD: PB025"
              />
            </div>

            <div className="space-y-1">
              <label className="text-xs text-[var(--text-secondary)]">
                Sản phẩm gốc *
              </label>
              <Select value={maSanPham} onValueChange={handleProductChange}>
                <SelectTrigger>
                  <SelectValue placeholder="Chọn sản phẩm" />
                </SelectTrigger>
                <SelectContent>
                  {products.map((sp) => (
                    <SelectItem key={sp.MaSanPham} value={sp.MaSanPham}>
                      {sp.TenSanPham} ({sp.LoaiSanPham})
                    </SelectItem>
                  ))}
                </SelectContent>
              </Select>
            </div>
          </div>

          <div className="grid grid-cols-1 gap-3 sm:grid-cols-2">
            <div className="space-y-1">
              <label
                htmlFor="variant-ten-phien-ban"
                className="text-xs text-[var(--text-secondary)]"
              >
                Tên phiên bản *
              </label>
              <Input
                id="variant-ten-phien-ban"
                value={tenPhienBan}
                onChange={(e) => setTenPhienBan(e.target.value)}
                placeholder="VD: Size M, Phần 30g..."
              />
            </div>

            <div className="space-y-1">
              <label
                htmlFor="variant-gia-ban"
                className="text-xs text-[var(--text-secondary)]"
              >
                Giá bán hiện tại (đ) *
              </label>
              <Input
                id="variant-gia-ban"
                type="number"
                min={1}
                step={1}
                value={giaBanHienTai}
                onChange={(e) => setGiaBanHienTai(e.target.value)}
                placeholder="45000"
              />
            </div>
          </div>

          <div className="grid grid-cols-1 gap-3 sm:grid-cols-2">
            <div className="space-y-1">
              <label className="text-xs text-[var(--text-secondary)]">
                Trạng thái khả dụng *
              </label>
              <Select
                value={trangThaiKhaDung}
                onValueChange={(value) =>
                  setTrangThaiKhaDung(value as TrangThaiKhaDung)
                }
              >
                <SelectTrigger>
                  <SelectValue />
                </SelectTrigger>
                <SelectContent>
                  <SelectItem value="Đang bán">Đang bán</SelectItem>
                  <SelectItem value="Tạm hết">Tạm hết</SelectItem>
                  <SelectItem value="Không khả dụng">Không khả dụng</SelectItem>
                </SelectContent>
              </Select>
            </div>

            {isTopping ? (
              <div className="space-y-1">
                <label
                  htmlFor="variant-khoi-luong"
                  className="text-xs text-[var(--text-secondary)]"
                >
                  Khối lượng (g) — Topping
                </label>
                <Input
                  id="variant-khoi-luong"
                  type="number"
                  min={0.01}
                  step="0.01"
                  value={khoiLuongG}
                  onChange={(e) => setKhoiLuongG(e.target.value)}
                  placeholder="Để trống hoặc nhập > 0"
                />
              </div>
            ) : (
              <div className="space-y-1">
                <label
                  htmlFor="variant-dung-tich"
                  className="text-xs text-[var(--text-secondary)]"
                >
                  Dung tích (ml) — Đồ uống pha chế *
                </label>
                <Input
                  id="variant-dung-tich"
                  type="number"
                  min={0.01}
                  step="0.01"
                  value={dungTichMl}
                  onChange={(e) => setDungTichMl(e.target.value)}
                  placeholder="VD: 350"
                />
              </div>
            )}
          </div>

          <div className="flex justify-end gap-2 pt-2">
            <Button
              type="button"
              variant="outline"
              onClick={() => {
                mutation.reset();
                onClose();
              }}
              disabled={mutation.isPending}
            >
              Hủy
            </Button>
            <Button type="submit" disabled={mutation.isPending}>
              {mutation.isPending
                ? 'Đang lưu...'
                : isEdit
                  ? 'Lưu thay đổi'
                  : 'Thêm phiên bản'}
            </Button>
          </div>
        </form>
      </DialogContent>
    </Dialog>
  );
}
