import { useId } from 'react';

export interface BrandLogoProps {
  /** 'mark' renders only the heart-hands & child emblem; 'lockup' adds «CoParenting MX» in app typography */
  variant?: 'mark' | 'lockup';
  /** Height/width in pixels for the emblem mark (aspect ratio preserved) */
  size?: number;
  /** Accessible label for the logo SVG */
  alt?: string;
  /** Extra classes for the outer wrapper or SVG */
  className?: string;
  /** Extra classes for the lockup brand wordmark */
  textClassName?: string;
  /** Mark decorative when paired with adjacent visible brand text */
  decorative?: boolean;
}

const LEFT_HAND_PATH =
  'M59.7 7.3 C65.6 7.3 71.9 8.1 77.4 9.6 C82.3 10.9 86.4 12.9 90.5 15.8 C95.4 19.2 101.7 25.8 104.4 28.5 C105.1 29.2 105.4 30.0 105.6 31.0 C105.7 32.4 106.2 34.8 105.4 36.5 C104.6 38.3 102.2 40.4 100.8 41.2 C99.8 41.9 98.5 42.0 97.5 41.4 C93.7 39.4 85.5 32.8 79.9 30.3 C75.5 28.3 70.4 27.7 66.5 27.3 C63.7 27.1 61.2 27.3 58.5 28.1 C55.5 29.0 52.4 30.3 49.5 32.3 C46.0 34.7 42.1 37.8 39.1 41.5 C36.3 44.9 34.3 48.4 32.8 52.6 C31.1 56.9 30.3 60.9 30.0 65.5 C29.7 70.6 29.6 75.7 30.8 81.0 C32.2 86.9 35.1 93.2 37.8 98.4 C40.0 102.8 43.4 107.1 45.6 110.0 C46.9 111.7 48.8 113.4 50.0 114.4 C50.7 115.0 51.7 115.2 52.4 115.5 C52.5 115.1 53.0 114.5 52.7 114.1 C51.0 110.4 44.9 100.0 42.6 94.9 C41.2 92.0 40.5 88.8 40.0 86.0 C39.7 83.8 39.8 81.3 40.1 79.5 C40.3 78.2 40.9 77.1 41.5 76.0 C42.1 75.1 42.7 74.1 43.5 73.6 C44.3 73.1 45.1 73.2 46.0 73.1 C46.9 73.1 47.7 73.0 48.5 73.3 C49.4 73.8 50.3 74.6 50.9 75.5 C54.0 80.1 59.8 91.5 65.5 98.8 C70.8 105.6 77.7 110.8 82.8 116.2 C86.9 120.4 91.2 124.6 94.2 128.5 C96.6 131.5 98.2 134.5 99.7 138.0 C101.5 141.9 103.0 146.8 103.9 150.0 C104.5 152.1 104.9 153.9 105.0 156.0 C105.2 159.7 105.5 165.7 104.9 170.5 C104.4 174.8 102.6 180.0 101.7 182.5 C101.5 183.3 100.8 183.9 100.4 184.4 C99.8 184.4 98.8 184.7 98.1 184.4 C95.6 183.4 90.4 181.1 86.5 178.7 C80.3 175.0 70.3 168.3 63.5 163.4 C58.0 159.5 53.5 155.9 48.5 151.5 C43.5 147.0 39.1 142.4 35.0 138.0 C31.7 134.3 28.9 131.1 26.1 127.0 C22.5 121.9 18.2 116.1 15.2 109.5 C11.7 101.8 8.3 93.4 6.6 84.4 C4.9 75.9 4.8 67.4 5.6 59.6 C6.2 52.9 8.7 46.4 10.8 41.0 C12.4 36.7 14.6 33.4 17.3 29.7 C20.0 26.0 23.1 22.7 26.0 20.0 C28.3 17.9 30.5 16.3 33.2 14.8 C36.5 12.9 40.3 10.8 44.5 9.6 C49.3 8.2 54.3 7.3 59.7 7.3 Z';

const RIGHT_HAND_PATH =
  'M153.7 7.3 C157.6 7.0 161.1 7.5 165.0 8.1 C168.7 8.7 172.0 9.2 175.5 10.8 C179.6 12.6 184.0 15.0 188.0 18.1 C192.0 21.2 195.3 24.3 198.2 28.5 C201.7 33.5 205.1 40.6 207.2 46.0 C208.9 50.2 209.5 54.1 209.9 58.6 C210.4 64.2 210.3 71.9 210.0 77.5 C209.7 81.7 209.5 85.5 208.2 89.5 C206.0 96.0 202.6 105.5 198.2 113.5 C193.7 121.8 188.7 128.7 182.9 135.7 C177.6 142.1 171.1 147.8 166.0 152.5 C162.3 155.9 158.8 158.6 154.8 161.7 C150.0 165.4 145.1 169.5 139.4 173.0 C132.8 177.1 122.3 182.2 118.0 184.2 C117.2 184.6 116.3 184.4 115.6 184.4 C115.3 184.0 114.7 183.6 114.5 183.0 C113.7 180.6 111.4 175.3 111.1 170.9 C110.7 164.9 110.9 156.2 112.1 149.6 C113.1 143.9 115.6 138.6 117.8 134.2 C119.5 130.7 121.6 128.0 124.1 125.0 C126.4 122.2 128.9 120.1 131.5 117.5 C136.1 112.9 143.9 106.5 149.4 99.5 C155.5 91.8 161.9 79.3 165.3 74.6 C165.9 73.7 166.9 73.4 168.0 73.2 C169.1 73.0 170.4 72.8 171.5 73.3 C172.7 73.8 174.2 74.8 174.7 76.2 C175.6 78.4 176.6 82.3 176.0 85.5 C175.2 89.9 172.8 95.4 170.5 100.4 C168.2 105.5 164.9 110.6 162.8 114.5 C163.9 114.2 165.8 114.5 166.8 113.5 C169.6 110.5 175.0 103.9 178.2 98.0 C181.4 92.3 183.5 86.3 184.9 80.5 C186.1 75.6 186.4 71.0 186.0 66.0 C185.6 61.2 184.5 57.0 182.7 52.5 C181.0 48.1 178.4 44.0 176.0 40.7 C174.1 38.1 171.4 35.7 169.4 34.3 C168.2 33.3 166.3 33.3 165.3 32.7 C164.6 32.3 164.7 31.3 164.0 31.0 C162.3 30.2 158.9 28.5 156.0 28.1 C152.5 27.6 147.6 27.8 144.5 28.0 C142.4 28.2 140.5 28.5 138.6 29.3 C135.8 30.4 132.2 32.2 129.0 34.3 C125.6 36.4 121.9 40.2 119.4 41.4 C118.0 42.1 116.4 41.8 115.0 41.2 C113.4 40.5 111.6 38.5 110.3 37.5 C110.2 35.7 109.6 33.1 110.1 31.1 C110.6 29.1 111.7 27.5 113.3 26.0 C116.5 22.9 123.6 16.7 128.2 13.8 C131.4 11.6 134.7 10.5 138.5 9.6 C143.1 8.4 148.9 7.5 153.7 7.3 Z';

const CHILD_SILHOUETTE_PATH =
  'M103.7 48.8 C105.8 48.4 108.8 48.3 111.0 48.5 C112.8 48.7 114.4 49.0 116.0 49.8 C118.2 50.7 121.3 52.5 123.2 54.0 C124.6 55.2 125.4 56.6 126.2 58.2 C127.2 59.9 128.1 61.5 128.4 63.5 C128.8 66.0 128.1 69.3 128.6 72.0 C129.1 74.4 130.6 76.7 131.4 78.5 C131.0 79.3 130.8 80.7 129.9 81.5 C128.8 82.6 126.5 83.1 125.1 84.6 C123.0 86.7 120.2 91.0 118.4 93.4 C121.0 94.9 125.5 97.0 127.9 98.6 C129.5 99.7 130.8 101.1 131.9 102.5 C132.9 103.8 133.7 105.3 134.0 106.5 C134.2 107.4 134.1 108.5 133.4 109.2 C131.1 111.7 124.4 117.3 121.3 120.6 C119.2 122.8 117.7 124.9 116.3 127.5 C114.1 131.4 110.9 139.0 109.5 142.5 C108.9 144.0 108.7 145.7 108.4 146.9 C107.5 144.4 106.7 141.0 105.2 138.0 C103.4 134.2 100.4 128.8 98.2 125.5 C96.8 123.2 95.4 121.4 93.5 119.5 C90.8 116.7 85.2 112.1 83.1 109.9 C82.3 109.1 82.1 107.9 81.7 107.1 C82.5 105.6 83.4 103.4 84.8 101.8 C86.2 100.1 87.9 98.7 89.8 97.5 C92.2 96.0 95.8 94.6 98.1 93.4 C96.8 92.2 94.9 90.8 93.5 89.2 C92.2 87.6 91.8 85.7 90.4 84.3 C89.1 82.9 86.8 82.6 85.8 81.3 C84.8 80.1 84.3 78.6 84.5 77.0 C84.8 75.4 86.8 74.3 87.2 72.5 C87.6 70.2 86.8 66.6 87.2 64.0 C87.6 61.8 88.1 59.7 89.6 58.0 C91.7 55.6 96.5 52.4 99.0 50.8 C100.5 49.8 101.9 49.1 103.7 48.8 Z';

// Subtle 3D inner-ribbon arch depth matching the original logo's curved fold
const LEFT_INNER_ARCH_PATH =
  'M83.0 11.2 C62.5 8.6 44.8 13.8 36.2 25.4 C29.2 35.0 26.2 50.0 27.6 70.5 C28.4 77.8 30.2 84.5 32.8 90.0 L40.5 87.0 C33.5 68.5 34.5 46.5 47.0 34.8 C59.8 23.0 78.8 26.5 99.0 42.5 L108.0 37.0 L107.0 14.0 Z';

const RIGHT_INNER_ARCH_PATH =
  'M132.6 11.2 C153.1 8.6 170.8 13.8 179.4 25.4 C186.4 35.0 189.4 50.0 188.0 70.5 C187.2 77.8 185.4 84.5 182.8 90.0 L175.1 87.0 C182.1 68.5 181.1 46.5 168.6 34.8 C155.8 23.0 136.8 26.5 116.6 42.5 L107.6 37.0 L108.6 14.0 Z';

export function BrandLogo({
  variant = 'mark',
  size = 36,
  alt = 'Logotipo de CoParenting MX',
  className = '',
  textClassName = '',
  decorative = false,
}: BrandLogoProps) {
  const uid = useId().replace(/:/g, '');
  const leftOuterGrad = `${uid}-left-outer`;
  const leftInnerGrad = `${uid}-left-inner`;
  const rightOuterGrad = `${uid}-right-outer`;
  const rightInnerGrad = `${uid}-right-inner`;
  const childGrad = `${uid}-child`;
  const leftClip = `${uid}-left-clip`;
  const rightClip = `${uid}-right-clip`;

  const svgWidth = Math.round(size * (216 / 192));

  const markSvg = (
    <svg
      width={svgWidth}
      height={size}
      viewBox="0 0 216 192"
      fill="none"
      role={decorative ? undefined : 'img'}
      aria-label={decorative ? undefined : alt}
      aria-hidden={decorative ? true : undefined}
      className={`shrink-0 ${variant === 'mark' ? className : ''}`}
    >
      {!decorative && <title>{alt}</title>}
      <defs>
        {/* Left hand: forest green warm gradient (#60A5FA -> #2557B8 -> #1E3A8A) */}
        <linearGradient id={leftOuterGrad} x1="16" y1="16" x2="96" y2="180" gradientUnits="userSpaceOnUse">
          <stop offset="0%" stopColor="#60A5FA" />
          <stop offset="46%" stopColor="#2557B8" />
          <stop offset="100%" stopColor="#1E3A8A" />
        </linearGradient>
        <linearGradient id={leftInnerGrad} x1="28" y1="78" x2="102" y2="28" gradientUnits="userSpaceOnUse">
          <stop offset="0%" stopColor="#1E3A8A" />
          <stop offset="56%" stopColor="#2347A6" />
          <stop offset="100%" stopColor="#3B82F6" />
        </linearGradient>

        {/* Right hand: warm coral gradient (#FFB3A0 -> #FF8569 -> #FF6B4A) */}
        <linearGradient id={rightOuterGrad} x1="200" y1="16" x2="120" y2="180" gradientUnits="userSpaceOnUse">
          <stop offset="0%" stopColor="#FFB3A0" />
          <stop offset="46%" stopColor="#FF8569" />
          <stop offset="100%" stopColor="#FF6B4A" />
        </linearGradient>
        <linearGradient id={rightInnerGrad} x1="188" y1="78" x2="114" y2="28" gradientUnits="userSpaceOnUse">
          <stop offset="0%" stopColor="#E85636" />
          <stop offset="56%" stopColor="#FF6B4A" />
          <stop offset="100%" stopColor="#FF967D" />
        </linearGradient>

        {/* Child silhouette: soft lavender gradient (#CFC2EE -> #A792D6 -> #8F75C7) */}
        <linearGradient id={childGrad} x1="84" y1="54" x2="132" y2="142" gradientUnits="userSpaceOnUse">
          <stop offset="0%" stopColor="#CFC2EE" />
          <stop offset="52%" stopColor="#A792D6" />
          <stop offset="100%" stopColor="#8F75C7" />
        </linearGradient>

        <clipPath id={leftClip}>
          <path d={LEFT_HAND_PATH} />
        </clipPath>
        <clipPath id={rightClip}>
          <path d={RIGHT_HAND_PATH} />
        </clipPath>
      </defs>

      {/* Left hand forming left half of heart */}
      <g clipPath={`url(#${leftClip})`}>
        <path d={LEFT_HAND_PATH} fill={`url(#${leftOuterGrad})`} />
        <path d={LEFT_INNER_ARCH_PATH} fill={`url(#${leftInnerGrad})`} opacity="0.92" />
      </g>

      {/* Right hand forming right half of heart */}
      <g clipPath={`url(#${rightClip})`}>
        <path d={RIGHT_HAND_PATH} fill={`url(#${rightOuterGrad})`} />
        <path d={RIGHT_INNER_ARCH_PATH} fill={`url(#${rightInnerGrad})`} opacity="0.92" />
      </g>

      {/* Child in lavender cradled inside the heart */}
      <path d={CHILD_SILHOUETTE_PATH} fill={`url(#${childGrad})`} />
    </svg>
  );

  if (variant === 'mark') {
    return markSvg;
  }

  return (
    <span className={`inline-flex items-center gap-2 min-w-0 ${className}`}>
      {markSvg}
      <span
        className={`leading-tight ${
          textClassName ||
          'font-display font-bold tracking-tight text-[#1E3A8A] dark:text-[#93C5FD]'
        }`}
      >
        CoParenting MX
      </span>
    </span>
  );
}
