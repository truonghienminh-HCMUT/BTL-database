import { useQuery } from '@tanstack/react-query';

import { getCategories } from '../../variants/api/variants-api';
import { getCustomers } from '../api/reports-api';
import { BestSellersCard } from './best-sellers-card';
import { CustomerRankCard } from './customer-rank-card';
import { RefundCheckCard } from './refund-check-card';
import { SalesReportCard } from './sales-report-card';

export function ReportsDashboardPage() {
  const categoriesQuery = useQuery({
    queryKey: ['categories'],
    queryFn: getCategories,
  });

  const customersQuery = useQuery({
    queryKey: ['customers'],
    queryFn: getCustomers,
  });

  return (
    <div className="space-y-6">
      <div>
        <h1 className="text-2xl font-semibold tracking-tight">
          Báo cáo &amp; Thống kê
        </h1>
        <p className="text-sm text-[var(--text-secondary)]">
          Tổng hợp doanh thu, đối soát dòng tiền, sản phẩm bán chạy, xếp hạng khách hàng và tra cứu hoàn tiền.
        </p>
      </div>

      <SalesReportCard />

      <BestSellersCard categories={categoriesQuery.data ?? []} />

      <div className="grid grid-cols-1 gap-6 lg:grid-cols-2">
        <CustomerRankCard customers={customersQuery.data ?? []} />
        <RefundCheckCard />
      </div>
    </div>
  );
}
