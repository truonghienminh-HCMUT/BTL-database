import { Coffee, IceCreamBowl } from 'lucide-react';
import * as React from 'react';

import { productImageUrl } from '../../../lib/product-image-url';
import { cn } from '../../../lib/utils';
import type { Mon } from '../../../types/storefront.types';

const demoImagePath = /^https:\/\/example\.invalid\/coffee-demo\/(sp\d{3})\.jpg$/i;
const demoImageModules = import.meta.glob<string>(
  '../../../assets/storefront/sp*.{webp,jpg,png}',
  { eager: true, query: '?url', import: 'default' },
);
const demoImages: Record<string, string> = {};
for (const [path, assetUrl] of Object.entries(demoImageModules)) {
  const match = /\/(sp\d{3})\.(?:webp|jpg|png)$/i.exec(path);
  if (match) demoImages[match[1].toLowerCase()] = assetUrl;
}

function ImageWithFallback({
  sources,
  mon,
  className,
  loading,
  alt,
}: {
  sources: string[];
  mon: Pick<Mon, 'TenSanPham' | 'LoaiSanPham' | 'HinhAnh'>;
  className?: string;
  loading: 'lazy' | 'eager';
  alt: string;
}) {
  const [index, setIndex] = React.useState(0);
  const src = sources[index];

  if (src) {
    return (
      <img
        src={src}
        alt={alt}
        loading={loading}
        decoding="async"
        onError={() => setIndex(index + 1)}
        className={className}
      />
    );
  }

  const Icon = mon.LoaiSanPham === 'Topping' ? IceCreamBowl : Coffee;
  return (
    <div className={cn(className, 'grid place-items-center bg-[var(--bg-muted)] text-[var(--accent-primary)]')}>
      <Icon className="size-10" aria-hidden="true" />
    </div>
  );
}

export function ProductImage({
  mon,
  className,
  loading = 'lazy',
  alt = mon.TenSanPham,
}: {
  mon: Pick<Mon, 'TenSanPham' | 'LoaiSanPham' | 'HinhAnh'>;
  className?: string;
  loading?: 'lazy' | 'eager';
  alt?: string;
}) {
  const sources = new Set<string>();
  const illustrations = new Set<string>();
  for (const url of mon.HinhAnh) {
    const demo = demoImagePath.exec(url);
    if (demo) {
      const illustration = demoImages[demo[1].toLowerCase()];
      if (illustration) illustrations.add(illustration);
    } else if (url.trim()) {
      sources.add(productImageUrl(url));
    }
  }

  const orderedSources = [...sources, ...illustrations];

  return <ImageWithFallback key={JSON.stringify(orderedSources)} sources={orderedSources} mon={mon} className={className} loading={loading} alt={alt} />;
}
