import { type MouseEvent, useState } from 'react';
import {
  Box,
  Button,
  Dropdown,
  Icon,
  Input,
  Section,
  Stack,
} from 'tgui-core/components';

import { useBackend } from '../../backend';
import { SEAL_AMBER } from '../common/parchment';
import { healthColor, Meter, MOODS, moodOf } from './common';
import { MobDetail } from './MobDetail';
import type { HordeMenuData, Marcher } from './types';

const SORTS: Record<string, (a: Marcher, b: Marcher) => number> = {
  'By arrival': () => 0,
  'By name': (a, b) => a.name.localeCompare(b.name),
  'By health': (a, b) => a.health - b.health,
  'By task': (a, b) => a.mood.localeCompare(b.mood),
};

const MarcherRow = (props: { mob: Marcher }) => {
  const { act } = useBackend<HordeMenuData>();
  const { mob } = props;
  const mood = moodOf(mob.mood);

  const onClick = (event: MouseEvent) =>
    act('select', { ref: mob.ref, add: event.ctrlKey || event.shiftKey });

  return (
    <div
      className={`HordeMenu__row ${mob.selected ? 'HordeMenu__row--on' : ''}`}
      onClick={onClick}
      onDoubleClick={() => act('follow', { ref: mob.ref })}
    >
      <Icon
        name={mood.icon}
        color={mood.color}
        className="HordeMenu__rowIcon"
      />
      <div className="HordeMenu__rowName">
        <div>
          {mob.name}
          {!!mob.ambusher && (
            <span title="Ambusher">
              <Icon name="eye" ml={0.5} color={SEAL_AMBER} />
            </span>
          )}
        </div>
        <div className="HordeMenu__muted">{mob.kind}</div>
      </div>
      <div className="HordeMenu__rowTask" style={{ color: mood.color }}>
        {mob.task}
      </div>
      <div className="HordeMenu__rowHealth">
        <Meter
          slim
          share={mob.health}
          color={healthColor(mob.health)}
          label={`${Math.round(mob.health)}%`}
        />
      </div>
      <div className="HordeMenu__rowPlace">
        {mob.x}, {mob.y}, {mob.z}
      </div>
    </div>
  );
};

export const HordeTab = () => {
  const { act, data } = useBackend<HordeMenuData>();
  const { mobs } = data;
  const [query, setQuery] = useState('');
  const [mood, setMood] = useState<string | null>(null);
  const [sort, setSort] = useState('By arrival');

  const needle = query.toLowerCase();
  const shown = mobs
    .filter(
      (mob) =>
        (!mood || mob.mood === mood) &&
        `${mob.name} ${mob.kind} ${mob.task}`.toLowerCase().includes(needle),
    )
    .sort(SORTS[sort]);

  return (
    <Stack fill>
      <Stack.Item grow basis="58%">
        <Section
          fill
          title={`The horde (${mobs.length})`}
          buttons={
            <>
              <Button
                icon="check-double"
                disabled={!shown.length}
                onClick={() =>
                  act('select_many', { refs: shown.map((mob) => mob.ref) })
                }
              >
                Select shown
              </Button>
              <Button
                icon="person-running"
                disabled={!mobs.length}
                onClick={() => act('rout', { scope: 'all' })}
              >
                Rout all
              </Button>
              <Button
                icon="bullhorn"
                disabled={!mobs.some((mob) => mob.mood === 'retreat')}
                onClick={() => act('recall', { scope: 'all' })}
              >
                Rally all
              </Button>
              <Button.Confirm
                icon="skull"
                color="bad"
                disabled={!mobs.length}
                onClick={() => act('slay', { scope: 'all' })}
              >
                Slay all
              </Button.Confirm>
            </>
          }
        >
          <Stack fill vertical>
            <Stack.Item>
              <Stack align="center">
                <Stack.Item grow>
                  <Input
                    fluid
                    placeholder="Search..."
                    value={query}
                    onChange={setQuery}
                  />
                </Stack.Item>
                <Stack.Item>
                  <Dropdown
                    width="8rem"
                    selected={sort}
                    options={Object.keys(SORTS)}
                    onSelected={setSort}
                  />
                </Stack.Item>
              </Stack>
            </Stack.Item>
            <Stack.Item>
              {Object.entries(MOODS).map(([key, look]) => {
                const count = mobs.filter((mob) => mob.mood === key).length;
                return (
                  count > 0 && (
                    <button
                      type="button"
                      key={key}
                      className={`HordeMenu__chip ${
                        mood === key ? 'HordeMenu__chip--on' : ''
                      }`}
                      onClick={() => setMood(mood === key ? null : key)}
                    >
                      <Icon name={look.icon} color={look.color} /> {look.label}{' '}
                      {count}
                    </button>
                  )
                );
              })}
            </Stack.Item>
            <Stack.Item grow className="HordeMenu__list">
              {shown.length ? (
                shown.map((mob) => <MarcherRow key={mob.ref} mob={mob} />)
              ) : (
                <Box className="HordeMenu__empty">
                  {mobs.length
                    ? 'Unable to find any matching mobs.'
                    : 'The wood is empty.'}
                </Box>
              )}
            </Stack.Item>
          </Stack>
        </Section>
      </Stack.Item>
      <Stack.Item grow basis="42%">
        <MobDetail />
      </Stack.Item>
    </Stack>
  );
};
