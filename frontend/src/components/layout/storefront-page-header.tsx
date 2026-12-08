import { ArrowLeft } from 'lucide-react';
import type { ReactNode } from 'react';
import { Link } from 'react-router-dom';

interface StorefrontPageHeaderProps {
  title: string;
  description?: ReactNode;
  back?: { to: string; label: string };
  action?: ReactNode;
}

export function StorefrontPageHeader({ title, description, back, action }: StorefrontPageHeaderProps) {
  return (
    <header className="storefront-page-heading">
      {back && (
        <Link to={back.to} className="storefront-back-link">
          <ArrowLeft size={16} aria-hidden="true" />
          {back.label}
        </Link>
      )}
      <div className="storefront-page-heading-row">
        <div className="min-w-0">
          <h1 className="storefront-display-title">{title}</h1>
          {description && <p>{description}</p>}
        </div>
        {action}
      </div>
    </header>
  );
}
