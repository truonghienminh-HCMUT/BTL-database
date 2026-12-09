import { TicketPercent } from 'lucide-react';
import { useState } from 'react';

import { Button } from '../../../components/ui/button';
import { ErrorBanner } from '../../../components/ui/error-banner';
import { formatDateTime, formatVnd } from '../../../lib/api-client';
import { useVouchers } from '../../vouchers/voucher-api';

export function StorefrontVouchers() {
  const vouchers = useVouchers();
  const [copiedCode, setCopiedCode] = useState<string>();
  const [copyError, setCopyError] = useState<string>();
  const offers = vouchers.data?.DanhSach ?? [];
  if (!offers.length && !vouchers.error) return null;

  async function copy(code: string) {
    setCopiedCode(undefined);
    setCopyError(undefined);
    try {
      await navigator.clipboard.writeText(code);
      setCopiedCode(code);
    } catch {
      setCopyError('Không thể sao chép tự động. Bạn có thể chọn mã hiển thị và sao chép thủ công.');
    }
  }

  return (
    <section className="coffee-vouchers" aria-labelledby="voucher-title">
      <div className="coffee-voucher-heading">
        <h2 id="voucher-title"><TicketPercent size={22} aria-hidden="true" /> Ưu đãi đang diễn ra</h2>
      </div>
      <ErrorBanner message={vouchers.error?.message ?? copyError} />
      <ul className="coffee-voucher-list">
        {offers.map((offer) => (
          <li key={offer.MaDinhDanh} className="coffee-voucher">
            <div className="coffee-voucher-value">
              <strong>{offer.LoaiGiam === 'Phần trăm' ? `${offer.GiaTriGiam}%` : formatVnd(offer.GiaTriGiam)}</strong>
              <span>Mức giảm</span>
            </div>
            <div className="coffee-voucher-body">
              <h3>{offer.TenChuongTrinh}</h3>
              <p>{offer.GiaTriDonToiThieu > 0 ? `Đơn từ ${formatVnd(offer.GiaTriDonToiThieu)}` : 'Không yêu cầu đơn tối thiểu'}</p>
              <p className="coffee-voucher-code"><strong>{offer.ChuoiMaSuDung}</strong></p>
              <div className="coffee-voucher-actions">
                <Button size="sm" type="button" className="rounded-full" onClick={() => void copy(offer.ChuoiMaSuDung)}>
                  {copiedCode === offer.ChuoiMaSuDung ? 'Đã sao chép' : 'Sao chép mã'}
                </Button>
              </div>
              <details>
                <summary>Điều kiện</summary>
                <p>
                  Hết hạn {formatDateTime(offer.ThoiDiemKetThuc)}
                  {offer.MucGiamToiDa ? ` · Giảm tối đa ${formatVnd(offer.MucGiamToiDa)}` : ''}
                </p>
                {offer.SanPhamApDung && <p>Áp dụng cho {offer.SanPhamApDung}.</p>}
              </details>
            </div>
          </li>
        ))}
      </ul>
    </section>
  );
}
