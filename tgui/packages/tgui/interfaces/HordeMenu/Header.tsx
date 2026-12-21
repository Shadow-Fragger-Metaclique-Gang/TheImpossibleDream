import { Box, Button, NumberInput, Stack } from 'tgui-core/components';

import { useBackend } from '../../backend';
import { INK_SOFT, SEAL_AMBER, SEAL_RED } from '../common/parchment';
import { capitalize, duration, Meter, pressureColor, Stat } from './common';
import type { HordeMenuData } from './types';

const DAY = 864000;

const clockText = (now: number) => {
  const hours = Math.floor(now / 36000);
  const minutes = Math.floor((now % 36000) / 600);
  return `${`${hours}`.padStart(2, '0')}:${`${minutes}`.padStart(2, '0')}`;
};

const Sky = () => {
  const { act, data } = useBackend<HordeMenuData>();
  const { clock, phases } = data;
  const names = Object.keys(phases);
  const first = phases[names[0]];
  const since = (time: number) => (time - first + DAY) % DAY;

  return (
    <div className="HordeMenu__sky">
      {names.map((name, index) => {
        const start = since(phases[name]);
        const end =
          index + 1 < names.length ? since(phases[names[index + 1]]) : DAY;
        return (
          <button
            type="button"
            key={name}
            title={`Jump to ${name}`}
            disabled={!clock.started}
            className={`HordeMenu__phase HordeMenu__phase--${name} ${
              clock.phase === name ? 'HordeMenu__phase--now' : ''
            }`}
            style={{ width: `${((end - start) / DAY) * 100}%` }}
            onClick={() => act('jump_phase', { phase: name })}
          >
            {capitalize(name)}
          </button>
        );
      })}
      <div
        className="HordeMenu__skyMarker"
        style={{ left: `${(since(clock.now) / DAY) * 100}%` }}
      />
    </div>
  );
};

const ClockPane = () => {
  const { act, data } = useBackend<HordeMenuData>();
  const { clock } = data;

  return (
    <Stack vertical>
      <Stack.Item>
        <Stack align="center">
          <Stack.Item className="HordeMenu__time">
            {clockText(clock.now)}
          </Stack.Item>
          <Stack.Item grow className="HordeMenu__timeNote">
            {clock.held
              ? 'Time stands still'
              : `${capitalize(clock.next)} in ${duration(clock.left)}`}
            {clock.override && (
              <Box color={SEAL_AMBER}>Overridden to {clock.override}</Box>
            )}
          </Stack.Item>
          <Stack.Item className="HordeMenu__headerButtons">
            <Button
              icon={clock.held ? 'play' : 'pause'}
              selected={!!clock.held}
              disabled={!clock.started}
              onClick={() => act('hold_clock')}
            >
              {clock.held ? 'Resume time' : 'Pause time'}
            </Button>
            <Button
              icon="forward-step"
              disabled={!clock.started}
              onClick={() => act('skip_phase')}
            >
              Skip to {clock.next}
            </Button>
            <NumberInput
              width="4.5rem"
              minValue={1}
              maxValue={1000}
              step={5}
              stepPixelSize={3}
              value={clock.rate}
              disabled={!clock.started}
              format={(value) =>
                `${Math.round((value / clock.usual_rate) * 100) / 100}x`
              }
              onChange={(rate) => act('set_rate', { rate })}
            />
          </Stack.Item>
        </Stack>
      </Stack.Item>
      <Stack.Item>
        <Sky />
      </Stack.Item>
    </Stack>
  );
};

const WavePane = () => {
  const { act, data } = useBackend<HordeMenuData>();
  const { director, night } = data;

  return (
    <Stack vertical>
      <Stack.Item>
        <Stack align="center">
          <Stack.Item grow>
            <Box className="HordeMenu__nightTitle">
              {night?.live
                ? `Night ${night.number}`
                : `Next: night ${night?.number}`}
              {' · '}
              {night?.replaced ? night.mutator : night?.theme}
            </Box>
            <Box className="HordeMenu__timeNote">
              {night?.live
                ? `Wave ${night.wave}, ${night.stage}${
                    night.stage_left ? ` for ${duration(night.stage_left)}` : ''
                  }`
                : director.quiet_nights
                  ? `Waiting for nightfall · ${director.quiet_nights} quiet ${
                      director.quiet_nights === 1 ? 'night' : 'nights'
                    } first`
                  : 'Waiting for nightfall'}
            </Box>
          </Stack.Item>
          <Stack.Item className="HordeMenu__headerButtons">
            <Button
              icon={director.ai_paused ? 'play' : 'snowflake'}
              selected={!!director.ai_paused}
              tooltip="Pauses all AI processing and freezes all mobs in place"
              onClick={() => act('pause_ai')}
            >
              {director.ai_paused ? 'Resume AI' : 'Pause AI'}
            </Button>
            <Button
              icon={director.spawning_paused ? 'play' : 'ban'}
              selected={!!director.spawning_paused}
              tooltip="Pauses all mob spawning and any existing wave timers"
              onClick={() => act('pause_spawning')}
            >
              {director.spawning_paused ? 'Resume spawns' : 'Pause spawns'}
            </Button>
          </Stack.Item>
        </Stack>
      </Stack.Item>
      <Stack.Item>
        <Stack align="center" justify="space-between">
          <Stat
            icon="skull"
            color={SEAL_RED}
            label="marching"
            value={`${night?.alive ?? 0} / ${night?.knobs.cap ?? 0}`}
          />
          <Stat
            icon="eye"
            color={SEAL_AMBER}
            label="ambushing"
            value={night?.ambushers ?? 0}
          />
          <Stat
            icon="coins"
            color={INK_SOFT}
            label="wave budget"
            value={`${night?.spent ?? 0} / ${night?.knobs.budget ?? 0}`}
          />
          <Stack.Item width="9rem">
            <Meter
              share={director.pressure}
              color={pressureColor(director.pressure)}
              label={`Pressure ${director.pressure}`}
            />
          </Stack.Item>
        </Stack>
      </Stack.Item>
    </Stack>
  );
};

export const Header = () => (
  <Stack className="HordeMenu__header">
    <Stack.Item basis="55%" grow>
      <ClockPane />
    </Stack.Item>
    <Stack.Item className="HordeMenu__rule" />
    <Stack.Item basis="45%" grow>
      <WavePane />
    </Stack.Item>
  </Stack>
);
