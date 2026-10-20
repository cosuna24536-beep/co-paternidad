import React from 'react';

export interface CoParentingLogoProps {
  size?: number | string;
  className?: string;
  showWordmark?: boolean;
}

export const CoParentingLogo: React.FC<CoParentingLogoProps> = ({
  size = 200,
  className = '',
  showWordmark = true,
}) => {
  return (
    <div className={`inline-flex flex-col items-center justify-center ${className}`}>
      <svg
        viewBox="0 0 512 512"
        width={size}
        height={size}
        className="drop-shadow-sm select-none"
        xmlns="http://www.w3.org/2000/svg"
      >
        <defs>
          <!-- Gradiente de la mano izquierda (Padre / Confianza - Azul) -->
          <linearGradient id="blueHandGrad" x1="0%" y1="0%" x2="100%" y2="100%">
            <stop offset="0%" stopColor="#93c5fd" />
            <stop offset="50%" stopColor="#60a5fa" />
            <stop offset="100%" stopColor="#2563eb" />
          </linearGradient>

          <!-- Gradiente de la mano derecha (Madre / Calidez - Rosa / Coral) -->
          <linearGradient id="pinkHandGrad" x1="100%" y1="0%" x2="0%" y2="100%">
            <stop offset="0%" stopColor="#fbcfe8" />
            <stop offset="50%" stopColor="#f472b6" />
            <stop offset="100%" stopColor="#ec4899" />
          </linearGradient>

          <!-- Gradiente de la silueta del niño / menor central -->
          <linearGradient id="childGrad" x1="0%" y1="0%" x2="100%" y2="100%">
            <stop offset="0%" stopColor="#dbeafe" />
            <stop offset="50%" stopColor="#e0e7ff" />
            <stop offset="100%" stopColor="#fce7f3" />
          </linearGradient>

          <filter id="softGlow" x="-10%" y="-10%" width="120%" height="120%">
            <feDropShadow dx="0" dy="8" stdDeviation="12" floodColor="#3b82f6" floodOpacity="0.12" />
          </filter>
        </defs>

        <g id="CoParenting-Logo" filter="url(#softGlow)">
          <!-- MANO IZQUIERDA -->
          <path
            d="M256,150 C235,115 195,90 155,95 C110,100 80,140 85,188 C90,240 135,305 256,380 C252,350 220,310 195,280 C160,240 145,200 150,175 C155,150 180,140 200,150 C225,162 245,190 256,220 Z"
            fill="url(#blueHandGrad)"
          />

          <!-- MANO DERECHA -->
          <path
            d="M256,150 C277,115 317,90 357,95 C402,100 432,140 427,188 C422,240 377,305 256,380 C260,350 292,310 317,280 C352,240 367,200 362,175 C357,150 332,140 312,150 C287,162 267,190 256,220 Z"
            fill="url(#pinkHandGrad)"
          />

          <!-- SILUETA DEL MENOR -->
          <g id="Child-Silhouette">
            <circle cx="256" cy="205" r="30" fill="url(#childGrad)" />
            <path
              d="M224,245 C224,235 238,230 256,230 C274,230 288,235 288,245 L296,290 C275,310 237,310 216,290 Z"
              fill="url(#childGrad)"
            />
          </g>

          {showWordmark && (
            <text
              x="256"
              y="445"
              textAnchor="middle"
              className="font-extrabold fill-blue-600 tracking-tight"
              style={{
                fontFamily: 'Inter, system-ui, -apple-system, sans-serif',
                fontSize: '46px',
                fontWeight: 800,
                letterSpacing: '-1.5px',
                fill: '#2563eb',
              }}
            >
              CoParenting MX
            </text>
          )}
        </g>
      </svg>
    </div>
  );
};

export default CoParentingLogo;
