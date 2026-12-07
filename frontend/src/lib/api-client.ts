import Axios, { type AxiosError, type InternalAxiosRequestConfig } from 'axios';

import { type ApiErrorPayload, SqlApiError } from '../types/api';

function requestInterceptor(config: InternalAxiosRequestConfig) {
  if (config.headers) {
    config.headers.Accept = 'application/json';
  }
  return config;
}

export const api = Axios.create({
  baseURL: import.meta.env.VITE_API_BASE_URL ?? 'http://localhost:3000/api',
});

api.interceptors.request.use(requestInterceptor);

api.interceptors.response.use(
  (response) => response.data,
  (error: AxiosError<ApiErrorPayload>) => {
    const status = error.response?.status;
    const data = error.response?.data;
    const message = data?.message || error.message || 'Lỗi kết nối máy chủ';
    const code = data?.code;

    return Promise.reject(new SqlApiError(message, code, status));
  },
);
