import { useLayoutEffect, useRef, useState } from 'react';

// One highlight moves between buttons; observing the track also handles mobile and zoom.
export function useSlidingHighlight(value) {
  const trackRef = useRef(null);
  const [position, setPosition] = useState(null);
  useLayoutEffect(() => {
    const track = trackRef.current;
    if (!track) return;
    const measure = () => {
      const selected = track.querySelector('button[aria-pressed="true"]');
      if (!selected) return;
      const next = { x: selected.offsetLeft, y: selected.offsetTop, width: selected.offsetWidth, height: selected.offsetHeight };
      setPosition(previous => previous && Object.keys(next).every(key => previous[key] === next[key]) ? previous : next);
    };
    measure();
    const observer = new ResizeObserver(measure);
    observer.observe(track);
    for (const button of track.querySelectorAll('button')) observer.observe(button);
    return () => observer.disconnect();
  }, [value]);
  return { trackRef, position };
}

export default function SlidingHighlight({ position }) {
  const [ready, setReady] = useState(false);
  const positioned = position !== null;
  useLayoutEffect(() => {
    if (!positioned) return;
    let nextFrame;
    const frame = requestAnimationFrame(() => { nextFrame = requestAnimationFrame(() => setReady(true)); });
    return () => { cancelAnimationFrame(frame); cancelAnimationFrame(nextFrame); };
  }, [positioned]);
  return <span className="sliding-highlight" data-ready={ready} aria-hidden="true" style={position ? {
    '--highlight-x': `${position.x}px`, '--highlight-y': `${position.y}px`,
    width: position.width, height: position.height,
  } : { visibility: 'hidden' }} />;
}
