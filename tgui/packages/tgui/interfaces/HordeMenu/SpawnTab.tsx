import { useState } from 'react';
import {
  Box,
  Button,
  Input,
  NumberInput,
  Section,
  Stack,
} from 'tgui-core/components';

import { useBackend } from '../../backend';
import type { HordeMenuData, Unit } from './types';

const UnitPicker = () => {
  const { act, data } = useBackend<HordeMenuData>();
  const { spawn_path, units } = data;
  const [query, setQuery] = useState('');
  const needle = query.toLowerCase();

  const groups: Record<string, Unit[]> = {};
  for (const unit of units) {
    if (`${unit.name} ${unit.path}`.toLowerCase().includes(needle)) {
      groups[unit.theme] = [...(groups[unit.theme] ?? []), unit];
    }
  }

  return (
    <Section
      fill
      scrollable
      title="Units"
      buttons={
        <Input
          width="14rem"
          placeholder="Search units"
          value={query}
          onChange={setQuery}
        />
      }
    >
      {Object.entries(groups).map(([theme, members]) => (
        <Box key={theme} mb={1}>
          <Box className="HordeMenu__subtitle">{theme}</Box>
          <div className="HordeMenu__unitGrid">
            {members.map((unit) => (
              <Button
                key={unit.path}
                fluid
                selected={unit.path === spawn_path}
                tooltip={unit.path}
                onClick={() => act('set_spawn', { path: unit.path })}
              >
                {unit.name}
                <span className="HordeMenu__muted"> {unit.cost} TP</span>
              </Button>
            ))}
          </div>
        </Box>
      ))}
    </Section>
  );
};

const Placement = () => {
  const { act, data } = useBackend<HordeMenuData>();
  const { click_mode, players, spawn_amount, spawn_path, units } = data;
  const chosen = units.find((unit) => unit.path === spawn_path);
  const armed = click_mode === 'spawn';

  return (
    <Section
      title={chosen ? chosen.name : 'Pick a unit'}
      buttons={
        <NumberInput
          width="4rem"
          minValue={1}
          maxValue={30}
          step={1}
          value={spawn_amount}
          onChange={(amount) => act('set_spawn_amount', { amount })}
        />
      }
    >
      <Button
        fluid
        icon="location-crosshairs"
        disabled={!chosen}
        selected={armed}
        className={armed ? 'HordeMenu__armed' : ''}
        onClick={() => act('arm', { mode: 'spawn' })}
      >
        {armed ? 'Click to place' : 'Place'}
      </Button>
      <Button
        fluid
        icon="tree"
        disabled={!chosen}
        onClick={() => act('spawn_edge')}
      >
        Spawn at the edge of the map.
      </Button>
      <Box className="HordeMenu__subtitle">Ambush a player</Box>
      {players.length ? (
        players.map((player) => (
          <Button
            key={player.ref}
            icon="eye"
            disabled={!chosen}
            onClick={() => act('spawn_ambush', { ref: player.ref })}
          >
            {player.name}
          </Button>
        ))
      ) : (
        <Box color="label">No players exist in the world.</Box>
      )}
    </Section>
  );
};

const Reinforcements = () => {
  const { act, data } = useBackend<HordeMenuData>();
  const { click_mode, director } = data;
  const armed = click_mode === 'enlist';

  return (
    <Section fill title="Horde spawning">
      <Button fluid icon="people-group" onClick={() => act('send_group')}>
        Send a group from the roster
      </Button>
      <Button.Checkbox
        fluid
        className="HordeMenu__wrap"
        checked={!!director.near_spawns}
        onClick={() => act('toggle_near_spawns')}
      >
        Spawns mobs in unseen areas within 10-50 turfs of players; modeled after
        L4D2's spawn system (experimental)
      </Button.Checkbox>
      <Button
        fluid
        icon="user-plus"
        selected={armed}
        className={armed ? 'HordeMenu__armed' : ''}
        onClick={() => act('arm', { mode: 'enlist' })}
      >
        {armed ? 'Click an NPC to add them to the horde' : 'Enlist'}
      </Button>
    </Section>
  );
};

export const SpawnTab = () => (
  <Stack fill>
    <Stack.Item grow basis="60%" style={{ minWidth: 0 }}>
      <UnitPicker />
    </Stack.Item>
    <Stack.Item grow basis="40%" style={{ minWidth: 0 }}>
      <Stack fill vertical>
        <Stack.Item>
          <Placement />
        </Stack.Item>
        <Stack.Item grow>
          <Reinforcements />
        </Stack.Item>
      </Stack>
    </Stack.Item>
  </Stack>
);
