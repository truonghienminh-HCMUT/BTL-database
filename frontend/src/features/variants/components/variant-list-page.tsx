import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { ArrowDown, ArrowUp, ArrowUpDown, Pencil, Plus, Trash2 } from 'lucide-react';
import * as React from 'react';

import { Badge } from '../../../components/ui/badge';
import { Button } from '../../../components/ui/button';
import { Dialog, DialogContent, DialogHeader, DialogTitle } from '../../../components/ui/dialog';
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
import { formatVnd } from '../../../lib/api-client';
import { SqlApiError } from '../../../types/api';
import type {
  PhienBanItem,
  VariantFilterParams,
  VariantSortColumn,
} from '../../../types/variant.types';
import {
  deleteVariant,
  getCategories,
  getProducts,
  getVariants,
} from '../api/variants-api';
import { VariantFilterBar } from './variant-filter-bar';
import { VariantFormModal } from './variant-form-modal';

const INITIAL_FILTERS: VariantFilterParams = {
  TuKhoa: '',
  MaDanhMuc: '',
  GiaTu: '',
  GiaDen: '',
  TrangThaiKhaDung: '',
  SapXepTheo: 'Ten',
  Chieu: 'ASC',
};

function removeVietnameseTones(value: string): string {
  return value
    .normalize('NFD')
    .replace(/[\u0300-\u036f]/g, '')
    .replace(/đ/g, 'd')
    .replace(/Đ/g, 'D')
    .trim()
    .replace(/\s+/g, ' ')
    .toLowerCase();
}

function getDeleteCommand(tenSanPham: string): string {
  return `sudo dellete ${removeVietnameseTones(tenSanPham)}`;
}

function getStatusVariant(
  status: PhienBanItem['TrangThaiKhaDung'],
): 'default' | 'secondary' | 'destructive' {
  if (status === 'Đang bán') return 'default';
  if (status === 'Tạm hết') return 'secondary';
  return 'destructive';
}

export function VariantListPage() {
  const queryClient = useQueryClient();

  const [draftFilters, setDraftFilters] =
    React.useState<VariantFilterParams>(INITIAL_FILTERS);
  const [appliedFilters, setAppliedFilters] =
    React.useState<VariantFilterParams>(INITIAL_FILTERS);
  const [filterError, setFilterError] = React.useState<string | null>(null);

  const [formOpen, setFormOpen] = React.useState(false);
  const [editingVariant, setEditingVariant] =
    React.useState<PhienBanItem | null>(null);
  const [deletingVariant, setDeletingVariant] =
    React.useState<PhienBanItem | null>(null);
  const [deleteConfirmText, setDeleteConfirmText] = React.useState('');

  const categoriesQuery = useQuery({
    queryKey: ['categories'],
    queryFn: getCategories,
  });

  const productsQuery = useQuery({
    queryKey: ['products'],
    queryFn: getProducts,
  });

  const variantsQuery = useQuery({
    queryKey: ['variants', appliedFilters],
    queryFn: () => getVariants(appliedFilters),
  });

  const deleteMutation = useMutation({
    mutationFn: ({ maPhienBan, xacNhan }: { maPhienBan: string; xacNhan: string }) =>
      deleteVariant(maPhienBan, xacNhan),
    onSuccess: async () => {
      setDeletingVariant(null);
      setDeleteConfirmText('');
      await Promise.all([
        queryClient.invalidateQueries({ queryKey: ['variants'] }),
        queryClient.invalidateQueries({ queryKey: ['public-menu'] }),
        queryClient.invalidateQueries({ queryKey: ['public-product'] }),
      ]);
    },
  });

  const handleApplyFilters = () => {
    setFilterError(null);
    const giaTu = draftFilters.GiaTu?.trim()
      ? Number(draftFilters.GiaTu)
      : null;
    const giaDen = draftFilters.GiaDen?.trim()
      ? Number(draftFilters.GiaDen)
      : null;

    if (giaTu !== null && giaDen !== null && giaTu > giaDen) {
      setFilterError('Giá từ không được lớn hơn giá đến.');
      return;
    }

    setAppliedFilters({
      ...draftFilters,
      SapXepTheo: appliedFilters.SapXepTheo,
      Chieu: appliedFilters.Chieu,
    });
  };

  const handleResetFilters = () => {
    setFilterError(null);
    setDraftFilters(INITIAL_FILTERS);
    setAppliedFilters(INITIAL_FILTERS);
  };

  const handleSort = (column: VariantSortColumn) => {
    const nextDirection =
      appliedFilters.SapXepTheo === column && appliedFilters.Chieu === 'ASC'
        ? 'DESC'
        : 'ASC';

    const nextFilters: VariantFilterParams = {
      ...appliedFilters,
      SapXepTheo: column,
      Chieu: nextDirection,
    };

    setAppliedFilters(nextFilters);
    setDraftFilters((prev) => ({
      ...prev,
      SapXepTheo: column,
      Chieu: nextDirection,
    }));
  };

  const renderSortIcon = (column: VariantSortColumn) => {
    if (appliedFilters.SapXepTheo !== column) {
      return <ArrowUpDown className="h-3.5 w-3.5 opacity-50" />;
    }
    return appliedFilters.Chieu === 'ASC' ? (
      <ArrowUp className="h-3.5 w-3.5" />
    ) : (
      <ArrowDown className="h-3.5 w-3.5" />
    );
  };

  const listError =
    variantsQuery.error instanceof SqlApiError ? variantsQuery.error : null;
  const deleteError =
    deleteMutation.error instanceof SqlApiError ? deleteMutation.error : null;

  const variants = variantsQuery.data ?? [];

  return (
    <div className="space-y-6">
      <div className="flex flex-wrap items-center justify-between gap-4">
        <h1 className="text-2xl font-semibold tracking-tight">Quản lý phiên bản sản phẩm</h1>
        <Button
          onClick={() => {
            setEditingVariant(null);
            setFormOpen(true);
          }}
        >
          <Plus className="h-4 w-4" />
          Thêm phiên bản
        </Button>
      </div>

      <VariantFilterBar
        categories={categoriesQuery.data ?? []}
        draft={draftFilters}
        onDraftChange={setDraftFilters}
        onSubmit={handleApplyFilters}
        onReset={handleResetFilters}
        isLoading={variantsQuery.isFetching}
      />

      <ErrorBanner message={filterError} />
      <ErrorBanner
        message={listError?.message ?? variantsQuery.error?.message}
        code={listError?.code}
      />

      <div className="rounded-lg border border-[var(--border-subtle)] bg-[var(--bg-card)]">
        <Table>
          <TableHeader>
            <TableRow>
              <TableHead>Mã phiên bản</TableHead>
              <TableHead>
                <button
                  type="button"
                  onClick={() => handleSort('Ten')}
                  className="inline-flex items-center gap-1 font-medium hover:text-[var(--text-primary)]"
                >
                  Sản phẩm / Tên
                  {renderSortIcon('Ten')}
                </button>
              </TableHead>
              <TableHead>Phiên bản</TableHead>
              <TableHead>
                <button
                  type="button"
                  onClick={() => handleSort('DanhMuc')}
                  className="inline-flex items-center gap-1 font-medium hover:text-[var(--text-primary)]"
                >
                  Danh mục
                  {renderSortIcon('DanhMuc')}
                </button>
              </TableHead>
              <TableHead>
                <button
                  type="button"
                  onClick={() => handleSort('Gia')}
                  className="inline-flex items-center gap-1 font-medium hover:text-[var(--text-primary)]"
                >
                  Giá bán
                  {renderSortIcon('Gia')}
                </button>
              </TableHead>
              <TableHead>Trạng thái</TableHead>
              <TableHead className="text-right">Thao tác</TableHead>
            </TableRow>
          </TableHeader>

          <TableBody>
            {variantsQuery.isLoading ? (
              <TableRow>
                <TableCell
                  colSpan={7}
                  className="py-10 text-center text-[var(--text-secondary)]"
                >
                  Đang tải danh sách phiên bản...
                </TableCell>
              </TableRow>
            ) : variants.length === 0 ? (
              <TableRow>
                <TableCell
                  colSpan={7}
                  className="py-10 text-center text-[var(--text-secondary)]"
                >
                  Không có phiên bản nào khớp bộ lọc
                </TableCell>
              </TableRow>
            ) : (
              variants.map((item) => (
                <TableRow key={item.MaPhienBan}>
                  <TableCell className="font-mono text-xs">
                    {item.MaPhienBan}
                  </TableCell>
                  <TableCell className="font-medium">
                    {item.TenSanPham}
                  </TableCell>
                  <TableCell>{item.TenPhienBan}</TableCell>
                  <TableCell>{item.TenDanhMuc}</TableCell>
                  <TableCell className="tabular-nums">
                    {formatVnd(item.GiaBanHienTai)}
                  </TableCell>
                  <TableCell>
                    <Badge variant={getStatusVariant(item.TrangThaiKhaDung)}>
                      {item.TrangThaiKhaDung}
                    </Badge>
                  </TableCell>
                  <TableCell className="text-right">
                    <div className="inline-flex items-center gap-1.5">
                      <Button
                        type="button"
                        variant="outline"
                        size="sm"
                        onClick={() => {
                          setEditingVariant(item);
                          setFormOpen(true);
                        }}
                      >
                        <Pencil className="h-3.5 w-3.5" />
                        Sửa
                      </Button>
                      <Button
                        type="button"
                        variant="destructive"
                        size="sm"
                        title="Xóa phiên bản"
                        onClick={() => {
                          deleteMutation.reset();
                          setDeleteConfirmText('');
                          setDeletingVariant(item);
                        }}
                      >
                        <Trash2 className="h-3.5 w-3.5" />
                        Xóa
                      </Button>
                    </div>
                  </TableCell>
                </TableRow>
              ))
            )}
          </TableBody>
        </Table>
      </div>

      <VariantFormModal
        open={formOpen}
        editingVariant={editingVariant}
        products={productsQuery.data ?? []}
        onClose={() => {
          setFormOpen(false);
          setEditingVariant(null);
        }}
      />

      <Dialog
        open={Boolean(deletingVariant)}
        onOpenChange={(nextOpen) => {
          if (!nextOpen && !deleteMutation.isPending) {
            deleteMutation.reset();
            setDeleteConfirmText('');
            setDeletingVariant(null);
          }
        }}
      >
        <DialogContent>
          <DialogHeader>
            <DialogTitle>Xác nhận xóa phiên bản</DialogTitle>
          </DialogHeader>
          {deletingVariant && (() => {
            const expectedCommand = getDeleteCommand(deletingVariant.TenSanPham);
            const commandMatched =
              deleteConfirmText.trim().replace(/\s+/g, ' ').toLowerCase() === expectedCommand;
            return (
              <form
                className="space-y-4"
                onSubmit={(event) => {
                  event.preventDefault();
                  if (!commandMatched || deleteMutation.isPending) return;
                  deleteMutation.mutate({
                    maPhienBan: deletingVariant.MaPhienBan,
                    xacNhan: deleteConfirmText.trim(),
                  });
                }}
              >
                <p className="text-sm text-[var(--text-secondary)]">
                  Bạn sắp xóa phiên bản <strong>“{deletingVariant.TenPhienBan}”</strong> (
                  <span className="font-mono">{deletingVariant.MaPhienBan}</span>) của món{' '}
                  <strong>“{deletingVariant.TenSanPham}”</strong>.
                </p>
                <div className="space-y-1.5 text-sm">
                  <label htmlFor="variant-delete-command" className="block text-[var(--text-secondary)]">
                    Nhập chính xác lệnh sau để xác nhận:
                  </label>
                  <code className="block rounded-md border border-[var(--border-subtle)] bg-[var(--bg-muted)] px-3 py-2 font-mono text-xs select-all">
                    {expectedCommand}
                  </code>
                  <Input
                    id="variant-delete-command"
                    autoComplete="off"
                    value={deleteConfirmText}
                    disabled={deleteMutation.isPending}
                    placeholder={expectedCommand}
                    onChange={(event) => setDeleteConfirmText(event.target.value)}
                  />
                </div>
                <ErrorBanner
                  message={deleteError?.message ?? deleteMutation.error?.message}
                  code={deleteError?.code}
                />
                <div className="flex justify-end gap-2 pt-1">
                  <Button
                    type="button"
                    variant="outline"
                    disabled={deleteMutation.isPending}
                    onClick={() => {
                      deleteMutation.reset();
                      setDeleteConfirmText('');
                      setDeletingVariant(null);
                    }}
                  >
                    Hủy
                  </Button>
                  <Button
                    type="submit"
                    variant="destructive"
                    disabled={!commandMatched || deleteMutation.isPending}
                  >
                    {deleteMutation.isPending ? 'Đang xóa...' : 'Xóa phiên bản'}
                  </Button>
                </div>
              </form>
            );
          })()}
        </DialogContent>
      </Dialog>
    </div>
  );
}
