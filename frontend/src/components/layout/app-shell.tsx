import { Route, Routes } from 'react-router-dom';

import { AdminAccountsPage } from '../../features/admin-catalog/components/admin-accounts-page';
import { AdminCategoriesPage } from '../../features/admin-catalog/components/admin-categories-page';
import { AdminDiscountsPage } from '../../features/admin-catalog/components/admin-discounts-page';
import { AdminProductsPage } from '../../features/admin-catalog/components/admin-products-page';
import { AdminReviewsPage } from '../../features/admin-catalog/components/admin-reviews-page';
import { AdminShippingPage } from '../../features/admin-catalog/components/admin-shipping-page';
import { AdminOrderDetailPage } from '../../features/admin-orders/components/admin-order-detail-page';
import { AdminOrdersPage } from '../../features/admin-orders/components/admin-orders-page';
import { CounterOrderForm } from '../../features/admin-orders/components/counter-order-form';
import { ForbiddenPage } from '../../features/auth/components/forbidden-page';
import { LoginPage } from '../../features/auth/components/login-page';
import { NotFoundPage } from '../../features/auth/components/not-found-page';
import { RegisterPage } from '../../features/auth/components/register-page';
import { RequireRole } from '../../features/auth/route-guards';
import { CartPage } from '../../features/cart/components/cart-page';
import { CheckoutPage } from '../../features/checkout/components/checkout-page';
import { MyOrderDetailPage } from '../../features/orders/components/my-order-detail-page';
import { MyOrdersPage } from '../../features/orders/components/my-orders-page';
import { AddressesPage } from '../../features/profile/components/addresses-page';
import { ProfilePage } from '../../features/profile/components/profile-page';
import { ReportsDashboardPage } from '../../features/reports/components/reports-dashboard-page';
import { MenuPreviewPage } from '../../features/storefront/components/menu-preview-page';
import { ProductDetailPage } from '../../features/storefront/components/product-detail-page';
import { VariantListPage } from '../../features/variants/components/variant-list-page';
import { DashboardShell } from './dashboard-shell';
import { StorefrontShell } from './storefront-shell';

export function AppShell() {
  return (
    <Routes>
      <Route
        path="/"
        element={
          <StorefrontShell home>
            <MenuPreviewPage />
          </StorefrontShell>
        }
      />
      <Route
        path="/products/:maSanPham"
        element={
          <StorefrontShell>
            <ProductDetailPage />
          </StorefrontShell>
        }
      />
      <Route
        path="/login"
        element={
          <StorefrontShell>
            <LoginPage />
          </StorefrontShell>
        }
      />
      <Route
        path="/register"
        element={
          <StorefrontShell>
            <RegisterPage />
          </StorefrontShell>
        }
      />
      <Route
        path="/403"
        element={
          <StorefrontShell>
            <ForbiddenPage />
          </StorefrontShell>
        }
      />

      <Route
        path="/cart"
        element={
          <StorefrontShell>
            <RequireRole role="KhachHang">
              <CartPage />
            </RequireRole>
          </StorefrontShell>
        }
      />
      <Route
        path="/checkout"
        element={
          <StorefrontShell>
            <RequireRole role="KhachHang">
              <CheckoutPage />
            </RequireRole>
          </StorefrontShell>
        }
      />
      <Route
        path="/orders"
        element={
          <StorefrontShell>
            <RequireRole role="KhachHang">
              <MyOrdersPage />
            </RequireRole>
          </StorefrontShell>
        }
      />
      <Route
        path="/orders/:maDonHang"
        element={
          <StorefrontShell>
            <RequireRole role="KhachHang">
              <MyOrderDetailPage />
            </RequireRole>
          </StorefrontShell>
        }
      />
      <Route
        path="/addresses"
        element={
          <StorefrontShell>
            <RequireRole role="KhachHang">
              <AddressesPage />
            </RequireRole>
          </StorefrontShell>
        }
      />
      <Route
        path="/profile"
        element={
          <StorefrontShell>
            <RequireRole role="KhachHang">
              <ProfilePage />
            </RequireRole>
          </StorefrontShell>
        }
      />

      <Route
        path="/admin/counter"
        element={
          <RequireRole role="QuanTriVien">
            <DashboardShell>
              <CounterOrderForm />
            </DashboardShell>
          </RequireRole>
        }
      />
      <Route
        path="/admin/orders"
        element={
          <RequireRole role="QuanTriVien">
            <DashboardShell>
              <AdminOrdersPage />
            </DashboardShell>
          </RequireRole>
        }
      />
      <Route
        path="/admin/orders/:maDonHang"
        element={
          <RequireRole role="QuanTriVien">
            <DashboardShell>
              <AdminOrderDetailPage />
            </DashboardShell>
          </RequireRole>
        }
      />
      <Route
        path="/admin/variants"
        element={
          <RequireRole role="QuanTriVien">
            <DashboardShell>
              <VariantListPage />
            </DashboardShell>
          </RequireRole>
        }
      />
      <Route
        path="/admin/products"
        element={
          <RequireRole role="QuanTriVien">
            <DashboardShell>
              <AdminProductsPage />
            </DashboardShell>
          </RequireRole>
        }
      />
      <Route
        path="/admin/categories"
        element={
          <RequireRole role="QuanTriVien">
            <DashboardShell>
              <AdminCategoriesPage />
            </DashboardShell>
          </RequireRole>
        }
      />
      <Route
        path="/admin/discounts"
        element={
          <RequireRole role="QuanTriVien">
            <DashboardShell>
              <AdminDiscountsPage />
            </DashboardShell>
          </RequireRole>
        }
      />
      <Route
        path="/admin/shipping"
        element={
          <RequireRole role="QuanTriVien">
            <DashboardShell>
              <AdminShippingPage />
            </DashboardShell>
          </RequireRole>
        }
      />
      <Route
        path="/admin/reviews"
        element={
          <RequireRole role="QuanTriVien">
            <DashboardShell>
              <AdminReviewsPage />
            </DashboardShell>
          </RequireRole>
        }
      />
      <Route
        path="/admin/accounts"
        element={
          <RequireRole role="QuanTriVien">
            <DashboardShell>
              <AdminAccountsPage />
            </DashboardShell>
          </RequireRole>
        }
      />
      <Route
        path="/admin/reports"
        element={
          <RequireRole role="QuanTriVien">
            <DashboardShell>
              <ReportsDashboardPage />
            </DashboardShell>
          </RequireRole>
        }
      />

      <Route
        path="*"
        element={
          <StorefrontShell>
            <NotFoundPage />
          </StorefrontShell>
        }
      />
    </Routes>
  );
}
