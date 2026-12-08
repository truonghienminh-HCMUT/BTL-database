import { MapPin, ReceiptText, User } from 'lucide-react';
import { NavLink } from 'react-router-dom';

const accountLinks = [
  { to: '/profile', label: 'Hồ sơ', Icon: User },
  { to: '/addresses', label: 'Sổ địa chỉ', Icon: MapPin },
  { to: '/orders', label: 'Đơn hàng', Icon: ReceiptText },
];

export function StorefrontAccountNav() {
  return (
    <nav aria-label="Tài khoản khách hàng" className="storefront-account-nav">
      {accountLinks.map(({ to, label, Icon }) => (
        <NavLink key={to} to={to}>
          <Icon size={17} aria-hidden="true" />
          {label}
        </NavLink>
      ))}
    </nav>
  );
}
