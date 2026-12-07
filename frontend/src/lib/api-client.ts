import Axios, { type AxiosError, type InternalAxiosRequestConfig } from 'axios';

import { type ApiErrorPayload, SqlApiError } from '../types/api';

function requestInterceptor(config: InternalAxiosRequestConfig) {
  if (config.headers) {
    config.headers.Accept = 'application/json';
  }
  return config;
}

export const api = Axios.create({
  baseURL: import.meta.env.VITE_API_BASE_URL || '/api',
});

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

    return Promise.reject(new SqlApiError(message, code, status));
  },
);

export function formatVnd(amount: number): string {
  return `${new Intl.NumberFormat('vi-VN').format(amount)} đ`;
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
