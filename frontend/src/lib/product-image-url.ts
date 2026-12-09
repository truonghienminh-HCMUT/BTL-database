import { apiBaseUrl } from './api-client';

const uploadPrefix = '/api/ban-hang/anh-san-pham/';

export function productImageUrl(url: string): string {
  return url.startsWith(uploadPrefix)
    ? apiBaseUrl.replace(/\/$/, '') + url.slice('/api'.length)
    : url;
}
