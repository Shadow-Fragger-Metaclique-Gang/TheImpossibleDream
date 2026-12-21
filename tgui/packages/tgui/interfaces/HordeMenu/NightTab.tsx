import { Box, Button, NumberInput, Section, Stack } from 'tgui-core/components';

import { useBackend } from '../../backend';
import { INK_FAINT, SEAL_AMBER, SEAL_RED_SOFT } from '../common/parchment';
import { duration, KnobRow, Meter } from './common';
import type { HordeMenuData, Night } from './types';

const STAGES = [
  { key: 'build', label: 'Next wave', icon: 'arrow-trend-up' },
  { key: 'peak', label: 'Peak', icon: 'fire' },
  { key: 'relax', label: 'Breather', icon: 'mug-hot' },
];

const percent = (mult: number) => `${Math.round(mult * 100)}%`;

const ThemePane = (props: { night: Night }) => {
  const { act, data } = useBackend<HordeMenuData>();
  const { night } = props;
  const warbands =
    data.themes.find((theme) => theme.name === night.theme)?.warbands ?? [];

  return (
    <Section
      fill
      scrollable
      title="Theme"
      buttons={
        <>
          <Button icon="dice" onClick={() => act('reroll')}>
            Reroll
          </Button>
          <Button
            icon="bullhorn"
            tooltip="Tell every living player these omens"
            onClick={() => act('announce')}
          >
            Announce
          </Button>
        </>
      }
    >
      {data.themes.map((theme) => (
        <Button
          key={theme.name}
          fluid
          selected={theme.name === night.theme}
          onClick={() => act('set_theme', { theme: theme.name })}
        >
          {theme.name}
        </Button>
      ))}
      {warbands.length > 0 && (
        <>
          <Box className="HordeMenu__subtitle">Warband</Box>
          {warbands.map((warband) => (
            <Button
              key={warband}
              selected={warband === night.warband}
              onClick={() => act('set_warband', { warband })}
            >
              {warband}
            </Button>
          ))}
        </>
      )}
      <Box className="HordeMenu__subtitle">Mutator</Box>
      <Button
        fluid
        selected={!night.mutator}
        onClick={() => act('set_mutator', { mutator: null })}
      >
        None
      </Button>
      {data.mutators.map((mutator) => (
        <Button
          key={mutator.name}
          fluid
          selected={mutator.name === night.mutator}
          tooltip={`Budget ${percent(mutator.budget_mult)}, cap ${percent(
            mutator.cap_mult,
          )}, tier cap ${percent(mutator.tier_cap_mult)}`}
          onClick={() => act('set_mutator', { mutator: mutator.name })}
        >
          {mutator.name}
        </Button>
      ))}
      {!!night.odd_pairing && (
        <Box color={SEAL_AMBER} mt={1}>
          This pairing cannot be rolled normally and was forced by the server.
        </Box>
      )}
      <Box className="HordeMenu__omen">
        {!night.replaced && <div>{night.omen}</div>}
        {night.mutator_omen && <div>{night.mutator_omen}</div>}
      </Box>
    </Section>
  );
};

const WaveProgress = (props: { night: Night }) => {
  const { act } = useBackend<HordeMenuData>();
  const { night } = props;
  const { budget, cap } = night.knobs;

  return (
    <Box mb={1}>
      <Meter
        share={(night.spent / (budget || 1)) * 100}
        color={SEAL_AMBER}
        label={`Budget ${night.spent} / ${budget} TP`}
      />
      <Meter
        share={(night.alive / (cap || 1)) * 100}
        color={SEAL_RED_SOFT}
        label={`Alive ${night.alive} / ${cap}`}
      />
      <Box color="label" my={0.5}>
        {night.stage === 'build'
          ? `Next group in ${duration(night.next_group ?? 0)}`
          : `${night.stage === 'peak' ? 'Peak' : 'Breather'} ends in ${duration(
              night.stage_left ?? 0,
            )}`}
        {night.pending.length > 0 &&
          `. Waiting for room: ${night.pending.length} units, ${night.pending_cost} TP`}
        {`. ${night.total_spent} TP spent tonight, ${night.bounty}m a kill.`}
      </Box>
      {STAGES.map((stage) => (
        <Button
          key={stage.key}
          icon={stage.icon}
          selected={night.stage === stage.key && stage.key !== 'build'}
          onClick={() => act('set_stage', { stage: stage.key })}
        >
          {stage.label}
        </Button>
      ))}
    </Box>
  );
};

const WavePane = (props: { night: Night }) => {
  const { act, data } = useBackend<HordeMenuData>();
  const { night } = props;

  return (
    <Section
      fill
      scrollable
      title={night.live ? `Night ${night.number}` : 'The coming night'}
      buttons={
        !night.live && (
          <>
            Night{' '}
            <NumberInput
              width="3.5rem"
              minValue={1}
              maxValue={100}
              step={1}
              value={night.number}
              onChange={(number) => act('set_number', { number })}
            />
          </>
        )
      }
    >
      {night.live ? (
        <WaveProgress night={night} />
      ) : (
        <Box color="label" mb={1}>
          Budget and cap assume {night.players}{' '}
          {night.players === 1 ? 'player' : 'players'} and is based on the
          number of living players at nightfall. Each kill is worth{' '}
          {night.bounty}m.
        </Box>
      )}
      {data.night_knobs.map((knob) => (
        <KnobRow
          key={knob.key}
          knob={knob}
          value={night.knobs[knob.key]}
          changed={night.overrides.includes(knob.key)}
          onChange={(value) => act('set_knob', { key: knob.key, value })}
          onReset={() => act('reset_knob', { key: knob.key })}
        />
      ))}
    </Section>
  );
};

const RosterPane = (props: { night: Night }) => {
  const { act } = useBackend<HordeMenuData>();
  const { night } = props;
  const roster = [...night.roster].sort((a, b) => b.share - a.share);
  const top = roster[0]?.share || 1;

  return (
    <Section
      fill
      scrollable
      title="Roster"
      buttons={
        <Button
          icon="people-group"
          tooltip="Send one group now, outside the budget"
          onClick={() => act('send_group')}
        >
          Send a group
        </Button>
      }
    >
      {roster.map((unit) => (
        <div
          key={unit.path}
          className={`HordeMenu__unit ${
            unit.share ? '' : 'HordeMenu__unit--barred'
          }`}
          title={unit.path}
        >
          <div className="HordeMenu__unitName">{unit.name}</div>
          <div className="HordeMenu__unitCost">{unit.cost} TP</div>
          <div className="HordeMenu__unitShare">
            {unit.share ? (
              <Meter
                slim
                share={(unit.share / top) * 100}
                color={INK_FAINT}
                label={`${unit.share}%`}
              />
            ) : (
              'Out of tier'
            )}
          </div>
        </div>
      ))}
    </Section>
  );
};

export const NightTab = () => {
  const { data } = useBackend<HordeMenuData>();
  const { night } = data;

  if (!night) {
    return <Section fill title="This map has no horde objective" />;
  }

  return (
    <Stack fill>
      <Stack.Item basis="30%">
        <ThemePane night={night} />
      </Stack.Item>
      <Stack.Item grow basis="36%">
        <WavePane night={night} />
      </Stack.Item>
      <Stack.Item grow basis="34%">
        <RosterPane night={night} />
      </Stack.Item>
    </Stack>
  );
};
