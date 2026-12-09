import Axios, { type AxiosError, type InternalAxiosRequestConfig } from 'axios';

import { type ApiErrorPayload, SqlApiError } from '../types/api';

const WRITE_METHODS = new Set(['post', 'put', 'patch', 'delete']);
export const apiBaseUrl = import.meta.env.VITE_API_BASE_URL || '/api';
type ApiRequestConfig = InternalAxiosRequestConfig & { csrfRetried?: boolean };

export function randomHex(bytes: number): string {
  return Array.from(crypto.getRandomValues(new Uint8Array(bytes)), (value) =>
    value.toString(16).padStart(2, '0'),
  ).join('');
}

async function initSessionTab(): Promise<string> {
  const key = 'btl2-session-tab';
  const previous = sessionStorage.getItem(key);
  let id = previous && /^[a-f0-9]{32}$/.test(previous) ? previous : randomHex(16);
  // A duplicated tab may inherit sessionStorage. Only one live tab keeps that ID.
  if (navigator.locks) {
    const reserve = (candidate: string) => new Promise<boolean>((resolve, reject) => {
      void navigator.locks.request(key + '-' + candidate, { ifAvailable: true }, (lock) => {
        resolve(Boolean(lock));
        if (lock) return new Promise<void>((release) => {
          window.addEventListener('pagehide', () => release(), { once: true });
        });
      }).catch(reject);
    });
    while (!(await reserve(id))) id = randomHex(16);
  }
  sessionStorage.setItem(key, id);
  return id;
}

export const sessionTab = initSessionTab();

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
  baseURL: apiBaseUrl,
  withCredentials: true,
});

export async function ensureCsrfToken(): Promise<string> {
  if (csrfToken) {
    return csrfToken;
  }
  if (!csrfPromise) {
    csrfPromise = sessionTab.then(tab => Axios.get<{ CsrfToken: string }>(
      `${apiBaseUrl}/ban-hang/auth/csrf`, {
        withCredentials: true,
        headers: { Accept: 'application/json', 'X-Session-Tab': tab },
      },
    ))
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
  config.headers['X-Session-Tab'] = await sessionTab;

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
    if (Axios.isCancel(error)) return Promise.reject(error);
    const status = error.response?.status;
    const data = error.response?.data;
    const message =
      data?.thongBao ||
      data?.message ||
      (status
        ? 'Máy chủ chưa xử lý được yêu cầu. Vui lòng thử lại.'
        : 'Không kết nối được máy chủ. Vui lòng thử lại.');
    const code = data?.maLoi ?? data?.code;
    const request = error.config as ApiRequestConfig | undefined;

    const isSessionProbe = request?.method === 'get' && request.url === '/ban-hang/me';

    if (status === 401 && Number(code) === 57003 && !isSessionProbe) {
      clearCsrfToken();
      if (unauthorizedHandler && typeof window !== 'undefined') {
        const currentPath = `${window.location.pathname}${window.location.search}`;
        if (!window.location.pathname.startsWith('/login')) {
          unauthorizedHandler(currentPath);
        }
      }
    }

    // The server rejects this request in middleware before its route can write anything.
    if (status === 403 && Number(code) === 57015 && request) {
      if (request.headers.get('X-CSRF-Token') === csrfToken) clearCsrfToken();
      if (!request.csrfRetried) {
        request.csrfRetried = true;
        return api.request(request);
      }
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
