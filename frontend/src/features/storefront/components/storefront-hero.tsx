import { ArrowRight, ChevronLeft, ChevronRight, Snowflake, Sparkles } from 'lucide-react';
import { type CSSProperties, useState } from 'react';

import anhBayBanner from '../../../assets/storefront/anh-bay-banner.webp';
import anhBayFruitTea from '../../../assets/storefront/anh-bay-fruit-tea.webp';
import anhBayNoel from '../../../assets/storefront/anh-bay-noel.webp';
import coffeeCounter from '../../../assets/storefront/coffee-counter.webp';

const slides = [
  {
    title: 'Noel ở Anh Bảy',
    description: 'Hẹn nhau bên ly cà phê phin hoặc trà trái cây trong những ngày cuối năm.',
    image: anhBayNoel,
    mobile: anhBayNoel,
    seasonal: true,
  },
  {
    title: 'Cà phê phin',
    description: 'Thử phin sữa đá, phin đen đá hoặc bạc xỉu tại Anh Bảy Coffee.',
    image: anhBayBanner,
    mobile: coffeeCounter,
  },
  {
    title: 'Trà trái cây',
    description: 'Trà đào và trà vải, thêm topping theo ý bạn.',
    image: anhBayFruitTea,
    mobile: anhBayFruitTea,
  },
];

const snowflakes = Array.from({ length: 15 }, (_, index) => ({
  left: `${4 + ((index * 37) % 93)}%`,
  '--flake-delay': `-${(index * 1.47).toFixed(2)}s`,
  '--flake-duration': `${8 + ((index * 3) % 7)}s`,
  '--flake-size': `${2 + ((index * 5) % 4)}px`,
  '--flake-drift': `${index % 2 ? 26 : -20}px`,
}) satisfies CSSProperties & Record<`--flake-${string}`, string>);

export function StorefrontHero() {
  const [activeSlide, setActiveSlide] = useState(0);
  const [snowEnabled, setSnowEnabled] = useState(true);
  const slide = slides[activeSlide];

  function moveSlide(direction: number) {
    setActiveSlide((current) => (current + direction + slides.length) % slides.length);
  }

  return (
    <section className="coffee-hero" data-season={slide.seasonal ? 'noel' : undefined} aria-label="Giới thiệu thực đơn Anh Bảy Coffee">
      <picture key={slide.image} className="coffee-hero-picture">
        <source media="(max-width: 40rem)" srcSet={slide.mobile} />
        <img className="coffee-hero-image" src={slide.image} alt="" fetchPriority="high" />
      </picture>
      {slide.seasonal && (
        <>
          {snowEnabled && (
            <div className="coffee-snow" aria-hidden="true">
              {snowflakes.map((style) => <span key={style.left} style={style} />)}
            </div>
          )}
          <button
            type="button"
            className="coffee-snow-toggle"
            aria-label="Hiệu ứng tuyết"
            aria-pressed={snowEnabled}
            onClick={() => setSnowEnabled((on) => !on)}
          >
            <Snowflake size={18} aria-hidden="true" />
            <span>Tuyết</span>
          </button>
        </>
      )}
      <div className="coffee-hero-copy">
        <span className="coffee-hero-label">
          {slide.seasonal && <Sparkles size={16} aria-hidden="true" />}
          {slide.seasonal ? 'Giáng sinh tại quán' : 'Anh Bảy Coffee'}
        </span>
        <div aria-live="polite">
          <div key={slide.title} className="coffee-hero-message">
            <h1>{slide.title}</h1>
            <p>{slide.description}</p>
          </div>
        </div>
        <a href="#thuc-don" className="coffee-hero-action">
          Xem thực đơn <ArrowRight aria-hidden="true" size={17} />
        </a>
      </div>
      <div className="coffee-hero-controls" role="group" aria-label="Chuyển banner">
        <button type="button" onClick={() => moveSlide(-1)} aria-label="Banner trước">
          <ChevronLeft size={19} aria-hidden="true" />
        </button>
        <div className="coffee-hero-dots">
          {slides.map((item, index) => (
            <button
              key={item.title}
              type="button"
              aria-label={`Hiện banner ${item.title}`}
              aria-pressed={index === activeSlide}
              onClick={() => setActiveSlide(index)}
            />
          ))}
        </div>
        <button type="button" onClick={() => moveSlide(1)} aria-label="Banner sau">
          <ChevronRight size={19} aria-hidden="true" />
        </button>
      </div>
    </section>
  );
}
