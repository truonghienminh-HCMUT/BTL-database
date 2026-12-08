import Axios, { type AxiosError, type InternalAxiosRequestConfig } from 'axios';

import { type ApiErrorPayload, SqlApiError } from '../types/api';

const WRITE_METHODS = new Set(['post', 'put', 'patch', 'delete']);

let csrfToken: string | null = null;
let csrfPromise: Promise<string> | null = null;
let unauthorizedHandler: ((currentPath: string) => void) | null = null;

export function getCsrfToken(): string | null {
  return csrfToken;
}

export function setCsrfToken(token: string | null): void {
  csrfToken = token;
}

export function clearCsrfToken(): void {
  csrfToken = null;
}

export function registerUnauthorizedHandler(
  handler: ((currentPath: string) => void) | null,
): void {
  unauthorizedHandler = handler;
}

export const api = Axios.create({
  baseURL: import.meta.env.VITE_API_BASE_URL || '/api',
  withCredentials: true,
});

export async function ensureCsrfToken(): Promise<string> {
  if (csrfToken) {
    return csrfToken;
  }
  if (!csrfPromise) {
    csrfPromise = Axios.get<{ CsrfToken: string }>(
      `${import.meta.env.VITE_API_BASE_URL || '/api'}/ban-hang/auth/csrf`,
      {
        withCredentials: true,
        headers: { Accept: 'application/json' },
      },
    )
      .then((res) => {
        csrfToken = res.data.CsrfToken;
        return csrfToken;
      })
      .finally(() => {
        csrfPromise = null;
      });
  }
  return csrfPromise;
}

async function requestInterceptor(
  config: InternalAxiosRequestConfig,
): Promise<InternalAxiosRequestConfig> {
  config.headers.Accept = 'application/json';

  const method = (config.method || 'get').toLowerCase();
  const url = config.url || '';
  if (WRITE_METHODS.has(method) && !url.includes('/ban-hang/auth/csrf')) {
    const token = await ensureCsrfToken();
    config.headers['X-CSRF-Token'] = token;
  }

  return config;
}

api.interceptors.request.use(requestInterceptor);

api.interceptors.response.use(
  (response) => response.data,
  (error: AxiosError<ApiErrorPayload>) => {
    const status = error.response?.status;
    const data = error.response?.data;
    const message =
      data?.thongBao ||
      data?.message ||
      error.message ||
      'Lỗi kết nối máy chủ, vui lòng thử lại sau.';
    const code = data?.maLoi ?? data?.code;

    const url = error.config?.url || '';
    const isAuthProbe =
      url.includes('/ban-hang/me') ||
      url.includes('/ban-hang/auth/dang-nhap') ||
      url.includes('/ban-hang/auth/dang-ky') ||
      url.includes('/ban-hang/auth/csrf');

    if (status === 401 && Number(code) === 57003 && !isAuthProbe) {
      clearCsrfToken();
      if (unauthorizedHandler && typeof window !== 'undefined') {
        const currentPath = `${window.location.pathname}${window.location.search}`;
        if (!window.location.pathname.startsWith('/login')) {
          unauthorizedHandler(currentPath);
        }
      }
    }

    if (status === 403 && Number(code) === 57004) {
      clearCsrfToken();
    }

    return Promise.reject(new SqlApiError(message, code, status));
  },
);

export function formatVnd(amount: number): string {
  return `${new Intl.NumberFormat('vi-VN').format(amount)} đ`;
}

export function formatDateTime(iso: string | null | undefined): string {
  if (!iso) return '—';
  const date = new Date(iso);
  if (Number.isNaN(date.getTime())) return iso;
  return new Intl.DateTimeFormat('vi-VN', {
    dateStyle: 'short',
    timeStyle: 'short',
  }).format(date);
}

export function getErrorMessage(error: unknown): string {
  if (error instanceof SqlApiError) {
    return error.message;
  }
  if (error instanceof Error) {
    return error.message;
  }
  return 'Đã xảy ra lỗi không xác định.';
}
