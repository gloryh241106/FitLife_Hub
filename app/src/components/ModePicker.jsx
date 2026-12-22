import SlidingHighlight, { useSlidingHighlight } from './SlidingHighlight.jsx';

export default function ModePicker({ mode, onChange }) {
  const { trackRef, position } = useSlidingHighlight(mode);
  return <div className="mode-switch" role="group" aria-label="Phiên bản thực thi" ref={trackRef}>
    <SlidingHighlight position={position} />
    {['Base', 'Opt'].map(value => <button key={value} className={mode === value ? 'selected' : ''} aria-pressed={mode === value} onClick={() => onChange(value)}>{value}{value === 'Opt' && <span aria-hidden="true"> ✧</span>}</button>)}
  </div>;
}
