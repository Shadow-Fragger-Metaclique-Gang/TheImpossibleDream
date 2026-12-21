import { useEffect, useMemo, useRef, useState } from 'react';
import { Button } from 'tgui-core/components';

import { useBackend } from '../backend';
import { Window } from '../layouts';
import { type Chart, UNSEEN, unpack } from './common/terrainChart';
import { useMapView, usePictures } from './common/terrainMap';

type Data = {
  world_size: [number, number];
  levels: number[];
  here: [number, number, number] | null;
  shown_z: number;
  sight: string | null;
  picked: { x: number; y: number; z: number; name: string | null } | null;
  chart?: Chart;
};

const AIR = '#cfd4d2';
const FOG = [92, 92, 92, 140];
const START_SPAN = 110;

const drawFog = (
  cells: Uint8Array,
  sight: string | null,
  width: number,
  height: number,
) => {
  const canvas = document.createElement('canvas');
  canvas.width = width;
  canvas.height = height;
  const context = canvas.getContext('2d');
  if (!context) {
    return '';
  }
  const clear = sight ? unpack(sight, width * height) : null;
  const image = context.createImageData(width, height);
  for (let index = 0; index < cells.length; index++) {
    if (cells[index] === UNSEEN || clear?.[index]) {
      continue;
    }
    const row = height - 1 - Math.floor(index / width);
    image.data.set(FOG, (row * width + (index % width)) * 4);
  }
  context.putImageData(image, 0, 0);
  return canvas.toDataURL();
};

export const TerrainMap = () => {
  const { act, data } = useBackend<Data>();
  const { chart, here, levels, picked, shown_z, sight, world_size } = data;
  const [width, height] = world_size;
  const { view, setView, frame, drag, dragged, grab, release, tileAt } =
    useMapView(width, height, {
      z: here?.[2] ?? shown_z,
      x: here ? here[0] - 0.5 : width / 2,
      y: here ? height - here[1] + 0.5 : height / 2,
      span: START_SPAN,
    });
  const [following, setFollowing] = useState(true);
  const stood = useRef(here?.[2]);
  const picture = usePictures(
    chart,
    width,
    height,
    () => act('view', { z: view.z }),
    AIR,
  )[view.z];
  const inSight = shown_z === view.z ? sight : null;
  const fog = useMemo(
    () =>
      picture ? drawFog(picture.cells, inSight, width, height) : '',
    [picture, inSight, width, height],
  );
  const rank = levels.indexOf(view.z);
  const chosen = picked?.z === view.z ? picked : null;
  const bounds = frame.current?.getBoundingClientRect();
  const scale = bounds ? Math.min(bounds.width, bounds.height) / view.span : 0;

  useEffect(() => {
    if (shown_z !== view.z) {
      act('view', { z: view.z });
    }
  }, [view.z]);

  useEffect(() => {
    if (!here) {
      return;
    }
    const [x, y, z] = here;
    const left = stood.current;
    stood.current = z;
    setView((old) => ({
      ...old,
      z: old.z === left ? z : old.z,
      x: following ? x - 0.5 : old.x,
      y: following ? height - y + 0.5 : old.y,
    }));
  }, [here?.[0], here?.[1], here?.[2], following]);

  const climb = (step: number) => {
    const z = levels[rank + step];
    if (z) {
      setView((old) => ({ ...old, z }));
    }
  };

  const recentre = () => {
    setFollowing(true);
    if (here) {
      setView((old) => ({ ...old, z: here[2] }));
    }
  };

  return (
    <Window width={640} height={680} theme="parchment">
      <Window.Content className="TerrainMap">
        <div className="TerrainMap__frame">
          <svg
            ref={frame}
            viewBox={`${view.x - view.span / 2} ${view.y - view.span / 2} ${view.span} ${view.span}`}
            className="TerrainMap__sheet"
            onMouseDown={grab}
            onMouseMove={(event) => {
              if (drag(event)) {
                setFollowing(false);
              }
            }}
            onMouseLeave={release}
            onClick={(event) => {
              if (dragged()) {
                return;
              }
              const [x, y] = tileAt(event);
              const cell = picture?.cells[(y - 1) * width + x - 1] ?? UNSEEN;
              const again = chosen?.x === x && chosen?.y === y;
              act(
                'pick',
                cell === UNSEEN || again ? {} : { x, y, z: view.z },
              );
            }}
          >
            {picture?.url && (
              <image
                href={picture.url}
                width={width}
                height={height}
                preserveAspectRatio="none"
                className="TerrainMap__layer"
              />
            )}
            {fog && (
              <image
                href={fog}
                width={width}
                height={height}
                preserveAspectRatio="none"
                className="TerrainMap__layer"
              />
            )}
            {chosen && (
              <rect
                x={chosen.x - 1}
                y={height - chosen.y}
                width={1}
                height={1}
                className="TerrainMap__picked"
              />
            )}
            {here && here[2] === view.z && (
              <circle
                cx={here[0] - 0.5}
                cy={height - here[1] + 0.5}
                r={Math.max(view.span / 130, 0.42)}
                className="TerrainMap__here"
              />
            )}
          </svg>
          {chosen?.name && bounds && (
            <div
              className="TerrainMap__name"
              style={{
                left: bounds.width / 2 + (chosen.x - 0.5 - view.x) * scale,
                top:
                  bounds.height / 2 + (height - chosen.y - view.y) * scale - 6,
              }}
            >
              {chosen.name}
            </div>
          )}
          <div className="TerrainMap__controls">
            <Button
              icon="chevron-up"
              tooltip="Go up a level"
              disabled={rank < 0 || rank >= levels.length - 1}
              onClick={() => climb(1)}
            />
            {here && (
              <Button
                icon="location-crosshairs"
                tooltip="Find yourself"
                onClick={recentre}
              />
            )}
            <Button
              icon="chevron-down"
              tooltip="Go down a level"
              disabled={rank <= 0}
              onClick={() => climb(-1)}
            />
          </div>
        </div>
      </Window.Content>
    </Window>
  );
};
