import { type MouseEvent, useState } from 'react';
import { Button, Section, Stack } from 'tgui-core/components';

import { useBackend } from '../../backend';
import { INK } from '../common/parchment';
import { moodOf } from './common';
import type { HordeMenuData } from './types';

export const MapTab = () => {
  const { act, data } = useBackend<HordeMenuData>();
  const { click_mode, ground_z, lodges, mobs, players, world_size } = data;
  const [spot, setSpot] = useState<[number, number] | null>(null);
  const [width, height] = world_size;
  const amount = mobs.filter((mob) => mob.selected).length;
  const armed = click_mode === 'order';

  const spotOf = (event: MouseEvent<SVGSVGElement>): [number, number] => {
    const frame = event.currentTarget.getBoundingClientRect();
    const scale = Math.min(frame.width / width, frame.height / height);
    const left = frame.left + (frame.width - width * scale) / 2;
    const top = frame.top + (frame.height - height * scale) / 2;
    const x = Math.ceil((event.clientX - left) / scale);
    const y = height - Math.floor((event.clientY - top) / scale);
    return [Math.max(1, Math.min(width, x)), Math.max(1, Math.min(height, y))];
  };

  return (
    <Section
      fill
      title="Map"
      buttons={
        <>
          {spot && (
            <span className="HordeMenu__muted">
              {spot[0]}, {spot[1]}{' '}
            </span>
          )}
          <Button
            icon="location-crosshairs"
            selected={armed}
            disabled={!amount}
            className={armed ? 'HordeMenu__armed' : ''}
            onClick={() => act('arm', { mode: 'order' })}
          >
            {armed ? 'Click the map or the world' : `Order ${amount} selected`}
          </Button>
        </>
      }
    >
      <Stack fill vertical>
        <Stack.Item grow className="HordeMenu__mapFrame">
          <svg
            viewBox={`0 0 ${width} ${height}`}
            className={`HordeMenu__map ${armed ? 'HordeMenu__map--armed' : ''}`}
            onMouseMove={(event) => setSpot(spotOf(event))}
            onMouseLeave={() => setSpot(null)}
            onClick={(event) => {
              const [x, y] = spotOf(event);
              if (armed) {
                act('order_spot', { x, y });
              }
            }}
          >
            <rect
              width={width}
              height={height}
              className="HordeMenu__mapGround"
            />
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
                r={mob.selected ? 2 : 1.4}
                style={{
                  fill:
                    mob.z === ground_z ? moodOf(mob.mood).color : 'transparent',
                  stroke: mob.selected ? INK : moodOf(mob.mood).color,
                }}
                className="HordeMenu__mapMob"
                onClick={(event) => {
                  if (armed) {
                    return;
                  }
                  event.stopPropagation();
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
                transform={`translate(${player.x - 0.5} ${height - player.y + 0.5})`}
                className={`HordeMenu__mapPlayer ${
                  player.z === ground_z ? '' : 'HordeMenu__mapPlayer--away'
                }`}
              >
                <title>{`${player.name} (${player.ckey})`}</title>
              </path>
            ))}
          </svg>
        </Stack.Item>
        <Stack.Item className="HordeMenu__mapKey">
          NPCs are circles, players are triangles and the box in the center is
          the lodge. Hollow shapes indicate someone or something above or below
          ground. Map orders sent to horde mobs always use the ground floor.
        </Stack.Item>
      </Stack>
    </Section>
  );
};
