import { cn } from '../../lib/utils';

export function BrandMark({ className }: { className?: string }) {
  return (
    <span className={cn('relative block shrink-0 [clip-path:circle(50%)]', className)}>
      <img
        src={`${import.meta.env.BASE_URL}anh-bay-logo.png`}
        alt=""
        width={64}
        height={64}
        className="absolute inset-0 size-full scale-[1.22] object-contain"
      />
    </span>
  );
}
