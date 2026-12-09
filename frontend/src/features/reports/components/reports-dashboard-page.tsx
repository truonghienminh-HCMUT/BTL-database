import { useQuery } from '@tanstack/react-query';
import { ChartNoAxesCombined, CupSoda, ReceiptText } from 'lucide-react';
import { Link, useSearchParams } from 'react-router-dom';

import { ErrorBanner } from '../../../components/ui/error-banner';
import { getCategories } from '../../variants/api/variants-api';
import { BestSellersCard } from './best-sellers-card';
import { RefundCheckCard } from './refund-check-card';
import { SalesReportCard } from './sales-report-card';

const reports = [
  { id: 'doanh-thu', title: 'Doanh thu', icon: ChartNoAxesCombined },
  { id: 'ban-chay', title: 'Món bán chạy', icon: CupSoda },
  { id: 'hoan-tien', title: 'Hoàn tiền', icon: ReceiptText },
];

export function ReportsDashboardPage() {
  const [params] = useSearchParams();
  const active = reports.find((report) => report.id === params.get('muc'))?.id ?? reports[0].id;
  const categoriesQuery = useQuery({
    queryKey: ['categories'],
    queryFn: getCategories,
    enabled: active === 'ban-chay',
  });

  return (
    <div className="mx-auto max-w-7xl space-y-5">
      <h1 className="text-2xl font-semibold tracking-tight">Báo cáo &amp; Thống kê</h1>
      <nav aria-label="Mục báo cáo" className="grid grid-cols-2 gap-1 rounded-xl border border-[var(--border-subtle)] bg-[var(--bg-muted)] p-1 sm:inline-grid sm:grid-cols-3">
        {reports.map(({ id, title, icon: Icon }) => (
          <Link key={id} to={id === reports[0].id ? '.' : `?muc=${id}`}
            aria-current={active === id ? 'page' : undefined}
            className="flex items-center gap-2 rounded-lg px-3 py-2.5 text-sm font-medium text-[var(--text-secondary)] hover:text-[var(--text-primary)] aria-[current=page]:bg-[var(--bg-card)] aria-[current=page]:text-[var(--accent-primary)] aria-[current=page]:shadow-sm">
            <Icon size={17} aria-hidden="true" /> {title}
          </Link>
        ))}
      </nav>

      {active === 'doanh-thu' && <SalesReportCard />}
      {active === 'ban-chay' && (
        <>
          <ErrorBanner message={categoriesQuery.error?.message} />
          <BestSellersCard categories={categoriesQuery.data ?? []} />
        </>
      )}
      {active === 'hoan-tien' && <RefundCheckCard />}
    </div>
  );
}
