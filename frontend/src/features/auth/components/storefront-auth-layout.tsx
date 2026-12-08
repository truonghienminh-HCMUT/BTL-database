import type { ReactNode } from 'react';

export function StorefrontAuthLayout({ title, description, children }: {
  title: string;
  description: string;
  children: ReactNode;
}) {
  return (
    <section className="storefront-auth-layout" aria-labelledby="storefront-auth-title">
      <div className="storefront-auth-photo" aria-hidden="true" />
      <div className="storefront-auth-content">
        <h1 id="storefront-auth-title" className="storefront-display-title">{title}</h1>
        <p className="storefront-auth-description">{description}</p>
        {children}
      </div>
    </section>
  );
}
