import { Navigate, Route, Routes } from 'react-router-dom';

import { ReportsDashboardPage } from '../../features/reports/components/reports-dashboard-page';
import { MenuPreviewPage } from '../../features/storefront/components/menu-preview-page';
import { VariantListPage } from '../../features/variants/components/variant-list-page';
import { DashboardShell } from './dashboard-shell';
import { StorefrontShell } from './storefront-shell';

export function AppShell() {
  return (
    <Routes>
      <Route
        path="/"
        element={
          <StorefrontShell>
            <MenuPreviewPage />
          </StorefrontShell>
        }
      />
      <Route
        path="/admin/variants"
        element={
          <DashboardShell>
            <VariantListPage />
          </DashboardShell>
        }
      />
      <Route
        path="/admin/reports"
        element={
          <DashboardShell>
            <ReportsDashboardPage />
          </DashboardShell>
        }
      />
      <Route path="*" element={<Navigate to="/" replace />} />
    </Routes>
  );
}
