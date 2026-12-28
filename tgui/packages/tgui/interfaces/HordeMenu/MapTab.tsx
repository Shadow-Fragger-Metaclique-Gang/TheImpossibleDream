import { useEffect, useState } from 'react';
import { Button, Section, Stack } from 'tgui-core/components';

import { useBackend } from '../../backend';
import { kindOf, LEGEND } from '../common/terrainChart';
import {
  type MapView,
  useMapView,
  usePictures,
  widestSpan,
} from '../common/terrainMap';
import { moodOf } from './common';
import type { HordeMenuData } from './types';

const FOUND_SPAN = 48;

let remembered: MapView | null = null;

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
  const home: MapView = {
    z: ground_z,
    x: width / 2,
    y: height / 2,
    span: widestSpan(width, height),
  };
  const { view, setView, frame, drag, dragged, grab, release, tileAt } =
    useMapView(
      width,
      height,
      remembered && levels.includes(remembered.z) ? remembered : home,
    );
  const picture = usePictures(chart, width, height, () =>
    act('map_view', { z: view.z }),
  )[view.z];
  const [spot, setSpot] = useState<[number, number] | null>(null);
  const chosen = mobs.filter((mob) => mob.selected);
  const armed = click_mode === 'order';
  const rank = levels.indexOf(view.z);
  const dot = Math.max(view.span / 180, 0.42);

  useEffect(() => {
    act('map_view', { z: view.z });
  }, [view.z]);

  useEffect(() => () => act('map_view', { z: 0 }), []);

  useEffect(() => {
    remembered = view;
  }, [view]);

  const find = () => {
    const mob = chosen[0];
    if (!mob) {
      return;
    }
    setView((old) => ({
      z: levels.includes(mob.z) ? mob.z : old.z,
      x: mob.x - 0.5,
      y: height - mob.y + 0.5,
      span: Math.min(old.span, FOUND_SPAN),
    }));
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
            onMouseDown={grab}
            onMouseMove={(event) => {
              setSpot(tileAt(event));
              drag(event);
            }}
            onMouseLeave={() => {
              release();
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
                  if (armed) {
                    return;
                  }
                  event.stopPropagation();
                  if (dragged()) {
                    return;
                  }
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
          Scroll to zoom and drag to pan.
        </Stack.Item>
      </Stack>
    </Section>
  );
};
