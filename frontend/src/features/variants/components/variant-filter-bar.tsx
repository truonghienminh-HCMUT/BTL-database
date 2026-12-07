import { RotateCcw, Search } from 'lucide-react';
import * as React from 'react';

import { Button } from '../../../components/ui/button';
import { Input } from '../../../components/ui/input';
import {
  Select,
  SelectContent,
  SelectItem,
  SelectTrigger,
  SelectValue,
} from '../../../components/ui/select';
import type {
  DanhMuc,
  VariantFilterParams,
} from '../../../types/variant.types';

interface VariantFilterBarProps {
  categories: DanhMuc[];
  draft: VariantFilterParams;
  onDraftChange: (next: VariantFilterParams) => void;
  onSubmit: () => void;
  onReset: () => void;
  isLoading?: boolean;
}

const ALL_VALUE = '__ALL__';

export function VariantFilterBar({
  categories,
  draft,
  onDraftChange,
  onSubmit,
  onReset,
  isLoading = false,
}: VariantFilterBarProps) {
  const handleFormSubmit = (event: React.FormEvent<HTMLFormElement>) => {
    event.preventDefault();
    onSubmit();
  };

  return (
    <form
      onSubmit={handleFormSubmit}
      className="grid grid-cols-1 gap-3 rounded-lg border border-[var(--border-subtle)] bg-[var(--bg-card)] p-4 md:grid-cols-2 lg:grid-cols-6"
    >
      <div className="space-y-1">
        <label
          htmlFor="filter-tu-khoa"
          className="text-xs text-[var(--text-secondary)]"
        >
          Từ khóa
        </label>
        <Input
          id="filter-tu-khoa"
          placeholder="Tên sản phẩm, phiên bản..."
          value={draft.TuKhoa ?? ''}
          onChange={(e) =>
            onDraftChange({ ...draft, TuKhoa: e.target.value })
          }
        />
      </div>

      <div className="space-y-1">
        <label className="text-xs text-[var(--text-secondary)]">
          Danh mục (cha &amp; con)
        </label>
        <Select
          value={draft.MaDanhMuc || ALL_VALUE}
          onValueChange={(value) =>
            onDraftChange({
              ...draft,
              MaDanhMuc: value === ALL_VALUE ? '' : value,
            })
          }
        >
          <SelectTrigger>
            <SelectValue placeholder="Tất cả danh mục" />
          </SelectTrigger>
          <SelectContent>
            <SelectItem value={ALL_VALUE}>Tất cả danh mục</SelectItem>
            {categories.map((cat) => (
              <SelectItem key={cat.MaDanhMuc} value={cat.MaDanhMuc}>
                {cat.MaDanhMucCha ? `└ ${cat.TenDanhMuc}` : cat.TenDanhMuc}
              </SelectItem>
            ))}
          </SelectContent>
        </Select>
      </div>

      <div className="space-y-1">
        <label
          htmlFor="filter-gia-tu"
          className="text-xs text-[var(--text-secondary)]"
        >
          Giá từ (đ)
        </label>
        <Input
          id="filter-gia-tu"
          type="number"
          min={0}
          step={1000}
          placeholder="0"
          value={draft.GiaTu ?? ''}
          onChange={(e) => onDraftChange({ ...draft, GiaTu: e.target.value })}
        />
      </div>

      <div className="space-y-1">
        <label
          htmlFor="filter-gia-den"
          className="text-xs text-[var(--text-secondary)]"
        >
          Giá đến (đ)
        </label>
        <Input
          id="filter-gia-den"
          type="number"
          min={0}
          step={1000}
          placeholder="500000"
          value={draft.GiaDen ?? ''}
          onChange={(e) => onDraftChange({ ...draft, GiaDen: e.target.value })}
        />
      </div>

      <div className="space-y-1">
        <label className="text-xs text-[var(--text-secondary)]">
          Trạng thái khả dụng
        </label>
        <Select
          value={draft.TrangThaiKhaDung || ALL_VALUE}
          onValueChange={(value) =>
            onDraftChange({
              ...draft,
              TrangThaiKhaDung: value === ALL_VALUE ? '' : value,
            })
          }
        >
          <SelectTrigger>
            <SelectValue placeholder="Tất cả trạng thái" />
          </SelectTrigger>
          <SelectContent>
            <SelectItem value={ALL_VALUE}>Tất cả trạng thái</SelectItem>
            <SelectItem value="Đang bán">Đang bán</SelectItem>
            <SelectItem value="Tạm hết">Tạm hết</SelectItem>
            <SelectItem value="Không khả dụng">Không khả dụng</SelectItem>
          </SelectContent>
        </Select>
      </div>

      <div className="flex items-end gap-2">
        <Button type="submit" className="flex-1" disabled={isLoading}>
          <Search className="h-4 w-4" />
          Tìm
        </Button>
        <Button
          type="button"
          variant="outline"
          size="icon"
          title="Đặt lại bộ lọc"
          onClick={onReset}
          disabled={isLoading}
        >
          <RotateCcw className="h-4 w-4" />
        </Button>
      </div>
    </form>
  );
}
