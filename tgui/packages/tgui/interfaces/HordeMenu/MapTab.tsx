import {
  type MouseEvent as ReactMouseEvent,
  useEffect,
  useRef,
  useState,
} from 'react';
import { Button, Section, Stack } from 'tgui-core/components';

import { useBackend } from '../../backend';
import { draw, kindOf, LEGEND, type Picture, read } from './chart';
import { moodOf } from './common';
import type { HordeMenuData } from './types';

type View = { z: number; x: number; y: number; span: number };

type Drag = { x: number; y: number; from: View; moved: boolean };

const CLOSEST = 14;
const ZOOM_STEP = 1.25;
const DRAG_SLACK = 4;
const FOUND_SPAN = 48;

let remembered: View | null = null;

const clamp = (value: number, low: number, high: number) =>
  Math.max(low, Math.min(high, value));

const pointAt = (frame: DOMRect, view: View, x: number, y: number) => {
  const scale = view.span / Math.min(frame.width, frame.height);
  return [
    view.x + (x - frame.left - frame.width / 2) * scale,
    view.y + (y - frame.top - frame.height / 2) * scale,
  ];
};

const levelName = (z: number, ground: number) => {
  if (z === ground) {
    return 'Ground';
  }
  return z > ground ? `Ground +${z - ground}` : `Ground \u2212${ground - z}`;
};

export const MapTab = () => {
  const { act, data } = useBackend<HordeMenuData>();
  const {
    chart,
    click_mode,
    ground_z,
    levels,
    lodges,
    mobs,
    players,
    world_size,
  } = data;
  const [width, height] = world_size;
  const widest = Math.max(width, height) * 1.08;
  const home: View = { z: ground_z, x: width / 2, y: height / 2, span: widest };
  const [view, setView] = useState<View>(() =>
    remembered && levels.includes(remembered.z) ? remembered : home,
  );
  const pictures = useRef<Record<number, Picture>>({});
  const [, redraw] = useState(0);
  const [spot, setSpot] = useState<[number, number] | null>(null);
  const frame = useRef<SVGSVGElement>(null);
  const drag = useRef<Drag | null>(null);
  const picture = pictures.current[view.z];
  const chosen = mobs.filter((mob) => mob.selected);
  const armed = click_mode === 'order';
  const rank = levels.indexOf(view.z);
  const dot = Math.max(view.span / 180, 0.42);

  const settle = (next: View): View => ({
    z: next.z,
    x: clamp(next.x, 0, width),
    y: clamp(next.y, 0, height),
    span: clamp(next.span, CLOSEST, widest),
  });

  useEffect(() => {
    act('map_view', { z: view.z });
  }, [view.z]);

  useEffect(() => () => act('map_view', { z: 0 }), []);

  useEffect(() => {
    remembered = view;
  }, [view]);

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
      act('map_view', { z: view.z });
      return;
    }
    pictures.current[chart.z] = draw(chart.stamp, cells, width, height);
    redraw((count) => count + 1);
  }, [chart, width, height]);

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
        return settle({
          z: old.z,
          x: x + (old.x - x) * share,
          y: y + (old.y - y) * share,
          span,
        });
      });
    };
    svg.addEventListener('wheel', zoom, { passive: false });
    return () => svg.removeEventListener('wheel', zoom);
  }, [widest]);

  const tileAt = (event: ReactMouseEvent<SVGSVGElement>): [number, number] => {
    const bounds = event.currentTarget.getBoundingClientRect();
    const [x, y] = pointAt(bounds, view, event.clientX, event.clientY);
    return [
      clamp(Math.ceil(x), 1, width),
      clamp(height - Math.floor(y), 1, height),
    ];
  };

  const pan = (event: ReactMouseEvent<SVGSVGElement>) => {
    setSpot(tileAt(event));
    const held = drag.current;
    if (!held) {
      return;
    }
    if (!(event.buttons & 1)) {
      drag.current = null;
      return;
    }
    const [dx, dy] = [event.clientX - held.x, event.clientY - held.y];
    if (!held.moved && Math.abs(dx) + Math.abs(dy) <= DRAG_SLACK) {
      return;
    }
    held.moved = true;
    const bounds = event.currentTarget.getBoundingClientRect();
    const scale = held.from.span / Math.min(bounds.width, bounds.height);
    setView((old) =>
      settle({
        ...old,
        x: held.from.x - dx * scale,
        y: held.from.y - dy * scale,
      }),
    );
  };

  const dragged = () => {
    const moved = !!drag.current?.moved;
    drag.current = null;
    return moved;
  };

  const find = () => {
    const mob = chosen[0];
    if (!mob) {
      return;
    }
    setView((old) =>
      settle({
        z: levels.includes(mob.z) ? mob.z : old.z,
        x: mob.x - 0.5,
        y: height - mob.y + 0.5,
        span: Math.min(old.span, FOUND_SPAN),
      }),
    );
  };

  const climb = (step: number) => {
    const z = levels[rank + step];
    if (z) {
      setView((old) => ({ ...old, z }));
    }
  };

  const under =
    spot && picture
      ? LEGEND[kindOf(picture.cells[(spot[1] - 1) * width + spot[0] - 1])]
      : null;

  return (
    <Section
      fill
      title="Map"
      buttons={
        <>
          {spot && (
            <span className="HordeMenu__muted">
              {spot[0]}, {spot[1]}
              {under ? ` \u00b7 ${under.name}` : ''}{' '}
            </span>
          )}
          <Button
            icon="chevron-down"
            tooltip="Go down a level"
            disabled={rank <= 0}
            onClick={() => climb(-1)}
          />
          <span className="HordeMenu__mapLevel">
            {levelName(view.z, ground_z)}
          </span>
          <Button
            icon="chevron-up"
            tooltip="Go up a level"
            disabled={rank < 0 || rank >= levels.length - 1}
            onClick={() => climb(1)}
          />
          <Button
            icon="magnifying-glass-location"
            tooltip="Show the first selected mob"
            disabled={!chosen.length}
            onClick={find}
          >
            Find selected
          </Button>
          <Button
            icon="expand"
            tooltip="Show the whole map"
            onClick={() => setView((old) => ({ ...home, z: old.z }))}
          />
          <Button
            icon="location-crosshairs"
            selected={armed}
            disabled={!chosen.length}
            className={armed ? 'HordeMenu__armed' : ''}
            onClick={() => act('arm', { mode: 'order' })}
          >
            {armed
              ? 'Click the map or the world'
              : `Order ${chosen.length} selected`}
          </Button>
        </>
      }
    >
      <Stack fill vertical>
        <Stack.Item grow className="HordeMenu__mapFrame">
          <svg
            ref={frame}
            viewBox={`${view.x - view.span / 2} ${view.y - view.span / 2} ${view.span} ${view.span}`}
            className={`HordeMenu__map ${armed ? 'HordeMenu__map--armed' : ''}`}
            onMouseDown={(event) => {
              if (event.button === 0) {
                drag.current = {
                  x: event.clientX,
                  y: event.clientY,
                  from: view,
                  moved: false,
                };
              }
            }}
            onMouseMove={pan}
            onMouseLeave={() => {
              drag.current = null;
              setSpot(null);
            }}
            onClick={(event) => {
              if (dragged() || !armed) {
                return;
              }
              const [x, y] = tileAt(event);
              act('order_spot', { x, y, z: view.z });
            }}
          >
            <rect
              width={width}
              height={height}
              className="HordeMenu__mapGround"
            />
            {picture?.url && (
              <image
                href={picture.url}
                width={width}
                height={height}
                preserveAspectRatio="none"
                className="HordeMenu__mapTerrain"
              />
            )}
            {lodges.map((lodge) => (
              <rect
                key={`${lodge.x},${lodge.y}`}
                x={lodge.x - 1}
                y={height - lodge.y - lodge.h + 1}
                width={lodge.w}
                height={lodge.h}
                className="HordeMenu__mapLodge"
              />
            ))}
            {mobs.map((mob) => (
              <circle
                key={mob.ref}
                cx={mob.x - 0.5}
                cy={height - mob.y + 0.5}
                r={mob.selected ? dot * 1.5 : dot}
                style={
                  mob.z === view.z
                    ? { fill: moodOf(mob.mood).color }
                    : { fill: 'transparent', stroke: moodOf(mob.mood).color }
                }
                className={`HordeMenu__mapMob ${
                  mob.selected ? 'HordeMenu__mapMob--picked' : ''
                }`}
                onClick={(event) => {
                  if (armed || drag.current?.moved) {
                    return;
                  }
                  event.stopPropagation();
                  drag.current = null;
                  act('select', {
                    ref: mob.ref,
                    add: event.ctrlKey || event.shiftKey,
                  });
                }}
              >
                <title>{`${mob.name}: ${mob.task}`}</title>
              </circle>
            ))}
            {players.map((player) => (
              <path
                key={player.ref}
                d="M0-2.4L2.1 1.6H-2.1z"
                transform={`translate(${player.x - 0.5} ${height - player.y + 0.5}) scale(${dot / 1.4})`}
                className={`HordeMenu__mapPlayer ${
                  player.z === view.z ? '' : 'HordeMenu__mapPlayer--away'
                }`}
              >
                <title>{`${player.name} (${player.ckey})`}</title>
              </path>
            ))}
          </svg>
        </Stack.Item>
        <Stack.Item className="HordeMenu__mapKey">
          {picture ? (
            picture.seen.map((kind) => (
              <span key={kind} className="HordeMenu__mapSwatch">
                <i style={{ background: LEGEND[kind]?.color ?? 'none' }} />
                {LEGEND[kind]?.name}
              </span>
            ))
          ) : (
            <span>The terrain has not been read yet.</span>
          )}
        </Stack.Item>
        <Stack.Item className="HordeMenu__mapKey">
          Scroll to zoom and drag to pan. Circles are horde mobs and triangles
          are players; hollow ones are on another level. Map orders go to the
          level shown.
        </Stack.Item>
      </Stack>
    </Section>
  );
};
