import SlidingHighlight, { useSlidingHighlight } from './SlidingHighlight.jsx';

export const THEME_KEY = 'fitlife-color-theme';
export const THEMES = [
  { key: 'pink', name: 'Hồng ngân hà', label: 'Hồng', color: '#f4d6e2' },
  { key: 'honey', name: 'Vàng nâu mật ong', label: 'Vàng nâu', color: '#efdfc5' },
  { key: 'blue', name: 'Xanh lam mây trời', label: 'Xanh lam', color: '#d3edf5' },
  { key: 'green', name: 'Xanh lục vườn ngọc', label: 'Xanh lục', color: '#dfeace' },
];

export function savedTheme() {
  try { const value = localStorage.getItem(THEME_KEY); return THEMES.some(item => item.key === value) ? value : 'pink'; }
  catch { return 'pink'; }
}

export default function ThemePicker({ theme, onChange }) {
  const { trackRef, position } = useSlidingHighlight(theme);
  return <div className="theme-picker" role="group" aria-label="Bảng màu giao diện">
    <div className="theme-options" ref={trackRef}>
      <SlidingHighlight position={position} />
      {THEMES.map(item => <button key={item.key} type="button" className={`theme-option ${item.key}-option`} aria-label={item.name} aria-pressed={theme === item.key} title={item.name} onClick={() => onChange(item.key)}>
        <span className="theme-swatch" aria-hidden="true">{theme === item.key ? '♡' : ''}</span><span className="theme-name">{item.label}</span>
      </button>)}
    </div>
  </div>;
}
