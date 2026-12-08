export interface PaginatedResponse<T> {
  DanhSach: T[];
  Trang: number;
  KichThuoc: number;
  TongSo: number;
}

export interface ApiErrorPayload {
  maLoi?: number | string;
  thongBao?: string;
  code?: number | string;
  message?: string;
}

export class SqlApiError extends Error {
  public readonly code?: number | string;
  public readonly status?: number;

  constructor(message: string, code?: number | string, status?: number) {
    super(message);
    this.name = 'SqlApiError';
    this.code = code;
    this.status = status;
  }
}
