import { useId } from 'react';

export function Sparkle({ className = '', ...props }) {
  return <svg className={className} viewBox="0 0 32 32" fill="none" aria-hidden="true" {...props}><path d="M16 2c1.7 9.1 4.9 12.3 14 14-9.1 1.7-12.3 4.9-14 14C14.3 20.9 11.1 17.7 2 16 11.1 14.3 14.3 11.1 16 2Z" fill="currentColor" /><path d="m25 2 .8 3.2L29 6l-3.2.8L25 10l-.8-3.2L21 6l3.2-.8L25 2Z" fill="currentColor" opacity=".6" /></svg>;
}

export function CosmicBackdrop() {
  return <div className="cosmic-backdrop" aria-hidden="true"><div className="cosmic-grain" />{Array.from({ length: 28 }, (_, index) => <span key={index} className={`sky-star ${index % 3 === 0 ? 'star-cross' : ''}`} style={{ '--x': `${(index * 37 + 4) % 100}%`, '--y': `${(index * 23 + 7) % 100}%`, '--size': `${index % 3 === 0 ? 11 : 3 + index % 3}px`, '--delay': `${-(index % 8)}s`, '--duration': `${5 + index % 5}s` }}>{index % 3 === 0 ? '✦' : ''}</span>)}
    {Array.from({ length: 16 }, (_, index) => <span key={`fall-${index}`} className={`falling-particle ${index % 3 === 0 ? 'falling-star' : 'falling-petal'}`} style={{ '--left': `${(index * 31 + 5) % 100}%`, '--fall-duration': `${26 + index % 7 * 3}s`, '--fall-delay': `${-(index * 7 + 3)}s`, '--drift': `${index % 2 ? 55 : -45}px` }}><span>{index % 3 === 0 ? '✧' : ''}</span></span>)}
  </div>;
}

export function Bow({ className = '' }) {
  return <svg className={`ribbon-bow ${className}`} viewBox="0 0 64 40" fill="none" aria-hidden="true"><path d="M29 18C19 5 5 5 7 16c1 10 15 8 22 4Zm6 0C45 5 59 5 57 16c-1 10-15 8-22 4Z" fill="var(--accent-soft)" stroke="currentColor" strokeWidth="1.4" /><path d="m28 22-9 13 9-2 3 4 2-15m3 0 9 13-9-2-3 4" fill="var(--accent-wash)" stroke="currentColor" strokeWidth="1.4" strokeLinejoin="round" /><path d="m13 14 14 5m24-5-14 5" stroke="currentColor" strokeOpacity=".5" /><rect x="28" y="15" width="9" height="10" rx="4" fill="var(--pearl-light)" stroke="currentColor" strokeWidth="1.4" /></svg>;
}

export function LaceTrim() {
  return <div className="lace-trim" aria-hidden="true">{Array.from({ length: 18 }, (_, i) => <span className="lace-loop" key={i}><span>♡</span></span>)}</div>;
}

function CloudPuff({ className }) {
  const gradient = useId();
  return <svg className={`hero-cloud ${className}`} viewBox="0 0 240 110" fill="none">
    <defs><linearGradient id={gradient} x1="110" y1="18" x2="135" y2="108" gradientUnits="userSpaceOnUse"><stop stopColor="#fff" /><stop offset=".48" stopColor="var(--cloud-light)" /><stop offset="1" stopColor="var(--cloud-shade)" /></linearGradient></defs>
    <path d="M39 97C9 97 8 65 31 57c-5-26 26-42 45-26 10-38 66-33 71 5 19-20 51-6 50 18 29-2 41 41 9 43Z" fill={`url(#${gradient})`} stroke="#fff" strokeOpacity=".8" strokeWidth="1.4" />
    <path d="M31 58c15-7 30 1 32 13m13-40c-4 16 3 29 15 32m56-27c-9 3-13 13-12 23m62-5c-13 1-22 11-21 22" stroke="#fff" strokeOpacity=".55" strokeWidth="1.2" strokeLinecap="round" />
    <path d="M41 87c21 5 35-4 55-2 27 3 41 7 64 1 15-4 26 2 41-1" stroke="#fff" strokeOpacity=".28" strokeLinecap="round" />
  </svg>;
}

export function HeroSky() {
  return <div className="hero-sky" aria-hidden="true">
    <svg className="sky-chart" viewBox="0 0 1000 280" preserveAspectRatio="xMidYMid slice" fill="none">
      <path d="M390 50h550M475 115h460M420 180h510M530 20v220M650 35v190M780 15v230M900 30v190" stroke="currentColor" strokeOpacity=".09" strokeWidth=".7" />
      <ellipse cx="730" cy="128" rx="205" ry="72" transform="rotate(-14 730 128)" stroke="currentColor" strokeOpacity=".18" strokeWidth=".8" />
      <ellipse cx="768" cy="117" rx="130" ry="100" transform="rotate(24 768 117)" stroke="#fff" strokeOpacity=".4" strokeWidth=".8" strokeDasharray="2 7" />
      <path d="m505 92 65 42 70-72 78 48 70-54" stroke="#fff" strokeOpacity=".65" strokeWidth="1" />
      {[ [505,92], [570,134], [640,62], [718,110], [788,56] ].map(([cx, cy]) => <circle key={cx} cx={cx} cy={cy} r="2.6" fill="#fff" />)}
    </svg>
    <CloudPuff className="cloud-near" /><CloudPuff className="cloud-far" /><CloudPuff className="cloud-low" />
    {Array.from({ length: 9 }, (_, index) => <span key={index} className="hero-star" style={{ '--star-x': `${40 + index * 7 % 57}%`, '--star-y': `${12 + index * 23 % 66}%`, '--star-delay': `${-index * 1.7}s` }}><Sparkle /></span>)}
    <span className="sky-moon" />
  </div>;
}

export function OrbitSticker() {
  return <div className="orbit-sticker" aria-hidden="true">
    <svg viewBox="0 0 220 190" fill="none" className="orbit-illustration">
      <defs>
        <radialGradient id="planet-pearl" cx=".32" cy=".22" r=".88"><stop stopColor="#fff" stopOpacity=".98" /><stop offset=".48" stopColor="var(--pearl-light)" /><stop offset="1" stopColor="var(--pearl-dark)" /></radialGradient>
        <linearGradient id="orbit-ribbon" x1="30" y1="130" x2="192" y2="72" gradientUnits="userSpaceOnUse"><stop stopColor="var(--accent)" stopOpacity=".3" /><stop offset=".55" stopColor="#fff" /><stop offset="1" stopColor="var(--accent)" stopOpacity=".75" /></linearGradient>
      </defs>
      <circle cx="110" cy="92" r="68" fill="#fff" fillOpacity=".42" />
      <circle cx="110" cy="92" r="59" fill="url(#planet-pearl)" stroke="#fff" strokeWidth="3" />
      <ellipse cx="110" cy="92" rx="31" ry="58" stroke="#fff" strokeOpacity=".82" strokeWidth="2.8" />
      <ellipse cx="110" cy="92" rx="56" ry="24" stroke="#fff" strokeOpacity=".84" strokeWidth="2.8" />
      <path d="M54 91h113M110 35v115" stroke="#fff" strokeOpacity=".8" strokeWidth="2.8" />
      <ellipse cx="110" cy="99" rx="93" ry="24" transform="rotate(-23 110 99)" stroke="url(#orbit-ribbon)" strokeWidth="5" />
      <path d="M32 120c11 9 46 4 84-12 42-18 74-38 77-49" stroke="#fff" strokeOpacity=".7" strokeWidth="1.4" strokeLinecap="round" />
      <circle cx="176" cy="66" r="8" fill="var(--pearl-light)" stroke="#fff" strokeWidth="3" />
      <circle cx="64" cy="43" r="4" fill="#fff" />
      <path d="M101 77c-8-11-21 1-12 11l21 18 21-18c9-10-4-22-12-11l-9 9-9-9Z" fill="#fff" fillOpacity=".85" />
      <path d="M184 116c1.2 7 3.8 9.5 11 11-7.2 1.5-9.8 4-11 11-1.3-7-3.8-9.5-11-11 7.2-1.5 9.7-4 11-11Z" fill="var(--accent)" fillOpacity=".7" />
      <path d="M37 54c.9 5.5 2.9 7.5 8.5 8.5C39.9 63.6 37.9 65.5 37 71c-1-5.5-3-7.4-8.5-8.5C34 61.5 36 59.5 37 54Z" fill="#fff" />
      <path d="m159 28 2.3 5.6 5.7 2.3-5.7 2.3-2.3 5.6-2.3-5.6-5.7-2.3 5.7-2.3L159 28Z" fill="var(--accent)" fillOpacity=".5" />
      <circle cx="50" cy="142" r="3" fill="var(--accent)" fillOpacity=".55" />
      <circle cx="153" cy="152" r="2" fill="#fff" />
    </svg>
  </div>;
}
