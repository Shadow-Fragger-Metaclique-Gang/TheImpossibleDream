import {
  type MouseEvent as ReactMouseEvent,
  useEffect,
  useRef,
  useState,
} from 'react';

import { type Chart, draw, type Picture, read } from './terrainChart';

export type MapView = { z: number; x: number; y: number; span: number };

type Drag = { x: number; y: number; from: MapView; moved: boolean };

const CLOSEST = 14;
const ZOOM_STEP = 1.25;
const DRAG_SLACK = 4;

const clamp = (value: number, low: number, high: number) =>
  Math.max(low, Math.min(high, value));

const pointAt = (frame: DOMRect, view: MapView, x: number, y: number) => {
  const scale = view.span / Math.min(frame.width, frame.height);
  return [
    view.x + (x - frame.left - frame.width / 2) * scale,
    view.y + (y - frame.top - frame.height / 2) * scale,
  ];
};

export const widestSpan = (width: number, height: number) =>
  Math.max(width, height) * 1.08;

export const useMapView = (width: number, height: number, start: MapView) => {
  const widest = widestSpan(width, height);
  const settle = (next: MapView): MapView => ({
    z: next.z,
    x: clamp(next.x, 0, width),
    y: clamp(next.y, 0, height),
    span: clamp(next.span, CLOSEST, widest),
  });
  const [view, place] = useState(() => settle(start));
  const frame = useRef<SVGSVGElement>(null);
  const held = useRef<Drag | null>(null);

  const setView = (move: (old: MapView) => MapView) =>
    place((old) => settle(move(old)));

  useEffect(() => {
    const svg = frame.current;
    if (!svg) {
      return;
    }
    const zoom = (event: WheelEvent) => {
      event.preventDefault();
      const bounds = svg.getBoundingClientRect();
      setView((old) => {
        const span = clamp(
          old.span * (event.deltaY > 0 ? ZOOM_STEP : 1 / ZOOM_STEP),
          CLOSEST,
          widest,
        );
        const [x, y] = pointAt(bounds, old, event.clientX, event.clientY);
        const share = span / old.span;
        return {
          z: old.z,
          x: x + (old.x - x) * share,
          y: y + (old.y - y) * share,
          span,
        };
      });
    };
    svg.addEventListener('wheel', zoom, { passive: false });
    return () => svg.removeEventListener('wheel', zoom);
  }, [width, height]);

  const tileAt = (event: ReactMouseEvent<SVGSVGElement>): [number, number] => {
    const bounds = event.currentTarget.getBoundingClientRect();
    const [x, y] = pointAt(bounds, view, event.clientX, event.clientY);
    return [
      clamp(Math.ceil(x), 1, width),
      clamp(height - Math.floor(y), 1, height),
    ];
  };

  const grab = (event: ReactMouseEvent<SVGSVGElement>) => {
    if (event.button === 0) {
      held.current = {
        x: event.clientX,
        y: event.clientY,
        from: view,
        moved: false,
      };
    }
  };

  const release = () => {
    held.current = null;
  };

  const drag = (event: ReactMouseEvent<SVGSVGElement>) => {
    const grip = held.current;
    if (!grip) {
      return false;
    }
    if (!(event.buttons & 1)) {
      release();
      return false;
    }
    const [dx, dy] = [event.clientX - grip.x, event.clientY - grip.y];
    if (!grip.moved && Math.abs(dx) + Math.abs(dy) <= DRAG_SLACK) {
      return false;
    }
    grip.moved = true;
    const bounds = event.currentTarget.getBoundingClientRect();
    const scale = grip.from.span / Math.min(bounds.width, bounds.height);
    setView((old) => ({
      ...old,
      x: grip.from.x - dx * scale,
      y: grip.from.y - dy * scale,
    }));
    return true;
  };

  const dragged = () => {
    const moved = !!held.current?.moved;
    release();
    return moved;
  };

  return { view, setView, frame, drag, dragged, grab, release, tileAt };
};

export const usePictures = (
  chart: Chart | undefined,
  width: number,
  height: number,
  onLost: () => void,
  air?: string,
) => {
  const pictures = useRef<Record<number, Picture>>({});
  const [, redraw] = useState(0);

  useEffect(() => {
    if (!chart) {
      return;
    }
    const held = pictures.current[chart.z];
    if (held?.stamp === chart.stamp) {
      return;
    }
    const cells = read(chart, held, width * height);
    if (!cells) {
      onLost();
      return;
    }
    pictures.current[chart.z] = draw(chart.stamp, cells, width, height, air);
    redraw((count) => count + 1);
  }, [chart, width, height]);

  return pictures.current;
};
